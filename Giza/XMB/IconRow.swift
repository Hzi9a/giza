import SwiftUI

/// The PS3 icon row: small line glyphs, the selected one bright with its label
/// underneath. No chips, no circles.
struct IconRow: View {
    let columns: [XMBColumn]
    let selected: Int
    let layout: XMBLayout
    let hue: Double
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: layout.iconSpacing) {
            ForEach(Array(columns.enumerated()), id: \.element.id) { pair in
                item(column: pair.element, index: pair.offset)
            }
        }
    }

    private func item(column: XMBColumn, index: Int) -> some View {
        let isSelected = index == selected
        return VStack(spacing: 4) {
            Image(systemName: column.id.symbol)
                .font(.system(size: layout.iconSize, weight: .regular))
                .foregroundColor(.white.opacity(isSelected ? 0.98 : 0.44))
                .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                .shadow(color: Color(hue: hue, saturation: 0.6, brightness: 1)
                            .opacity(isSelected ? 0.45 : 0),
                        radius: 12)
                .frame(width: layout.iconSize, height: layout.iconSize)

            Text(column.id.title)
                .font(.system(size: 9, weight: .medium))
                .tracking(0.8)
                .foregroundColor(.white.opacity(isSelected ? 0.85 : 0))
                .lineLimit(1)
                .fixedSize()
        }
        .frame(width: layout.iconSize + 8)
        .contentShape(Rectangle())
        .onTapGesture { onSelect(index) }
        .animation(.easeOut(duration: 0.18), value: selected)
    }
}
