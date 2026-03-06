import Foundation

enum ScanState: Equatable {
    case idle
    case scanning
    case loaded(count: Int)
    case failed(String)
}

enum OperationState: Equatable {
    case idle
    case moving(count: Int)
    case trashing(count: Int)
    case completed(message: String)
    case failed(String)
}

enum ViewSection: String, CaseIterable, Identifiable {
    case allScreenshots = "All Screenshots"
    case triage = "Triage"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .allScreenshots: "photo.on.rectangle.angled"
        case .triage: "tray.and.arrow.down"
        }
    }
}

enum FilterType: Equatable, Hashable {
    case all
    case captureType(CaptureType)
}
