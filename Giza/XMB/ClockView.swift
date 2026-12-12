import Combine
import SwiftUI

struct ClockView: View {
    @State private var now = Date()
    private let ticker = Timer.publish(every: 15, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .trailing, spacing: 0) {
                Text(Self.time.string(from: now))
                    .font(.system(size: 15, weight: .light, design: .rounded))
                Text(Self.day.string(from: now))
                    .font(.system(size: 9, weight: .light))
                    .foregroundColor(Palette.dim)
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(.black.opacity(0.30))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 0.6)
        )
        .onReceive(ticker) { now = $0 }
    }

    private static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE d MMMM"
        return formatter
    }()
}
