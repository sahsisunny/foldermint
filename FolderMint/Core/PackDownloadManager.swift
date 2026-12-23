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
    private(set) var isBulkDownloading = false
    private(set) var bulkProgress: Double = 0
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
    func downloadPack(_ pack: IconPack) async -> Bool {
        if pack.isBundled { return true }
        if isPackExtractedOnDisk(pack) {
            states[pack.id] = .downloaded
            return true
        }
        guard let urlString = pack.downloadURL, let url = URL(string: urlString) else {
            states[pack.id] = .failed("Missing download URL for \(pack.name).")
            return false
        }

        states[pack.id] = .downloading(progress: 0.02)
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
                return false
            }

            let expected = max(response.expectedContentLength, Int64(pack.downloadSizeBytes ?? 0))
            var data = Data()
            if expected > 0 { data.reserveCapacity(Int(min(expected, 64 * 1024 * 1024))) }

            var lastReported = 0.0
            for try await byte in bytes {
                data.append(byte)
                if expected > 0 {
                    let frac = min(0.92, Double(data.count) / Double(expected) * 0.92)
                    if frac - lastReported >= 0.03 {
                        lastReported = frac
                        states[pack.id] = .downloading(progress: frac)
                    }
                }
            }

            // Verify SHA-256 checksum when provided by catalog.json
            if let expectedSHA = pack.sha256?.lowercased(), !expectedSHA.isEmpty {
                let actualSHA = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                guard actualSHA == expectedSHA else {
                    states[pack.id] = .failed("Checksum mismatch — please retry download.")
                    return false
                }
            }

            states[pack.id] = .downloading(progress: 0.95)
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
                return false
            }

            if fm.fileExists(atPath: targetDir.path) {
                try fm.removeItem(at: targetDir)
            }
            try fm.moveItem(at: staging, to: targetDir)
            states[pack.id] = .downloaded
            return true
        } catch {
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
        bulkStatusText = "Preparing \(queue.count) packs…"

        bulkTask = Task { @MainActor in
            var okCount = 0
            var failCount = 0
            let total = Double(queue.count)

            for (index, pack) in queue.enumerated() {
                if Task.isCancelled { break }
                bulkStatusText = "Downloading \(pack.name) (\(index + 1) of \(queue.count))…"
                bulkProgress = Double(index) / total

                let ok = await downloadPack(pack)
                if Task.isCancelled { break }
                if ok {
                    okCount += 1
                    onPackFinished()
                } else {
                    failCount += 1
                }
                bulkProgress = Double(index + 1) / total
            }

            let wasCancelled = Task.isCancelled
            isBulkDownloading = false
            bulkStatusText = nil
            bulkProgress = 0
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
