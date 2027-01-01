import CryptoKit
import Foundation
import Observation

enum PackDownloadState: Equatable, Sendable {
    case bundled
    case notDownloaded
    case downloading(progress: Double)
    case downloaded
    case failed(String)
}

@MainActor
@Observable
final class PackDownloadManager {
    private(set) var states: [String: PackDownloadState] = [:]
    private(set) var bytesReceivedByPack: [String: Int64] = [:]
    private(set) var totalBytesByPack: [String: Int64] = [:]
    private(set) var isBulkDownloading = false
    private(set) var bulkProgress: Double = 0
    private(set) var bulkBytesReceived: Int64 = 0
    private(set) var bulkTotalBytes: Int64 = 0
    private(set) var bulkCompletedPacks: Int = 0
    private(set) var bulkTotalPacks: Int = 0
    private(set) var bulkStatusText: String? = nil

    private let storagePaths: StoragePaths
    private var bulkTask: Task<Void, Never>? = nil

    init(storagePaths: StoragePaths) {
        self.storagePaths = storagePaths
        try? storagePaths.ensureDirectoriesExist()
    }

    func refreshStates(for packs: [IconPack]) {
        for pack in packs {
            if pack.isBundled {
                states[pack.id] = .bundled
                continue
            }
            if case .downloading = states[pack.id] {
                continue
            }
            states[pack.id] = isPackExtractedOnDisk(pack) ? .downloaded : .notDownloaded
        }
    }

    func state(for pack: IconPack) -> PackDownloadState {
        if pack.isBundled { return .bundled }
        if let existing = states[pack.id] { return existing }
        return isPackExtractedOnDisk(pack) ? .downloaded : .notDownloaded
    }

    func isPackAvailableLocally(_ pack: IconPack) -> Bool {
        pack.isBundled || isPackExtractedOnDisk(pack)
    }

    func isPackExtractedOnDisk(_ pack: IconPack) -> Bool {
        let dir = extractedDirectory(for: pack)
        guard let items = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else {
            return false
        }
        return !items.filter { $0.hasSuffix(".webp") }.isEmpty
    }

    func extractedDirectory(for pack: IconPack) -> URL {
        let slug = pack.id.replacingOccurrences(of: "pack-", with: "")
        return storagePaths.downloadedPacksURL.appendingPathComponent(slug, isDirectory: true)
    }

    func downloadedIconURL(relativePath: String) -> URL? {
        let candidate = storagePaths.downloadedPacksURL.appendingPathComponent(relativePath)
        return FileManager.default.fileExists(atPath: candidate.path) ? candidate : nil
    }

