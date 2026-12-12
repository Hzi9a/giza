import Foundation
import SwiftUI

/// The vertical arm of the cross. Rows are album tiles; the selected row grows
/// and shows its label to the right, the way XMB expands the highlighted item.
struct ColumnList: View {
    let items: [XMBItem]
    let selected: Int
    let layout: XMBLayout
    let onSelect: (Int) -> Void
    let onLongPress: (Int) -> Void

    @State private var suppressTap = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { pair in
                row(pair.element, index: pair.offset, isSelected: pair.offset == selected)
            }
        }
        .animation(.easeOut(duration: 0.16), value: selected)
    }

    private func row(_ item: XMBItem, index: Int, isSelected: Bool) -> some View {
        let showsLabel = isSelected || item.artwork == nil

        return HStack(spacing: 12) {
            tile(item, isSelected: isSelected)
            if showsLabel {
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title)
                        .font(.system(size: 15, weight: isSelected ? .regular : .light))
                        .lineLimit(1)
                    if let subtitle = item.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.system(size: 10))
                            .foregroundColor(Palette.dim)
                            .lineLimit(1)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundColor(.white.opacity(isSelected ? 1 : 0.62))
        .frame(height: layout.rowHeight)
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

    @ViewBuilder
    private func tile(_ item: XMBItem, isSelected: Bool) -> some View {
        let side = isSelected ? layout.tile + 4 : layout.tile

        if let artwork = item.artwork {
            AsyncImage(url: artwork) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Color.white.opacity(0.07)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .stroke(.white.opacity(isSelected ? 0.55 : 0.16), lineWidth: 0.6)
            )
            .shadow(color: .white.opacity(isSelected ? 0.25 : 0), radius: 8)
        } else if let symbol = item.symbol {
            Image(systemName: symbol)
                .font(.system(size: isSelected ? 21 : 15, weight: .regular))
                .foregroundColor(.white.opacity(isSelected ? 0.95 : 0.55))
                .frame(width: side, height: side)
        } else {
            EmptyView()
        }
    }
}
