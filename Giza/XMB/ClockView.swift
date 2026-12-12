import Combine
import SwiftUI

struct ClockView: View {
    @State private var now = Date()
    private let ticker = Timer.publish(every: 15, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(Self.time.string(from: now))
                .font(.system(size: 17, weight: .light, design: .rounded))
            Text(Self.day.string(from: now))
                .font(.system(size: 10, weight: .light))
                .foregroundColor(Palette.dim)
        }
        .foregroundColor(Palette.ink)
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