    @discardableResult
    func downloadPack(
        _ pack: IconPack,
        onBytes: (@MainActor (_ received: Int64, _ expected: Int64) -> Void)? = nil
    ) async -> Bool {
        if pack.isBundled { return true }
        if isPackExtractedOnDisk(pack) {
            states[pack.id] = .downloaded
            return true
        }
        guard let urlString = pack.downloadURL, let url = URL(string: urlString) else {
            states[pack.id] = .failed("Missing download URL for \(pack.name).")
            return false
        }

        let catalogExpected = Int64(pack.downloadSizeBytes ?? 0)
        bytesReceivedByPack[pack.id] = 0
        totalBytesByPack[pack.id] = catalogExpected
        states[pack.id] = .downloading(progress: 0.0)
        let targetDir = extractedDirectory(for: pack)
        let fm = FileManager.default
        let tempZip = fm.temporaryDirectory.appendingPathComponent("foldermint-\(pack.id)-\(UUID().uuidString).zip")
        defer { try? fm.removeItem(at: tempZip) }

        do {
            var request = URLRequest(url: url, timeoutInterval: 120)
            request.setValue("\(AppConfig.appName)/\(AppConfig.versionString)", forHTTPHeaderField: "User-Agent")

            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                states[pack.id] = .failed("GitHub returned HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0).")
                bytesReceivedByPack.removeValue(forKey: pack.id)
                totalBytesByPack.removeValue(forKey: pack.id)
                return false
            }

            let expected = max(response.expectedContentLength > 0 ? response.expectedContentLength : 0, catalogExpected)
            totalBytesByPack[pack.id] = expected
            var data = Data()
            if expected > 0 { data.reserveCapacity(Int(min(expected, 64 * 1024 * 1024))) }

            var lastReportedBytes: Int64 = 0
            let reportIntervalBytes: Int64 = 32 * 1024
            for try await byte in bytes {
                data.append(byte)
                let received = Int64(data.count)
                if received - lastReportedBytes >= reportIntervalBytes {
                    lastReportedBytes = received
                    bytesReceivedByPack[pack.id] = received
                    if expected > 0 {
                        let actualFraction = min(1.0, Double(received) / Double(expected))
                        states[pack.id] = .downloading(progress: actualFraction)
                    }
                    onBytes?(received, expected)
                }
            }

            let finalReceived = Int64(data.count)
            let finalTotal = max(expected, finalReceived)
            bytesReceivedByPack[pack.id] = finalReceived
            totalBytesByPack[pack.id] = finalTotal
            if finalTotal > 0 {
                states[pack.id] = .downloading(progress: Double(finalReceived) / Double(finalTotal))
            }
            onBytes?(finalReceived, finalTotal)

            // Verify SHA-256 checksum when provided by catalog.json
            if let expectedSHA = pack.sha256?.lowercased(), !expectedSHA.isEmpty {
                let actualSHA = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                guard actualSHA == expectedSHA else {
                    states[pack.id] = .failed("Checksum mismatch — please retry download.")
                    bytesReceivedByPack.removeValue(forKey: pack.id)
                    totalBytesByPack.removeValue(forKey: pack.id)
                    return false
                }
            }

            try data.write(to: tempZip, options: .atomic)

            // Unzip safely into DownloadedPacks/<slug>/
            let staging = storagePaths.downloadedPacksURL.appendingPathComponent(".tmp-\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: storagePaths.downloadedPacksURL, withIntermediateDirectories: true)
            try fm.createDirectory(at: staging, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: staging) }

            let status = try await Task.detached(priority: .userInitiated) { () -> Int32 in
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
                proc.arguments = ["-x", "-k", tempZip.path, staging.path]
                try proc.run()
                proc.waitUntilExit()
                return proc.terminationStatus
            }.value

            guard status == 0 else {
                states[pack.id] = .failed("Couldn’t extract \(pack.name) archive.")
                bytesReceivedByPack.removeValue(forKey: pack.id)
                totalBytesByPack.removeValue(forKey: pack.id)
                return false
            }

            if fm.fileExists(atPath: targetDir.path) {
                try fm.removeItem(at: targetDir)
            }
            try fm.moveItem(at: staging, to: targetDir)
            bytesReceivedByPack.removeValue(forKey: pack.id)
            totalBytesByPack.removeValue(forKey: pack.id)
            states[pack.id] = .downloaded
            return true
        } catch {
            bytesReceivedByPack.removeValue(forKey: pack.id)
            totalBytesByPack.removeValue(forKey: pack.id)
            states[pack.id] = .failed("Download failed: \(error.localizedDescription)")
            return false
        }
    }

    func removeDownload(for pack: IconPack) {
        guard !pack.isBundled else { return }
        let dir = extractedDirectory(for: pack)
        try? FileManager.default.removeItem(at: dir)
        states[pack.id] = .notDownloaded
    }

    func remainingPacks(from packs: [IconPack]) -> [IconPack] {
        packs.filter { !isPackAvailableLocally($0) }
    }

    func remainingDownloadBytes(from packs: [IconPack]) -> Int64 {
        remainingPacks(from: packs).reduce(Int64(0)) { $0 + Int64($1.downloadSizeBytes ?? 0) }
    }

    func readyPackCount(from packs: [IconPack]) -> Int {
        packs.filter { isPackAvailableLocally($0) }.count
    }

    func downloadedRemoteCount(from packs: [IconPack]) -> Int {
        packs.filter { !$0.isBundled && isPackExtractedOnDisk($0) }.count
    }

    func downloadAllRemaining(
        packs: [IconPack],
        onPackFinished: @escaping @MainActor () -> Void,
        onComplete: @escaping @MainActor (_ succeeded: Int, _ failed: Int) -> Void
    ) {
        guard !isBulkDownloading else { return }
        let queue = remainingPacks(from: packs)
        guard !queue.isEmpty else {
            onComplete(0, 0)
            return
        }

        isBulkDownloading = true
        bulkProgress = 0
        bulkCompletedPacks = 0
        bulkTotalPacks = queue.count
        bulkBytesReceived = 0
        bulkTotalBytes = queue.reduce(Int64(0)) { $0 + Int64($1.downloadSizeBytes ?? 0) }
        bulkStatusText = "Preparing \(queue.count) packs…"

        bulkTask = Task { @MainActor in
            var okCount = 0
            var failCount = 0
            var completedBytes: Int64 = 0

            for (index, pack) in queue.enumerated() {
                if Task.isCancelled { break }
                let packExpectedFallback = Int64(pack.downloadSizeBytes ?? 0)
                var lastPackBytes: Int64 = 0
                bulkStatusText = "Downloading \(pack.name) (\(index + 1) of \(queue.count))…"

                let ok = await downloadPack(pack) { [weak self] received, expected in
                    guard let self else { return }
                    lastPackBytes = received
                    let currentTotal = completedBytes + received
                    self.bulkBytesReceived = currentTotal
                    let effectiveTotal = max(self.bulkTotalBytes, currentTotal + max(0, expected - received))
                    self.bulkTotalBytes = effectiveTotal
                    if effectiveTotal > 0 {
                        self.bulkProgress = min(1.0, Double(currentTotal) / Double(effectiveTotal))
                    }
                }
                if Task.isCancelled { break }
                let actualPackBytes = lastPackBytes > 0 ? lastPackBytes : packExpectedFallback
                completedBytes += actualPackBytes
                self.bulkBytesReceived = completedBytes
                self.bulkCompletedPacks = index + 1
                if self.bulkTotalBytes > 0 {
                    self.bulkProgress = min(1.0, Double(completedBytes) / Double(self.bulkTotalBytes))
                } else {
                    self.bulkProgress = Double(index + 1) / Double(max(1, queue.count))
                }
                if ok {
                    okCount += 1
                    onPackFinished()
                } else {
                    failCount += 1
                }
            }

            let wasCancelled = Task.isCancelled
            isBulkDownloading = false
            bulkStatusText = nil
            bulkProgress = 0
            bulkBytesReceived = 0
            bulkTotalBytes = 0
            bulkCompletedPacks = 0
            bulkTotalPacks = 0
            bulkTask = nil
            if !wasCancelled {
                onComplete(okCount, failCount)
            }
        }
    }

    func cancelBulkDownload() {
        bulkTask?.cancel()
        bulkTask = nil
        isBulkDownloading = false
        bulkStatusText = nil
        bulkProgress = 0
        bulkBytesReceived = 0
        bulkTotalBytes = 0
        bulkCompletedPacks = 0
        bulkTotalPacks = 0
    }

    func removeAllDownloads(packs: [IconPack]) {
        cancelBulkDownload()
        for pack in packs where !pack.isBundled {
            removeDownload(for: pack)
        }
    }

    func downloadedBytes(for pack: IconPack) -> Int64 {
        let dir = extractedDirectory(for: pack)
        guard let enumerator = FileManager.default.enumerator(
            at: dir,
            includingPropertiesForKeys: [.fileSizeKey]
        ) else { return 0 }
        var total: Int64 = 0
        for case let file as URL in enumerator {
            if let sz = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                total += Int64(sz)
            }
        }
        return total
    }

    static func formatBytes(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
