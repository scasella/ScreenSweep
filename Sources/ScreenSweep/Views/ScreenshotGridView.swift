import SwiftUI

struct ScreenshotGridView: View {
    @Environment(ScreenshotStore.self) private var store
    @State private var inspectedScreenshot: Screenshot?

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 12)]
    private let thumbnailSize = CGSize(width: 160, height: 120)

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            // Operation banner
            operationBanner

            if store.displayedScreenshots.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(store.displayedScreenshots) { screenshot in
                            ThumbnailView(
                                screenshot: screenshot,
                                isSelected: store.selectedURLs.contains(screenshot.url),
                                thumbnailSize: thumbnailSize
                            )
                            .onTapGesture(count: 2) {
                                inspectedScreenshot = screenshot
                            }
                            .onTapGesture(count: 1) {
                                if NSEvent.modifierFlags.contains(.command) {
                                    store.toggleSelection(screenshot.url)
                                } else {
                                    store.selectedURLs = [screenshot.url]
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .inspector(isPresented: Binding(
            get: { inspectedScreenshot != nil },
            set: { if !$0 { inspectedScreenshot = nil } }
        )) {
            if let screenshot = inspectedScreenshot {
                ScreenshotDetailView(screenshot: screenshot)
            }
        }
        .navigationTitle(store.currentSection.rawValue)
        .navigationSubtitle(subtitle)
        .searchable(text: $store.searchText, prompt: "Filter by filename")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Picker("Sort", selection: $store.sortOrder) {
                    ForEach(SortOrder.allCases) { order in
                        Text(order.rawValue).tag(order)
                    }
                }
                .pickerStyle(.menu)
                .frame(width: 140)

                Button {
                    Task { await store.scan(); await store.loadTriage() }
                } label: {
                    Label("Rescan", systemImage: "arrow.clockwise")
                }
                .keyboardShortcut("r", modifiers: .command)

                Divider()

                Button {
                    store.selectAll()
                } label: {
                    Label("Select All", systemImage: "checkmark.circle")
                }
                .keyboardShortcut("a", modifiers: .command)
                .disabled(store.displayedScreenshots.isEmpty)

                if store.currentSection == .allScreenshots {
                    Button {
                        Task { await store.moveSelectionToTriage() }
                    } label: {
                        Label("Move to Triage", systemImage: "tray.and.arrow.down")
                    }
                    .keyboardShortcut("t", modifiers: .command)
                    .disabled(store.selectedURLs.isEmpty)
                }

                Button(role: .destructive) {
                    store.showTrashConfirmation = true
                } label: {
                    Label("Trash", systemImage: "trash")
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(store.selectedURLs.isEmpty)
            }
        }
        .alert("Trash Screenshots?", isPresented: $store.showTrashConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Trash \(store.selectionCount) Screenshot\(store.selectionCount == 1 ? "" : "s")", role: .destructive) {
                Task { await store.trashSelection() }
            }
        } message: {
            Text("This will move \(store.selectionCount) screenshot\(store.selectionCount == 1 ? "" : "s") to the Trash. You can recover them from the Trash if needed.")
        }
    }

    private var subtitle: String {
        let count = store.displayedScreenshots.count
        let selected = store.selectionCount
        if selected > 0 {
            return "\(count) screenshot\(count == 1 ? "" : "s") \u{00B7} \(selected) selected"
        }
        return "\(count) screenshot\(count == 1 ? "" : "s")"
    }

    @ViewBuilder
    private var operationBanner: some View {
        switch store.operationState {
        case .idle:
            EmptyView()
        case .moving(let count):
            bannerView("Moving \(count) screenshot\(count == 1 ? "" : "s")\u{2026}", icon: "arrow.right.circle", color: .blue, showProgress: true)
        case .trashing(let count):
            bannerView("Trashing \(count) screenshot\(count == 1 ? "" : "s")\u{2026}", icon: "trash.circle", color: .orange, showProgress: true)
        case .completed(let message):
            bannerView(message, icon: "checkmark.circle.fill", color: .green, showProgress: false)
        case .failed(let message):
            bannerView(message, icon: "exclamationmark.circle.fill", color: .red, showProgress: false)
        }
    }

    private func bannerView(_ text: String, icon: String, color: Color, showProgress: Bool) -> some View {
        HStack(spacing: 8) {
            if showProgress {
                ProgressView()
                    .scaleEffect(0.6)
            } else {
                Image(systemName: icon)
            }
            Text(text)
                .font(.callout)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(color.opacity(0.1))
        .foregroundStyle(color)
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: store.currentSection == .triage ? "tray" : "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)
            if case .scanning = store.scanState {
                ProgressView("Scanning for screenshots\u{2026}")
            } else if store.currentSection == .triage {
                Text("Triage folder is empty")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("Move screenshots here to review them before trashing.")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else if !store.searchText.isEmpty {
                Text("No screenshots match \"\(store.searchText)\"")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if store.needsDirectoryAccess {
                Text("No screenshots found")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("ScreenSweep needs access to your folders to find screenshots.")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Button {
                    store.requestDirectoryAccess()
                } label: {
                    Label("Grant Folder Access", systemImage: "folder.badge.plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 8)

                Text("Tip: select your home folder to find all screenshots at once.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            } else {
                Text("No screenshots found")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text("Press \u{2318}R to rescan.")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
