import SwiftUI

struct ScreenshotDetailView: View {
    let screenshot: Screenshot

    @Environment(ScreenshotStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Full preview
                if let image = store.thumbnailCache[screenshot.url] {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(radius: 4)
                } else {
                    Rectangle()
                        .fill(.quaternary)
                        .aspectRatio(16/9, contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            ProgressView()
                        }
                }

                // Metadata
                GroupBox("Details") {
                    VStack(alignment: .leading, spacing: 8) {
                        metadataRow("Filename", screenshot.filename)
                        metadataRow("Date", screenshot.date.formatted(date: .long, time: .shortened))
                        metadataRow("Dimensions", screenshot.dimensions)
                        metadataRow("Size", screenshot.formattedSize)
                        metadataRow("Type", screenshot.captureType.rawValue)
                        metadataRow("Location", screenshot.url.deletingLastPathComponent().path)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
        .frame(minWidth: 260, idealWidth: 300)
    }

    private func metadataRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.callout)
                .textSelection(.enabled)
        }
    }
}
