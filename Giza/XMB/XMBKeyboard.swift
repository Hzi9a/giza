import SwiftUI

/// PS3-style on-screen keyboard: a grid of square keys on a translucent panel,
/// with the query above it. No system keyboard.
struct XMBKeyboard: View {
    @Binding var text: String
    let layout: XMBLayout
    let onSubmit: () -> Void
    let onClose: () -> Void

    private let rows = ["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm.,'"]

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let horizontal: CGFloat = layout.isLandscape ? 44 : 14
            let spacing: CGFloat = 4
            let columns: CGFloat = 10
            let keyWidth = (width - horizontal * 2 - spacing * (columns - 1)) / columns
            let keyHeight: CGFloat = layout.isLandscape ? 28 : 38

            ZStack(alignment: .bottom) {
                Color.black.opacity(0.55)
                    .ignoresSafeArea()
                    .onTapGesture(perform: onClose)

                VStack(spacing: 8) {
                    HStack(spacing: 12) {
                        Text(text.isEmpty ? "Search YouTube Music" : text)
                            .font(.system(size: 15, weight: .light))
                            .foregroundColor(text.isEmpty ? .white.opacity(0.32) : .white)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Button("Cancel", action: onClose)
                            .font(.system(size: 12, weight: .light))
                            .foregroundColor(.white.opacity(0.7))
                            .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 2)

                    ForEach(Array(rows.enumerated()), id: \.offset) { pair in
                        HStack(spacing: spacing) {
                            ForEach(Array(pair.element.enumerated()), id: \.offset) { character in
                                key(String(character.element), width: keyWidth, height: keyHeight)
                            }
                        }
                    }

                    HStack(spacing: spacing) {
                        action("space", width: keyWidth * 3 + spacing * 2, height: keyHeight) {
                            text += " "
                        }
                        action("⌫", width: keyWidth * 1.5, height: keyHeight) {
                            if !text.isEmpty { text.removeLast() }
                        }
                        action("Clear", width: keyWidth * 1.5, height: keyHeight) {
                            text = ""
                        }
                        action("Search", width: keyWidth * 2.9 + spacing * 2, height: keyHeight,
                               highlight: true) {
                            onSubmit()
                        }
                    }
                }
                .padding(.horizontal, horizontal)
                .padding(.top, 12)
                .padding(.bottom, layout.isLandscape ? 8 : 22)
                .background(.ultraThinMaterial)
                .transition(.move(edge: .bottom))
            }
        }
    }

    private func key(_ label: String, width: CGFloat, height: CGFloat) -> some View {
        Button {
            Sounds.shared.play(.tick)
            text += label
        } label: {
            Text(label)
                .font(.system(size: 15, weight: .light))
                .foregroundColor(.white.opacity(0.92))
                .frame(width: width, height: height)
                .background(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(.white.opacity(0.12), lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
    }

    private func action(_ label: String, width: CGFloat, height: CGFloat,
                        highlight: Bool = false,
                        perform: @escaping () -> Void) -> some View {
        Button {
            Sounds.shared.play(.confirm)
            perform()
        } label: {
            Text(label)
                .font(.system(size: 12, weight: .light))
                .foregroundColor(.white.opacity(0.92))
                .frame(width: width, height: height)
                .background(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(.white.opacity(highlight ? 0.16 : 0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(.white.opacity(highlight ? 0.3 : 0.12), lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
    }
}
