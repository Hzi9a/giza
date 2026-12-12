import SwiftUI

struct PageShell: View {
    let title: String
    let message: String?
    let items: [XMBItem]
    let hue: Double
    let onBack: () -> Void
    let onOpen: (XMBItem) -> Void

    @State private var selection = 0

    var body: some View {
        ZStack {
            WaveView(tint: hue)

            VStack(alignment: .leading, spacing: 20) {
                Button(action: onBack) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .font(.system(size: 13, weight: .light))
                    .foregroundColor(.white.opacity(0.7))
                }
                .buttonStyle(.plain)

                Text(title)
                    .font(.system(size: 30, weight: .ultraLight))

                if let message = message {
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundColor(Palette.dim)
                }

                if !items.isEmpty {
                    ColumnList(
                        items: items,
                        selected: selection,
                        accentHue: hue,
                        onSelect: { index in
                            selection = index
                            onOpen(items[index])
                        },
                        onLongPress: { _ in }
                    )
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(24)
        }
        .contentShape(Rectangle())
    }
}
