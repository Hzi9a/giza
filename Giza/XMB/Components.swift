import SwiftUI

struct BackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .semibold))
                Text("Back")
                    .font(.system(size: 12, weight: .light))
            }
            .foregroundColor(.white.opacity(0.7))
        }
        .buttonStyle(.plain)
    }
}

struct TrackRow: View {
    let track: Track
    let rowHeight: CGFloat
    var isCurrent = false

    var body: some View {
        HStack(spacing: 12) {
            AsyncImage(url: track.artworkURL(size: 120)) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Color.white.opacity(0.07)
                }
            }
            .frame(width: 34, height: 34)
            .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 15, weight: .regular))
                    .lineLimit(1)
                Text(track.subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if isCurrent {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.85))
            }

            if let duration = track.durationText {
                Text(duration)
                    .font(.system(size: 12))
                    .foregroundColor(Palette.dim)
            }
        }
        .foregroundColor(.white.opacity(0.85))
        .frame(height: rowHeight)
        .contentShape(Rectangle())
    }
}
