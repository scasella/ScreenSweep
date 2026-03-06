@preconcurrency import Foundation
import ObjectiveC

/// Bridges NSMetadataQuery (run-loop-based) to async/await.
/// Must run on @MainActor since NSMetadataQuery requires a run loop.
@MainActor
final class SpotlightQuery {
    func findScreenshotPaths() async -> [String] {
        await withCheckedContinuation { continuation in
            let query = NSMetadataQuery()
            query.predicate = NSPredicate(format: "kMDItemIsScreenCapture == 1")
            query.searchScopes = [NSMetadataQueryLocalComputerScope]
            query.sortDescriptors = [NSSortDescriptor(key: kMDItemContentCreationDate as String, ascending: false)]

            var resumed = false

            let finish: () -> Void = {
                guard !resumed else { return }
                resumed = true
                query.stop()

                var paths: [String] = []
                for i in 0..<query.resultCount {
                    if let item = query.result(at: i) as? NSMetadataItem,
                       let path = item.value(forAttribute: kMDItemPath as String) as? String {
                        paths.append(path)
                    }
                }
                continuation.resume(returning: paths)
            }

            NotificationCenter.default.addObserver(
                forName: .NSMetadataQueryDidFinishGathering,
                object: query,
                queue: .main
            ) { notification in
                NotificationCenter.default.removeObserver(notification)
                finish()
            }

            // Timeout after 10s
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                finish()
            }

            query.start()
        }
    }
}
