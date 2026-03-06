import SwiftUI

@main
struct ScreenSweepApp: App {
    @State private var store = ScreenshotStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .frame(minWidth: 700, minHeight: 500)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1000, height: 700)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Rescan") {
                    Task {
                        await store.scan()
                        await store.loadTriage()
                    }
                }
                .keyboardShortcut("r", modifiers: .command)
            }

            CommandMenu("Screenshots") {
                Button("Select All") {
                    store.selectAll()
                }
                .keyboardShortcut("a", modifiers: .command)

                Button("Deselect All") {
                    store.deselectAll()
                }
                .keyboardShortcut(.escape, modifiers: [])

                Divider()

                Button("Move to Triage") {
                    Task { await store.moveSelectionToTriage() }
                }
                .keyboardShortcut("t", modifiers: .command)
                .disabled(store.selectedURLs.isEmpty)

                Button("Trash Selected") {
                    store.showTrashConfirmation = true
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(store.selectedURLs.isEmpty)

                Divider()

                Button("All Screenshots") {
                    store.currentSection = .allScreenshots
                }
                .keyboardShortcut("1", modifiers: .command)

                Button("Triage") {
                    store.currentSection = .triage
                }
                .keyboardShortcut("2", modifiers: .command)
            }
        }
    }
}
