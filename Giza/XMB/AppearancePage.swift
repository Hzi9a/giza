import SwiftUI

struct AppearancePage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var theme = ThemeStore.shared

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: 12)]

    var body: some View {
        ZStack {
            WaveView(tint: theme.hue)

            VStack(alignment: .leading, spacing: 16) {
                BackButton(action: onBack)
                Text("Appearance")
                    .ps3Ink(26)
                Text("Wave colour")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(ThemeStore.presets.enumerated()), id: \.offset) { pair in
                        swatch(name: pair.element.0, hue: pair.element.1)
                    }
                }

                HStack {
                    Text("Wave animation")
                        .font(.system(size: 13, weight: .light))
                        .foregroundColor(.white.opacity(0.8))
                    Spacer()
                    Button {
                        theme.waveEnabled.toggle()
                        Sounds.shared.play(.tick)
                    } label: {
                        Text(theme.waveEnabled ? "On" : "Off")
                            .font(.system(size: 12, weight: .light))
                            .foregroundColor(.white.opacity(0.9))
                            .padding(.horizontal, 14)
                            .frame(height: 30)
                            .background(
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(.white.opacity(0.10))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .stroke(.white.opacity(0.2), lineWidth: 0.6)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func swatch(name: String, hue: Double) -> some View {
        let selected = abs(theme.hue - hue) < 0.001

        return Button {
            theme.hue = hue
            Sounds.shared.play(.confirm)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hue: hue, saturation: 0.55, brightness: 0.75),
                                Color(hue: hue, saturation: 0.7, brightness: 0.25),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: 52)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(.white.opacity(selected ? 0.8 : 0.14), lineWidth: selected ? 1.4 : 0.6)
                    )

                Text(name)
                    .font(.system(size: 11, weight: selected ? .regular : .light))
                    .foregroundColor(.white.opacity(selected ? 1 : 0.6))
            }
        }
        .buttonStyle(.plain)
    }
}
