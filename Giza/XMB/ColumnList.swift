import Foundation
import SwiftUI

struct ColumnList: View {
    let items: [XMBItem]
    let selected: Int
    let accentHue: Double
    let onSelect: (Int) -> Void
    let onLongPress: (Int) -> Void

    @State private var suppressTap = false

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                row(item: pair.element, index: pair.offset, isSelected: pair.offset == selected)
            }
        }
        .animation(.easeOut(duration: 0.14), value: selected)
    }

    private func row(item: XMBItem, index: Int, isSelected: Bool) -> some View {
        HStack(spacing: 12) {
            if let symbol = item.symbol {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .light))
                    .frame(width: 20)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.system(size: 15, weight: .regular))
                    .lineLimit(1)
                if let subtitle = item.subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Palette.dim)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let duration = item.duration {
                Text(duration)
                    .font(.system(size: 12))
                    .foregroundColor(Palette.dim)
            }
        }
        .foregroundColor(.white.opacity(isSelected ? 1 : 0.72))
        .padding(.horizontal, 10)
        .frame(height: Metrics.rowHeight)
        .background(
            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [.white.opacity(isSelected ? 0.15 : 0), .white.opacity(isSelected ? 0.03 : 0)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                Rectangle()
                    .fill(Color(hue: accentHue, saturation: 0.5, brightness: 1))
                    .frame(width: 2)
                    .opacity(isSelected ? 0.9 : 0)
            }
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if suppressTap {
                suppressTap = false
            } else {
                onSelect(index)
            }
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            suppressTap = true
            onLongPress(index)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                suppressTap = false
            }
        }
    }
}
