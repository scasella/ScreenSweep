import Foundation
import AppKit
import QuickLookThumbnailing

actor ScreenshotWorker {
    private let triageFolderName = "Screenshot Triage"

    var triageFolderURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent(triageFolderName)
    }

    // MARK: - Enrichment (from paths discovered by SpotlightQuery or directory scan)

    func enrichPaths(_ paths: [String]) -> [Screenshot] {
        paths.compactMap { path in
            enrichMetadata(for: URL(fileURLWithPath: path))
        }
    }

    // MARK: - Directory scan fallback (filename pattern only — fast)

    func scanDirectoriesByFilename(urls: [URL]) -> [Screenshot] {
        let fileURLs = collectScreenshotFiles(in: urls)
        return fileURLs.compactMap { enrichMetadata(for: $0) }
    }

    private nonisolated func collectScreenshotFiles(in dirs: [URL]) -> [URL] {
        let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "tiff", "heic", "webp"]
        var result: [URL] = []
        for dirURL in dirs {
            guard let enumerator = FileManager.default.enumerator(
                at: dirURL,
                includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            ) else { continue }

            while let obj = enumerator.nextObject() {
                guard let fileURL = obj as? URL else { continue }
                guard imageExtensions.contains(fileURL.pathExtension.lowercased()) else { continue }
                let name = fileURL.lastPathComponent
                if name.hasPrefix("Screenshot ") || name.hasPrefix("Screen Shot ") {
                    result.append(fileURL)
                }
            }
        }
        return result
    }

    // MARK: - Metadata enrichment

    private func enrichMetadata(for url: URL) -> Screenshot? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }

        var pixelWidth = 0
        var pixelHeight = 0
        var captureType: CaptureType = .unknown
        var fileSize: Int64 = 0
        var date = Date()

        if let mdItem = MDItemCreateWithURL(nil, url as CFURL) {
            if let w = MDItemCopyAttribute(mdItem, kMDItemPixelWidth) as? Int {
                pixelWidth = w
            }
            if let h = MDItemCopyAttribute(mdItem, kMDItemPixelHeight) as? Int {
                pixelHeight = h
            }
            if let d = MDItemCopyAttribute(mdItem, kMDItemContentCreationDate) as? Date {
                date = d
            }
            if let size = MDItemCopyAttribute(mdItem, kMDItemFSSize) as? Int64 {
                fileSize = size
            }
            if let typeStr = MDItemCopyAttribute(mdItem, "kMDItemScreenCaptureType" as CFString) as? String {
                switch typeStr.lowercased() {
                case "display": captureType = .display
                case "window": captureType = .window
                case "selection": captureType = .selection
                default: captureType = .unknown
                }
            }
        }

        // Fallback for file size and date
        if fileSize == 0 || date == Date() {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) {
                if fileSize == 0, let size = attrs[.size] as? Int64 {
                    fileSize = size
                }
                if let mod = attrs[.modificationDate] as? Date {
                    date = mod
                }
            }
        }

        return Screenshot(
            id: url,
            url: url,
            filename: url.lastPathComponent,
            date: date,
            pixelWidth: pixelWidth,
            pixelHeight: pixelHeight,
            captureType: captureType,
            fileSize: fileSize
        )
    }

    // MARK: - Thumbnails

    func generateThumbnail(for url: URL, size: CGSize) async -> NSImage? {
        let request = QLThumbnailGenerator.Request(
            fileAt: url,
            size: size,
            scale: 2.0,
            representationTypes: .thumbnail
        )

        do {
            let thumbnail = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
            return thumbnail.nsImage
        } catch {
            return downsizeFallback(url: url, targetSize: size)
        }
    }

    private nonisolated func downsizeFallback(url: URL, targetSize: CGSize) -> NSImage? {
        guard let image = NSImage(contentsOf: url) else { return nil }
        let sourceSize = image.size
        guard sourceSize.width > 0, sourceSize.height > 0 else { return nil }

        let scale = min(targetSize.width / sourceSize.width, targetSize.height / sourceSize.height)
        let newSize = NSSize(width: sourceSize.width * scale, height: sourceSize.height * scale)

        let resized = NSImage(size: newSize)
        resized.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: newSize),
                   from: NSRect(origin: .zero, size: sourceSize),
                   operation: .copy,
                   fraction: 1.0)
        resized.unlockFocus()
        return resized
    }

    // MARK: - File Operations

    func moveToTriage(urls: [URL]) async throws -> Int {
        let fm = FileManager.default
        let triageDir = triageFolderURL

        if !fm.fileExists(atPath: triageDir.path) {
            try fm.createDirectory(at: triageDir, withIntermediateDirectories: true)
        }

        var movedCount = 0
        for url in urls {
            let destination = triageDir.appendingPathComponent(url.lastPathComponent)
            let finalDest = resolveCollision(destination: destination)
            do {
                try fm.moveItem(at: url, to: finalDest)
                movedCount += 1
            } catch {
                continue
            }
        }
        return movedCount
    }

    func trashFiles(urls: [URL]) async throws -> Int {
        let fm = FileManager.default
        var trashedCount = 0
        for url in urls {
            do {
                try fm.trashItem(at: url, resultingItemURL: nil)
                trashedCount += 1
            } catch {
                continue
            }
        }
        return trashedCount
    }

    func loadTriageScreenshots() async -> [Screenshot] {
        let fm = FileManager.default
        let triageDir = triageFolderURL

        guard fm.fileExists(atPath: triageDir.path) else { return [] }

        do {
            let contents = try fm.contentsOfDirectory(at: triageDir, includingPropertiesForKeys: [
                .contentModificationDateKey, .fileSizeKey
            ])
            let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "tiff", "heic"]
            return contents.compactMap { url -> Screenshot? in
                guard imageExtensions.contains(url.pathExtension.lowercased()) else { return nil }
                return enrichMetadata(for: url)
            }
        } catch {
            return []
        }
    }

    private func resolveCollision(destination: URL) -> URL {
        let fm = FileManager.default
        guard fm.fileExists(atPath: destination.path) else { return destination }

        let stem = destination.deletingPathExtension().lastPathComponent
        let ext = destination.pathExtension
        let parent = destination.deletingLastPathComponent()

        for i in 1...999 {
            let candidate = parent.appendingPathComponent("\(stem) (\(i)).\(ext)")
            if !fm.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return destination
    }
}
