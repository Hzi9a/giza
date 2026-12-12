import SwiftUI

struct IconRow: View {
    let columns: [XMBColumn]
    let selected: Int
    let hue: Double
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: Metrics.iconRowSpacing) {
            ForEach(Array(columns.enumerated()), id: \.element.id) { pair in
                item(column: pair.element, index: pair.offset)
            }
        }
    }

    private func item(column: XMBColumn, index: Int) -> some View {
        let isSelected = index == selected
        return Button {
            onSelect(index)
        } label: {
            Image(systemName: column.id.symbol)
                .font(.system(size: isSelected ? 27 : 22, weight: .light))
                .foregroundColor(.white.opacity(isSelected ? 1 : 0.5))
                .frame(width: isSelected ? Metrics.iconSelected : Metrics.icon,
                       height: isSelected ? Metrics.iconSelected : Metrics.icon)
                .background(Circle().fill(Color.white.opacity(isSelected ? 0.10 : 0.04)))
                .overlay(Circle().strokeBorder(Color.white.opacity(isSelected ? 0.25 : 0.06), lineWidth: 1))
                .shadow(color: Color(hue: hue, saturation: 0.6, brightness: 1)
                            .opacity(isSelected ? 0.5 : 0),
                        radius: 20)
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.22), value: selected)
    }
}
