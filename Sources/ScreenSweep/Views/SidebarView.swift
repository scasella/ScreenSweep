import SwiftUI

struct SidebarView: View {
    @Environment(ScreenshotStore.self) private var store

    var body: some View {
        @Bindable var store = store
        List(selection: $store.currentSection) {
            Section("Library") {
                Label {
                    HStack {
                        Text(ViewSection.allScreenshots.rawValue)
                        Spacer()
                        Text("\(store.allScreenshots.count)")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                } icon: {
                    Image(systemName: ViewSection.allScreenshots.icon)
                }
                .tag(ViewSection.allScreenshots)
            }

            Section("Triage") {
                Label {
                    HStack {
                        Text(ViewSection.triage.rawValue)
                        Spacer()
                        Text("\(store.triageScreenshots.count)")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                } icon: {
                    Image(systemName: ViewSection.triage.icon)
                }
                .tag(ViewSection.triage)
            }

            Section("Capture Type") {
                FilterRow(label: "All", icon: "photo.on.rectangle.angled", count: currentSourceCount, filter: .all)
                ForEach(CaptureType.allCases) { type in
                    FilterRow(
                        label: type.rawValue,
                        icon: type.icon,
                        count: store.captureTypeCounts[type] ?? 0,
                        filter: .captureType(type)
                    )
                }
            }
        }
        .listStyle(.sidebar)
    }

    private var currentSourceCount: Int {
        store.currentSection == .allScreenshots ? store.allScreenshots.count : store.triageScreenshots.count
    }
}

private struct FilterRow: View {
    let label: String
    let icon: String
    let count: Int
    let filter: FilterType

    @Environment(ScreenshotStore.self) private var store

    var body: some View {
        Button {
            store.filter = filter
        } label: {
            Label {
                HStack {
                    Text(label)
                    Spacer()
                    Text("\(count)")
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            } icon: {
                Image(systemName: icon)
            }
        }
        .buttonStyle(.plain)
        .padding(.vertical, 2)
        .background(store.filter == filter ? Color.accentColor.opacity(0.15) : .clear)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
