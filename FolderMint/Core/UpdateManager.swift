import AppKit
import CryptoKit
import Foundation
import Observation

struct UpdateManifest: Codable, Sendable {
    struct EditionDTO: Codable, Sendable {
        let fileName: String?
        let downloadURL: String?
        let sha256: String?
        let sizeBytes: Int64?
        let zipFileName: String?
        let zipURL: String?
        let zipSHA256: String?
        let zipSizeBytes: Int64?
    }

    struct EditionsDTO: Codable, Sendable {
        let slim: EditionDTO?
        let full: EditionDTO?
    }

    let version: String
    let notes: String
    let downloadURL: String?
    let sha256: String?
    let zipURL: String?
    let zipSHA256: String?
    let zipSizeBytes: Int64?
    let editions: EditionsDTO?
}

enum UpdateInstallState: Equatable, Sendable {
    case idle
    case downloading(progress: Double?, bytesReceived: Int64, bytesTotal: Int64)
    case verifying
    case extracting
    case installing
    case failed(String)

    var isBusy: Bool {
        switch self {
        case .downloading, .verifying, .extracting, .installing:
            return true
        case .idle, .failed:
            return false
        }
    }
}

enum UpdateInstallError: LocalizedError, Sendable {
    case missingZipOrChecksum
    case invalidDestination(String)
    case insecureRedirect
    case badHTTPStatus(Int)
    case checksumMismatch
    case extractionFailed
    case missingAppBundle
    case invalidAppBundle(String)
    case signatureVerificationFailed
    case teamIdentifierMismatch
    case helperLaunchFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingZipOrChecksum:
            return "This release doesn’t include a verified zip update. Use Download DMG instead."
        case .invalidDestination(let reason):
            return reason
        case .insecureRedirect:
            return "Update download was blocked because it redirected to a non-HTTPS URL."
        case .badHTTPStatus(let code):
            return "Update server returned HTTP \(code)."
        case .checksumMismatch:
            return "Downloaded update failed SHA-256 verification and was discarded. Please retry."
        case .extractionFailed:
            return "Couldn’t extract the downloaded update archive."
        case .missingAppBundle:
            return "The downloaded archive didn’t contain a valid FolderMint.app bundle."
        case .invalidAppBundle(let detail):
            return "Downloaded update failed bundle validation: \(detail)"
        case .signatureVerificationFailed:
            return "Downloaded app failed macOS code signature verification and was discarded."
        case .teamIdentifierMismatch:
            return "Downloaded app’s signing team didn’t match the installed app."
        case .helperLaunchFailed(let detail):
            return "Couldn’t start the update installer: \(detail)"
        }
    }
}

@MainActor
@Observable
final class UpdateManager {
    private(set) var isChecking = false
    private(set) var lastResult: UpdateCheckResult?
    private(set) var installState: UpdateInstallState = .idle
    let currentEdition: UpdateEdition

    private let feedURL: URL?
    private let currentBundleURL: URL
    private let currentBundleID: String
    private let currentVersion: String
    private let onTerminate: @MainActor () -> Void
    private var installTask: Task<Void, Never>?

    init(
        feedURL: URL? = AppConfig.updateFeedURL,
        edition: UpdateEdition? = nil,
        currentBundleURL: URL = Bundle.main.bundleURL,
        currentBundleID: String = Bundle.main.bundleIdentifier ?? "com.foldermint.app",
        currentVersion: String = AppConfig.versionString,
        onTerminate: @escaping @MainActor () -> Void = { NSApp.terminate(nil) }
    ) {
        self.feedURL = feedURL
        self.currentEdition = edition ?? Self.detectCurrentEdition()
        self.currentBundleURL = currentBundleURL.standardizedFileURL
        self.currentBundleID = currentBundleID
        self.currentVersion = currentVersion
        self.onTerminate = onTerminate
    }

