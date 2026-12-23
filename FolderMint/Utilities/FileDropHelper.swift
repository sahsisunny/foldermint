import Foundation
import UniformTypeIdentifiers

enum FileDropHelper {
    private final class URLCollector: @unchecked Sendable {
        private let lock = NSLock()
        private var urls: [URL] = []

        func append(_ url: URL) {
            lock.lock()
            urls.append(url)
            lock.unlock()
        }

        func snapshotUnique() -> [URL] {
            lock.lock()
            let current = urls
            lock.unlock()
            var seen = Set<String>()
            return current.filter { seen.insert($0.path).inserted }
        }
    }

    static func extractFileURLs(from providers: [NSItemProvider], completion: @escaping @Sendable ([URL]) -> Void) {
        let group = DispatchGroup()
        let collector = URLCollector()

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                var resolved: URL?
                if let data = item as? Data,
                   let url = URL(dataRepresentation: data, relativeTo: nil) {
                    resolved = url
                } else if let url = item as? URL {
                    resolved = url
                } else if let nsURL = item as? NSURL {
                    resolved = nsURL as URL
                } else if let path = item as? String {
                    resolved = URL(string: path) ?? URL(fileURLWithPath: path)
                }
                if let resolved {
                    collector.append(resolved.standardizedFileURL)
                }
            }
        }

        group.notify(queue: .main) {
            // Preserve order while deduplicating standardized paths.
            completion(collector.snapshotUnique())
        }
    }
}
