import Foundation
import Observation

private struct UpdateManifest: Codable, Sendable {
    let version: String
    let notes: String
    let downloadURL: String
    let sha256: String?
}

@MainActor
@Observable
final class UpdateManager {
    private(set) var isChecking = false
    private(set) var lastResult: UpdateCheckResult?

    private let feedURL: URL?

    init(feedURL: URL? = AppConfig.updateFeedURL) {
        self.feedURL = feedURL
    }

    func checkForUpdates() async {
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
            request.setValue("\(AppConfig.appName)/\(AppConfig.versionString)", forHTTPHeaderField: "User-Agent")

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                lastResult = UpdateCheckResult(state: .failed("Update server returned an unexpected response."), checkedAt: Date())
                return
            }
            let manifest = try JSONDecoder().decode(UpdateManifest.self, from: data)
            if Self.isNewerVersion(manifest.version, than: AppConfig.versionString),
               let url = URL(string: manifest.downloadURL),
               url.scheme?.lowercased() == "https" {
                lastResult = UpdateCheckResult(
                    state: .updateAvailable(version: manifest.version, notes: manifest.notes, downloadURL: url),
                    checkedAt: Date()
                )
            } else {
                lastResult = UpdateCheckResult(state: .upToDate(currentVersion: AppConfig.versionString), checkedAt: Date())
            }
        } catch {
            lastResult = UpdateCheckResult(
                state: .failed("Couldn’t reach the update server right now. Check your connection and try again."),
                checkedAt: Date()
            )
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
