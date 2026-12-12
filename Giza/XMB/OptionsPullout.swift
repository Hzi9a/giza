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

                option("Play now", "play.fill")
                option("Play next", "text.line.first.and.arrowtriangle.forward")
                option("Add to playlist", "text.badge.plus")
                option("Download", "arrow.down.circle")
                option("Info", "info.circle")

                Spacer(minLength: 0)
            }
            .frame(width: 232)
            .background(.ultraThinMaterial)
            .ignoresSafeArea(edges: .vertical)
        }
    }

    private func option(_ title: String, _ symbol: String) -> some View {
        Button(action: onDismiss) {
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
