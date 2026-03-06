import Foundation
import AppKit
import Observation

@MainActor
@Observable
final class ScreenshotStore {
    // State
    var scanState: ScanState = .idle
    var operationState: OperationState = .idle
    var currentSection: ViewSection = .allScreenshots
    var filter: FilterType = .all
    var sortOrder: SortOrder = .dateNewest
    var searchText: String = ""
    var showTrashConfirmation = false
    var needsDirectoryAccess = false

    // Data
    var allScreenshots: [Screenshot] = []
    var triageScreenshots: [Screenshot] = []
    var selectedURLs: Set<URL> = []
    var grantedDirectories: [URL] = []

    // Thumbnail cache
    var thumbnailCache: [URL: NSImage] = [:]
    private let maxCacheSize = 300

    // Workers
    private let worker = ScreenshotWorker()
    private let spotlight = SpotlightQuery()

    // Computed
    var displayedScreenshots: [Screenshot] {
        let source = currentSection == .allScreenshots ? allScreenshots : triageScreenshots
        let filtered: [Screenshot]
        switch filter {
        case .all:
            filtered = source
        case .captureType(let type):
            filtered = source.filter { $0.captureType == type }
        }

        let searched = searchText.isEmpty ? filtered : filtered.filter {
            $0.filename.localizedCaseInsensitiveContains(searchText)
        }

        return sorted(searched)
    }

    var selectionCount: Int { selectedURLs.count }

    var captureTypeCounts: [CaptureType: Int] {
        let source = currentSection == .allScreenshots ? allScreenshots : triageScreenshots
        var counts: [CaptureType: Int] = [:]
        for s in source {
            counts[s.captureType, default: 0] += 1
        }
        return counts
    }

    // MARK: - Actions

    func scan() async {
        scanState = .scanning
        selectedURLs.removeAll()
        needsDirectoryAccess = false

        // Primary: NSMetadataQuery (in-process Spotlight — works in .app bundles)
        let paths = await spotlight.findScreenshotPaths()
        if !paths.isEmpty {
            let screenshots = await worker.enrichPaths(paths)
            allScreenshots = screenshots
            scanState = .loaded(count: screenshots.count)
            return
        }

        // Fallback: scan granted or default directories by filename pattern (fast)
        let dirs = grantedDirectories.isEmpty ? defaultScreenshotDirectories() : grantedDirectories
        let screenshots = await worker.scanDirectoriesByFilename(urls: dirs)
        if !screenshots.isEmpty {
            allScreenshots = screenshots
            scanState = .loaded(count: screenshots.count)
            return
        }

        // Nothing found — prompt user to grant access
        allScreenshots = []
        scanState = .loaded(count: 0)
        needsDirectoryAccess = true
    }

    func requestDirectoryAccess() {
        let panel = NSOpenPanel()
        panel.title = "Select folders containing screenshots"
        panel.message = "Choose one or more folders to scan for screenshots. Tip: select your home folder to find all screenshots."
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser

        panel.begin { [weak self] response in
            guard let self, response == .OK, !panel.urls.isEmpty else { return }
            Task { @MainActor in
                self.grantedDirectories = panel.urls
                self.needsDirectoryAccess = false
                await self.scan()
            }
        }
    }

    func loadTriage() async {
        let screenshots = await worker.loadTriageScreenshots()
        triageScreenshots = screenshots
    }

    func loadThumbnail(for screenshot: Screenshot, size: CGSize) async {
        guard thumbnailCache[screenshot.url] == nil else { return }

        if let image = await worker.generateThumbnail(for: screenshot.url, size: size) {
            if thumbnailCache.count >= maxCacheSize {
                let keysToRemove = Array(thumbnailCache.keys.prefix(50))
                for key in keysToRemove {
                    thumbnailCache.removeValue(forKey: key)
                }
            }
            thumbnailCache[screenshot.url] = image
        }
    }

    func toggleSelection(_ url: URL) {
        if selectedURLs.contains(url) {
            selectedURLs.remove(url)
        } else {
            selectedURLs.insert(url)
        }
    }

    func selectAll() {
        selectedURLs = Set(displayedScreenshots.map(\.url))
    }

    func deselectAll() {
        selectedURLs.removeAll()
    }

    func moveSelectionToTriage() async {
        let urls = Array(selectedURLs)
        guard !urls.isEmpty else { return }
        operationState = .moving(count: urls.count)
        do {
            let count = try await worker.moveToTriage(urls: urls)
            selectedURLs.removeAll()
            operationState = .completed(message: "Moved \(count) screenshot\(count == 1 ? "" : "s") to triage")
            await scan()
            await loadTriage()
            scheduleDismissOperation()
        } catch {
            operationState = .failed(error.localizedDescription)
            scheduleDismissOperation()
        }
    }

    func trashSelection() async {
        let urls = Array(selectedURLs)
        guard !urls.isEmpty else { return }
        operationState = .trashing(count: urls.count)
        do {
            let count = try await worker.trashFiles(urls: urls)
            selectedURLs.removeAll()
            operationState = .completed(message: "Trashed \(count) screenshot\(count == 1 ? "" : "s")")
            if currentSection == .triage {
                await loadTriage()
            } else {
                await scan()
            }
            scheduleDismissOperation()
        } catch {
            operationState = .failed(error.localizedDescription)
            scheduleDismissOperation()
        }
    }

    // MARK: - Private

    private func defaultScreenshotDirectories() -> [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            home.appendingPathComponent("Desktop"),
            home.appendingPathComponent("Downloads"),
            home.appendingPathComponent("Documents"),
            home.appendingPathComponent("Pictures"),
        ].filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func sorted(_ screenshots: [Screenshot]) -> [Screenshot] {
        switch sortOrder {
        case .dateNewest:
            screenshots.sorted { $0.date > $1.date }
        case .dateOldest:
            screenshots.sorted { $0.date < $1.date }
        case .sizeSmallest:
            screenshots.sorted { $0.fileSize < $1.fileSize }
        case .sizeLargest:
            screenshots.sorted { $0.fileSize > $1.fileSize }
        case .nameAZ:
            screenshots.sorted { $0.filename.localizedCompare($1.filename) == .orderedAscending }
        case .nameZA:
            screenshots.sorted { $0.filename.localizedCompare($1.filename) == .orderedDescending }
        }
    }

    private func scheduleDismissOperation() {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if case .completed = operationState {
                operationState = .idle
            } else if case .failed = operationState {
                operationState = .idle
            }
        }
    }
}
