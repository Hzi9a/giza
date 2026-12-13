import SwiftUI

struct LyricsSheet: View {
    let lines: [LyricLine]
    let elapsed: Double
    let layout: XMBLayout
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(Color.white.opacity(0.28))
                .frame(width: 36, height: 4)
                .padding(.top, 8)
                .padding(.bottom, 8)

            HStack {
                Text("Lyrics")
                    .font(.system(size: 15, weight: .light))
                Spacer()
                Text("LRCLIB")
                    .font(.system(size: 9))
                    .foregroundColor(Palette.dim)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 6)

            if lines.isEmpty {
                Text("No lyrics found.")
                    .font(.system(size: 12))
                    .foregroundColor(Palette.dim)
                    .padding(.top, 20)
                Spacer(minLength: 0)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(lines) { line in
                                Text(line.text)
                                    .font(.system(size: 14, weight: line.id == current?.id ? .regular : .light))
                                    .foregroundColor(.white.opacity(line.id == current?.id ? 1 : 0.42))
                                    .id(line.id)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                    }
                    .onAppear {
                        if let current {
                            proxy.scrollTo(current.id, anchor: .center)
                        }
                    }
                }
            }
        }
        .frame(height: sheetHeight)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.6)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, layout.isLandscape ? 8 : 12)
    }

    private var current: LyricLine? {
        guard lines.contains(where: { $0.time >= 0 }) else { return nil }
        return lines.last { $0.time >= 0 && $0.time <= elapsed }
    }

    private var sheetHeight: CGFloat {
        layout.isLandscape
            ? min(layout.size.height * 0.78, 320)
            : min(layout.size.height * 0.58, 440)
    }
}
