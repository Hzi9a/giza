import SwiftUI

struct PlaceholderPage: View {
    let title: String
    let message: String?
    let layout: XMBLayout
    let onBack: () -> Void

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text(title)
                    .font(.system(size: 26, weight: .ultraLight))
                Text(message ?? "This screen arrives in a later milestone.")
                    .font(.system(size: 12))
                    .foregroundColor(Palette.dim)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }
}
