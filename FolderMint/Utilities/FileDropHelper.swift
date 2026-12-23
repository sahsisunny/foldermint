import Foundation
import UniformTypeIdentifiers

enum FileDropHelper {
    static func extractFileURLs(from providers: [NSItemProvider], completion: @escaping @Sendable ([URL]) -> Void) {
        let group = DispatchGroup()
        let lock = NSLock()
        var urls: [URL] = []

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
                    lock.lock()
                    urls.append(resolved.standardizedFileURL)
                    lock.unlock()
                }
            }
        }

        group.notify(queue: .main) {
            // Preserve order while deduplicating standardized paths.
            var seen = Set<String>()
            let unique = urls.filter { seen.insert($0.path).inserted }
            completion(unique)
        }
    }
}
