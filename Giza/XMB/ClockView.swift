import Combine
import SwiftUI

/// PS3 clock: date and time in a dark rounded tab at the top right.
struct ClockView: View {
    @State private var now = Date()
    private let ticker = Timer.publish(every: 15, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 7) {
            Text(Self.day.string(from: now))
                .font(.system(size: 10, weight: .light))
                .foregroundColor(.white.opacity(0.62))

            Text(Self.time.string(from: now))
                .ps3Ink(13, weight: .regular)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(.black.opacity(0.34))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .stroke(.white.opacity(0.22), lineWidth: 0.6)
        )
        .onReceive(ticker) { now = $0 }
    }

    private static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("jm")
        return formatter
    }()

    private static let day: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "d/M"
        return formatter
    }()
}
