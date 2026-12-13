import SwiftUI

struct ScrobblingPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @State private var token = Scrobbler.shared.token
    @State private var status: String?
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 16) {
                BackButton(action: onBack)
                Text("Scrobbling")
                    .ps3Ink(26)
                Text("ListenBrainz")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)

                TextField("Paste your user token", text: $token)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .light))
                    .foregroundColor(.white)
                    .accentColor(.white)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($focused)
                    .padding(.horizontal, 10)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(.white.opacity(0.07))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .stroke(.white.opacity(0.12), lineWidth: 0.6)
                    )

                HStack(spacing: 10) {
                    Button {
                        Scrobbler.shared.token = token
                        status = "Checking…"
                        Scrobbler.shared.validate { valid in
                            status = valid ? "Connected" : "Token rejected"
                        }
                        Sounds.shared.play(.confirm)
                    } label: {
                        chipLabel("Connect", highlighted: true)
                    }
                    .buttonStyle(.plain)

                    Button {
                        token = ""
                        Scrobbler.shared.token = ""
                        status = "Disconnected"
                        Sounds.shared.play(.tick)
                    } label: {
                        chipLabel("Disconnect", highlighted: false)
                    }
                    .buttonStyle(.plain)
                }

                if let status {
                    Text(status)
                        .font(.system(size: 11))
                        .foregroundColor(Palette.dim)
                }

                Text("Get the token from listenbrainz.org/settings. Plays are submitted at the halfway point, like Last.fm's rule.")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.4))
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
    }

    private func chipLabel(_ title: String, highlighted: Bool) -> some View {
        Text(title)
            .font(.system(size: 12, weight: highlighted ? .regular : .light))
            .foregroundColor(.white.opacity(highlighted ? 1 : 0.7))
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(.white.opacity(highlighted ? 0.16 : 0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .stroke(.white.opacity(highlighted ? 0.4 : 0.12), lineWidth: 0.6)
            )
    }
}
