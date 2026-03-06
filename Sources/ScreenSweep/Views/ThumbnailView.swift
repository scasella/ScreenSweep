import SwiftUI

struct ThumbnailView: View {
    let screenshot: Screenshot
    let isSelected: Bool
    let thumbnailSize: CGSize

    @Environment(ScreenshotStore.self) private var store
    @State private var isHovering = false

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                thumbnailImage
                    .frame(width: thumbnailSize.width, height: thumbnailSize.height)
                    .clipShape(RoundedRectangle(cornerRadius: 6))

                // Capture type badge
                if screenshot.captureType != .unknown {
                    Image(systemName: screenshot.captureType.icon)
                        .font(.caption2)
                        .padding(3)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(4)
                }

                // Selection checkmark
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.white, .blue)
                        .padding(4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color.accentColor : (isHovering ? Color.secondary.opacity(0.5) : .clear), lineWidth: isSelected ? 3 : 1)
            }
            .shadow(color: .black.opacity(isHovering ? 0.15 : 0.05), radius: isHovering ? 4 : 2)

            Text(screenshot.filename)
                .font(.caption)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: thumbnailSize.width)

            Text(screenshot.date, style: .date)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .task {
            await store.loadThumbnail(for: screenshot, size: thumbnailSize)
        }
    }

    @ViewBuilder
    private var thumbnailImage: some View {
        if let image = store.thumbnailCache[screenshot.url] {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(.quaternary)
                .overlay {
                    ProgressView()
                        .scaleEffect(0.5)
                }
        }
    }
}
