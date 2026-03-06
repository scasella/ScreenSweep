import Foundation

enum CaptureType: String, CaseIterable, Identifiable {
    case display = "Display"
    case window = "Window"
    case selection = "Selection"
    case unknown = "Unknown"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .display: "rectangle.on.rectangle"
        case .window: "macwindow"
        case .selection: "rectangle.dashed"
        case .unknown: "questionmark.square"
        }
    }
}

enum SortOrder: String, CaseIterable, Identifiable {
    case dateNewest = "Newest First"
    case dateOldest = "Oldest First"
    case sizeSmallest = "Smallest First"
    case sizeLargest = "Largest First"
    case nameAZ = "Name A→Z"
    case nameZA = "Name Z→A"

    var id: String { rawValue }
}

struct Screenshot: Identifiable, Hashable {
    let id: URL
    let url: URL
    let filename: String
    let date: Date
    let pixelWidth: Int
    let pixelHeight: Int
    let captureType: CaptureType
    let fileSize: Int64

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }

    var dimensions: String {
        "\(pixelWidth) × \(pixelHeight)"
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
    }

    static func == (lhs: Screenshot, rhs: Screenshot) -> Bool {
        lhs.url == rhs.url
    }
}
