import SwiftUI

/// PS3's triangle-menu: a panel that slides out from the right edge.
struct OptionsPullout: View {
    let item: XMBItem
    let onDismiss: () -> Void

    var body: some View {
        ZStack(alignment: .trailing) {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture(perform: onDismiss)

            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
                    .lineLimit(2)
                    .padding(.horizontal, 18)
                    .padding(.top, 24)
                    .padding(.bottom, 12)

                option("Play now", "play.fill", action: {
                    if let track = item.track {
                        PlayerEngine.shared.play(track)
                    }
                    onDismiss()
                })
                option("Play next", "text.line.first.and.arrowtriangle.forward", action: {
                    if let track = item.track {
                        PlayerEngine.shared.playNext(track)
                    }
                    onDismiss()
                })
                if let track = item.track {
                    if MediaStore.shared.isDownloaded(track.id) {
                        option("Remove download", "trash", action: {
                            MediaStore.shared.remove(track)
                            onDismiss()
                        })
                    } else {
                        option("Download", "arrow.down.circle", action: {
                            MediaStore.shared.download(track)
                            onDismiss()
                        })
                    }
                }
                option("Info", "info.circle", action: onDismiss)

                Spacer(minLength: 0)
            }
            .frame(width: 232)
            .background(.ultraThinMaterial)
            .ignoresSafeArea(edges: .vertical)
        }
    }

    private func option(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .light))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .light))
                Spacer(minLength: 0)
            }
            .foregroundColor(.white.opacity(0.85))
            .frame(height: 44)
            .padding(.horizontal, 18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