    func checkForUpdates() async {
        guard !installState.isBusy else { return }
        isChecking = true
        defer { isChecking = false }

        guard let feedURL else {
            lastResult = UpdateCheckResult(state: .notConfigured, checkedAt: Date())
            return
        }

        guard feedURL.scheme?.lowercased() == "https" else {
            lastResult = UpdateCheckResult(state: .failed("Update feed must use HTTPS."), checkedAt: Date())
            return
        }

        do {
            var request = URLRequest(url: feedURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
            request.setValue("\(AppConfig.appName)/\(currentVersion)", forHTTPHeaderField: "User-Agent")

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                lastResult = UpdateCheckResult(state: .failed("Update server returned an unexpected response."), checkedAt: Date())
                return
            }
            if let finalScheme = http.url?.scheme?.lowercased(), finalScheme != "https" {
                lastResult = UpdateCheckResult(state: .failed("Update feed redirected to a non-HTTPS URL."), checkedAt: Date())
                return
            }
            let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
            if let payload = Self.resolveAvailableUpdate(
                from: manifest,
                currentVersion: currentVersion,
                edition: currentEdition
            ) {
                if case .failed = installState {
                    installState = .idle
                }
                lastResult = UpdateCheckResult(
                    state: .updateAvailable(payload),
                    checkedAt: Date()
                )
            } else {
                installState = .idle
                lastResult = UpdateCheckResult(state: .upToDate(currentVersion: currentVersion), checkedAt: Date())
            }
        } catch {
            lastResult = UpdateCheckResult(
                state: .failed("Couldn’t reach the update server right now. Check your connection and try again."),
                checkedAt: Date()
            )
        }
    }

