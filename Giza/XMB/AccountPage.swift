import SwiftUI
import WebKit

struct AccountPage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onLiked: () -> Void

    @ObservedObject private var account = AccountManager.shared
    @State private var showLogin = false

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 16) {
                BackButton(action: onBack)
                Text("Account")
                    .font(.system(size: 26, weight: .ultraLight))

                if account.signedIn {
                    Text("Signed in to YouTube Music")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)

                    actionRow("Liked songs", "heart.fill", action: onLiked)

                    Button {
                        account.signOut()
                    } label: {
                        Text("Sign out")
                            .font(.system(size: 13, weight: .light))
                            .foregroundColor(.white.opacity(0.7))
                            .padding(.top, 6)
                    }
                    .buttonStyle(.plain)
                } else {
                    Text("Sign in to sync your likes and library. Search and radio already work without an account.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        showLogin = true
                    } label: {
                        Text("Sign in with Google")
                            .font(.system(size: 13, weight: .light))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(.white.opacity(0.10))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .stroke(.white.opacity(0.18), lineWidth: 0.6)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .sheet(isPresented: $showLogin) {
            LoginSheet { showLogin = false }
        }
    }

    private func actionRow(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .light))
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14, weight: .light))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11))
                    .foregroundColor(Palette.dim)
            }
            .foregroundColor(.white.opacity(0.85))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct AccountLikedPage: View {
    let layout: XMBLayout
    let onBack: () -> Void

    @ObservedObject private var player = PlayerEngine.shared
    @ObservedObject private var account = AccountManager.shared

    @State private var tracks: [Track] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)
                Text("Liked songs")
                    .font(.system(size: 26, weight: .ultraLight))

                if !account.signedIn {
                    Text("Sign in from Settings → Account.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else if loading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else if let error {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                        .fixedSize(horizontal: false, vertical: true)
                } else if tracks.isEmpty {
                    Text("No liked songs.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(tracks.enumerated()), id: \.element.id) { pair in
                                TrackRow(track: pair.element,
                                         rowHeight: layout.rowHeight,
                                         isCurrent: player.current?.id == pair.element.id)
                                    .onTapGesture {
                                        player.play(pair.element, queue: tracks)
                                        Sounds.shared.play(.confirm)
                                    }
                            }
                        }
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .contentShape(Rectangle())
        .task { await load() }
    }

    private func load() async {
        guard account.signedIn else {
            DispatchQueue.main.async { loading = false }
            return
        }
        do {
            let found = try await InnerTube.shared.likedMusic()
            DispatchQueue.main.async {
                tracks = found
                loading = false
            }
        } catch {
            DispatchQueue.main.async {
                self.error = "Could not load liked songs: \(error.localizedDescription)"
                loading = false
            }
        }
    }
}

struct LoginSheet: View {
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Sign in to YouTube")
                    .font(.system(size: 14, weight: .light))
                Spacer()
                Button("Close", action: onClose)
                    .font(.system(size: 13))
                    .buttonStyle(.plain)
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            LoginWebView { cookies in
                AccountManager.shared.accept(cookies: cookies)
                onClose()
            }
        }
        .background(Color.black)
    }
}

struct LoginWebView: UIViewRepresentable {
    let onSignedIn: ([HTTPCookie]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSignedIn: onSignedIn)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_7 like Mac OS X) "
            + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1"
        web.navigationDelegate = context.coordinator

        if let url = URL(string: "https://accounts.google.com/ServiceLogin?service=youtube&continue=https%3A%2F%2Fmusic.youtube.com%2F") {
            web.load(URLRequest(url: url))
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let onSignedIn: ([HTTPCookie]) -> Void

        init(onSignedIn: @escaping ([HTTPCookie]) -> Void) {
            self.onSignedIn = onSignedIn
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
                let hasSapisid = cookies.contains {
                    $0.name == "SAPISID" || $0.name == "__Secure-3PAPISID"
                }
                guard hasSapisid else { return }
                DispatchQueue.main.async {
                    self.onSignedIn(cookies)
                }
            }
        }
    }
}