    func startInAppUpdate() {
        guard !installState.isBusy,
              case .updateAvailable(let payload) = lastResult?.state else {
            return
        }
        installTask?.cancel()
        installTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.performInAppUpdate(payload)
        }
    }

    func cancelInAppUpdate() {
        guard case .downloading = installState else { return }
        installTask?.cancel()
        installTask = nil
        installState = .idle
    }

    func dismissInstallError() {
        if case .failed = installState {
            installState = .idle
        }
    }

    private func performInAppUpdate(_ payload: UpdatePayload) async {
        guard payload.supportsInAppUpdate,
              let zipURL = payload.zipURL,
              let expectedSHA = payload.zipSHA256?.lowercased() else {
            installState = .failed(UpdateInstallError.missingZipOrChecksum.localizedDescription)
            return
        }

        if let destinationProblem = Self.validateInstallDestination(currentBundleURL) {
            installState = .failed(destinationProblem)
            return
        }

        let fm = FileManager.default
        let workDir = fm.temporaryDirectory.appendingPathComponent("foldermint-update-\(UUID().uuidString)", isDirectory: true)
        let zipPath = workDir.appendingPathComponent("update.zip")
        let extractDir = workDir.appendingPathComponent("extracted", isDirectory: true)
        var handedOffToInstaller = false

        defer {
            if !handedOffToInstaller {
                try? fm.removeItem(at: workDir)
            }
        }

        do {
            try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)

            let expectedSize = max(0, payload.zipSizeBytes ?? 0)
            installState = .downloading(progress: nil, bytesReceived: 0, bytesTotal: expectedSize)

            try await downloadZip(
                from: zipURL,
                to: zipPath,
                expectedBytesHint: expectedSize
            )

            try Task.checkCancellation()
            installState = .verifying

            let actualSHA = try await Task.detached(priority: .userInitiated) {
                try Self.computeFileSHA256(at: zipPath)
            }.value

            guard actualSHA == expectedSHA else {
                throw UpdateInstallError.checksumMismatch
            }

            try Task.checkCancellation()
            installState = .extracting

            let stagedApp = try await Task.detached(priority: .userInitiated) { [currentBundleID, currentBundleURL] () -> URL in
                let extractedApp = try Self.extractAndLocateApp(
                    zipURL: zipPath,
                    into: extractDir
                )
                try Self.validateExtractedApp(
                    at: extractedApp,
                    expectedBundleID: currentBundleID,
                    expectedVersion: payload.version,
                    currentAppURL: currentBundleURL,
                    verifyCodeSignature: true
                )
                return extractedApp
            }.value

            try Task.checkCancellation()
            installState = .installing

            // Remove the downloaded archive before handing workDir to the swap helper.
            try? fm.removeItem(at: zipPath)

            try Self.launchSwapAndRelaunchHelper(
                stagedAppURL: stagedApp,
                targetAppURL: currentBundleURL,
                workDirURL: workDir,
                pid: ProcessInfo.processInfo.processIdentifier
            )

            handedOffToInstaller = true
            // Brief pause lets the UI render "Installing & restarting…" before terminating.
            try? await Task.sleep(for: .milliseconds(150))
            onTerminate()
        } catch is CancellationError {
            installState = .idle
        } catch {
            installState = .failed(error.localizedDescription)
        }
    }

    private func downloadZip(
        from url: URL,
        to destination: URL,
        expectedBytesHint: Int64
    ) async throws {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 300)
        request.setValue("\(AppConfig.appName)/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        let downloader = ZipFileDownloader(
            destination: destination,
            expectedBytesHint: expectedBytesHint,
            onProgress: { [weak self] received, total in
                guard let self else { return }
                let fraction = total > 0 ? min(1.0, Double(received) / Double(total)) : nil
                self.installState = .downloading(progress: fraction, bytesReceived: received, bytesTotal: total)
            }
        )

        try await downloader.download(request: request)
    }

    nonisolated static func computeFileSHA256(at url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        var hasher = SHA256()
        let chunkSize = 1024 * 1024
        while true {
            let chunk = try handle.read(upToCount: chunkSize) ?? Data()
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Manifest, Edition & Validation Helpers

    nonisolated static func detectCurrentEdition(
        catalogURL: URL? = Bundle.main.resourceURL?.appendingPathComponent("IconPacks/catalog.json")
    ) -> UpdateEdition {
        guard let catalogURL,
              let data = try? Data(contentsOf: catalogURL),
              let manifest = try? JSONDecoder().decode(CatalogManifest.self, from: data),
              !manifest.packs.isEmpty else {
            return .slim
        }
        return manifest.packs.allSatisfy { $0.isBundled == true } ? .full : .slim
    }

    nonisolated static func resolveAvailableUpdate(
        from manifest: UpdateManifest,
        currentVersion: String,
        edition: UpdateEdition
    ) -> UpdatePayload? {
        guard isNewerVersion(manifest.version, than: currentVersion) else {
            return nil
        }

        let editionDTO: UpdateManifest.EditionDTO? = (edition == .full)
            ? manifest.editions?.full
            : manifest.editions?.slim

        let dmgString = editionDTO?.downloadURL ?? manifest.downloadURL
        let dmgURL = dmgString.flatMap(httpsURL(from:))

        let zipString: String?
        let zipSHARaw: String?
        let zipSize: Int64?

        if let editionZip = editionDTO?.zipURL {
            zipString = editionZip
            zipSHARaw = editionDTO?.zipSHA256
            zipSize = editionDTO?.zipSizeBytes
        } else if edition == .slim {
            zipString = manifest.zipURL
            zipSHARaw = manifest.zipSHA256
            zipSize = manifest.zipSizeBytes
        } else {
            zipString = nil
            zipSHARaw = nil
            zipSize = nil
        }

        let zipURL = zipString.flatMap(httpsURL(from:))
        let zipSHA = normalizedSHA256(zipSHARaw)

        guard dmgURL != nil || (zipURL != nil && zipSHA != nil) else {
            return nil
        }

        return UpdatePayload(
            version: manifest.version,
            notes: manifest.notes,
            edition: edition,
            dmgURL: dmgURL,
            zipURL: zipURL,
            zipSHA256: zipSHA,
            zipSizeBytes: zipSize
        )
    }

    nonisolated static func validateInstallDestination(_ bundleURL: URL) -> String? {
        let path = bundleURL.standardizedFileURL.path
        if bundleURL.pathExtension.lowercased() != "app" {
            return "In-app updates require running FolderMint.app. Use Download DMG instead."
        }
        if path.contains("/AppTranslocation/") {
            return "Move FolderMint.app to Applications first so it can update itself, or use Download DMG."
        }
        if let values = try? bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey]),
           values.volumeIsReadOnly == true {
            return "FolderMint is running from a read-only disk image. Move it to Applications first, or use Download DMG."
        }
        let parentURL = bundleURL.deletingLastPathComponent()
        if !FileManager.default.isWritableFile(atPath: parentURL.path) {
            return "FolderMint doesn’t have permission to update “\(parentURL.lastPathComponent)”. Use Download DMG or move it to a writable folder."
        }
        return nil
    }

    nonisolated static func extractAndLocateApp(zipURL: URL, into extractDir: URL) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: extractDir, withIntermediateDirectories: true)

        let status = runProcess(
            executable: "/usr/bin/ditto",
            arguments: ["-x", "-k", zipURL.path, extractDir.path]
        ).terminationStatus

        guard status == 0 else {
            throw UpdateInstallError.extractionFailed
        }

        let entries = try fm.contentsOfDirectory(
            at: extractDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        let appBundles = entries.filter { url in
            url.pathExtension.lowercased() == "app" &&
            ((try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true)
        }
        guard appBundles.count == 1, let appURL = appBundles.first else {
            throw UpdateInstallError.missingAppBundle
        }
        return appURL
    }

    nonisolated static func validateExtractedApp(
        at appURL: URL,
        expectedBundleID: String,
        expectedVersion: String,
        currentAppURL: URL? = nil,
        verifyCodeSignature: Bool = true
    ) throws {
        let infoPlistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let plistData = try? Data(contentsOf: infoPlistURL),
              let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else {
            throw UpdateInstallError.invalidAppBundle("Missing Info.plist.")
        }

        let bundleID = plist["CFBundleIdentifier"] as? String
        guard bundleID == expectedBundleID else {
            throw UpdateInstallError.invalidAppBundle("Bundle identifier mismatch.")
        }

        let version = plist["CFBundleShortVersionString"] as? String
        guard let version, !version.isEmpty else {
            throw UpdateInstallError.invalidAppBundle("Missing version string.")
        }
        guard version == expectedVersion || isNewerVersion(version, than: expectedVersion) else {
            throw UpdateInstallError.invalidAppBundle("Expected version \(expectedVersion) but found \(version).")
        }

        if verifyCodeSignature {
            let verifyResult = runProcess(
                executable: "/usr/bin/codesign",
                arguments: ["--verify", "--deep", "--strict", appURL.path]
            )
            guard verifyResult.terminationStatus == 0 else {
                throw UpdateInstallError.signatureVerificationFailed
            }

            if let currentAppURL,
               let currentTeam = codeSigningTeamIdentifier(for: currentAppURL) {
                let candidateTeam = codeSigningTeamIdentifier(for: appURL)
                guard candidateTeam == currentTeam else {
                    throw UpdateInstallError.teamIdentifierMismatch
                }
            }
        }
    }

    nonisolated static func codeSigningTeamIdentifier(for appURL: URL) -> String? {
        let result = runProcess(
            executable: "/usr/bin/codesign",
            arguments: ["-dv", "--verbose=4", appURL.path],
            captureStderr: true
        )
        guard result.terminationStatus == 0 else { return nil }
        for line in result.stderr.split(separator: "\n") {
            let text = line.trimmingCharacters(in: .whitespaces)
            if text.hasPrefix("TeamIdentifier=") {
                let value = String(text.dropFirst("TeamIdentifier=".count))
                return (value.isEmpty || value == "not set") ? nil : value
            }
        }
        return nil
    }

    nonisolated private static func launchSwapAndRelaunchHelper(
        stagedAppURL: URL,
        targetAppURL: URL,
        workDirURL: URL,
        pid: Int32
    ) throws {
        let fm = FileManager.default
        let backupAppURL = targetAppURL
            .deletingLastPathComponent()
            .appendingPathComponent(".\(targetAppURL.deletingPathExtension().lastPathComponent)-backup-\(UUID().uuidString).app")

        let scriptURL = fm.temporaryDirectory
            .appendingPathComponent("foldermint-updater-\(UUID().uuidString).sh")

        let script = """
        #!/bin/sh
        PID="$1"
        STAGED_APP="$2"
        TARGET_APP="$3"
        BACKUP_APP="$4"
        WORK_DIR="$5"

        # Wait up to 30 seconds for the running app process to exit.
        ATTEMPTS=0
        while kill -0 "$PID" 2>/dev/null; do
            ATTEMPTS=$((ATTEMPTS + 1))
            if [ "$ATTEMPTS" -ge 150 ]; then
                exit 1
            fi
            sleep 0.2
        done

        rm -rf "$BACKUP_APP"
        if ! mv "$TARGET_APP" "$BACKUP_APP"; then
            rm -rf "$WORK_DIR"
            rm -f "$0"
            exit 1
        fi

        if /usr/bin/ditto "$STAGED_APP" "$TARGET_APP"; then
            rm -rf "$BACKUP_APP"
            rm -rf "$WORK_DIR"
            /usr/bin/open -n "$TARGET_APP"
            rm -f "$0"
            exit 0
        else
            rm -rf "$TARGET_APP"
            mv "$BACKUP_APP" "$TARGET_APP"
            rm -rf "$WORK_DIR"
            /usr/bin/open -n "$TARGET_APP"
            rm -f "$0"
            exit 1
        fi
        """

        do {
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptURL.path)

            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/sh")
            proc.arguments = [
                scriptURL.path,
                String(pid),
                stagedAppURL.path,
                targetAppURL.path,
                backupAppURL.path,
                workDirURL.path,
            ]
            proc.standardInput = FileHandle.nullDevice
            proc.standardOutput = FileHandle.nullDevice
            proc.standardError = FileHandle.nullDevice
            try proc.run()
        } catch {
            try? fm.removeItem(at: scriptURL)
            throw UpdateInstallError.helperLaunchFailed(error.localizedDescription)
        }
    }

    nonisolated private static func httpsURL(from string: String) -> URL? {
        guard let url = URL(string: string),
              url.scheme?.lowercased() == "https" else {
            return nil
        }
        return url
    }

    nonisolated private static func normalizedSHA256(_ raw: String?) -> String? {
        guard let cleaned = raw?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              cleaned.count == 64,
              cleaned.allSatisfy({ $0.isHexDigit }) else {
            return nil
        }
        return cleaned
    }

    nonisolated private static func runProcess(
        executable: String,
        arguments: [String],
        captureStderr: Bool = false
    ) -> (terminationStatus: Int32, stderr: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments

        let errPipe = captureStderr ? Pipe() : nil
        if let errPipe {
            proc.standardError = errPipe
        } else {
            proc.standardError = FileHandle.nullDevice
        }
        proc.standardOutput = FileHandle.nullDevice

        do {
            try proc.run()
            let errData = errPipe?.fileHandleForReading.readDataToEndOfFile() ?? Data()
            proc.waitUntilExit()
            return (proc.terminationStatus, String(decoding: errData, as: UTF8.self))
        } catch {
            return (-1, error.localizedDescription)
        }
    }

    nonisolated static func isNewerVersion(_ candidate: String, than current: String) -> Bool {
        let cParts = candidate.split(separator: ".").compactMap { Int($0) }
        let curParts = current.split(separator: ".").compactMap { Int($0) }
        let count = max(cParts.count, curParts.count)
        for i in 0..<count {
            let c = i < cParts.count ? cParts[i] : 0
            let cur = i < curParts.count ? curParts[i] : 0
            if c != cur { return c > cur }
        }
        return false
    }
}

private final class ZipFileDownloader: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let destination: URL
    private let expectedBytesHint: Int64
    private let onProgress: @MainActor (Int64, Int64) -> Void

    private let lock = NSLock()
    private var continuation: CheckedContinuation<Void, Error>?
    private var task: URLSessionDownloadTask?
    private var session: URLSession?
    private var finished = false
    private var lastReportedBytes: Int64 = 0
    private var moveError: Error?

    init(
        destination: URL,
        expectedBytesHint: Int64,
        onProgress: @escaping @MainActor (Int64, Int64) -> Void
    ) {
        self.destination = destination
        self.expectedBytesHint = expectedBytesHint
        self.onProgress = onProgress
    }

    func download(request: URLRequest) async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
                lock.lock()
                if Task.isCancelled {
                    finished = true
                    lock.unlock()
                    cont.resume(throwing: CancellationError())
                    return
                }
                self.continuation = cont
                let config = URLSessionConfiguration.ephemeral
                config.timeoutIntervalForRequest = 60
                config.timeoutIntervalForResource = 600
                let urlSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)
                let downloadTask = urlSession.downloadTask(with: request)
                self.session = urlSession
                self.task = downloadTask
                lock.unlock()
                downloadTask.resume()
            }
        } onCancel: {
            self.cancel()
        }
    }

    private func cancel() {
        lock.lock()
        let activeTask = task
        let activeSession = session
        lock.unlock()
        activeTask?.cancel()
        activeSession?.invalidateAndCancel()
    }

    private func finish(with result: Result<Void, Error>) {
        lock.lock()
        guard !finished else {
            lock.unlock()
            return
        }
        finished = true
        let cont = continuation
        continuation = nil
        let activeSession = session
        session = nil
        task = nil
        lock.unlock()

        activeSession?.finishTasksAndInvalidate()
        switch result {
        case .success:
            cont?.resume()
        case .failure(let error):
            cont?.resume(throwing: error)
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        guard request.url?.scheme?.lowercased() == "https" else {
            completionHandler(nil)
            finish(with: .failure(UpdateInstallError.insecureRedirect))
            return
        }
        completionHandler(request)
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let effectiveTotal = max(totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : 0, expectedBytesHint)
        lock.lock()
        let shouldReport = (totalBytesWritten - lastReportedBytes >= 64 * 1024) || (effectiveTotal > 0 && totalBytesWritten >= effectiveTotal)
        if shouldReport {
            lastReportedBytes = totalBytesWritten
        }
        lock.unlock()

        if shouldReport {
            let callback = onProgress
            Task { @MainActor in
                callback(totalBytesWritten, effectiveTotal)
            }
        }
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didFinishDownloadingTo location: URL
    ) {
        if let http = downloadTask.response as? HTTPURLResponse {
            guard (200..<300).contains(http.statusCode) else {
                lock.lock()
                moveError = UpdateInstallError.badHTTPStatus(http.statusCode)
                lock.unlock()
                return
            }
            if let finalScheme = http.url?.scheme?.lowercased(), finalScheme != "https" {
                lock.lock()
                moveError = UpdateInstallError.insecureRedirect
                lock.unlock()
                return
            }
        }

        let fm = FileManager.default
        do {
            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }
            try fm.moveItem(at: location, to: destination)
        } catch {
            lock.lock()
            moveError = error
            lock.unlock()
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            if (error as NSError).code == NSURLErrorCancelled {
                finish(with: .failure(CancellationError()))
            } else {
                finish(with: .failure(error))
            }
            return
        }

        lock.lock()
        let storedError = moveError
        lock.unlock()
        if let storedError {
            finish(with: .failure(storedError))
        } else {
            finish(with: .success(()))
        }
    }
}
