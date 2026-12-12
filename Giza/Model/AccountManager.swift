import Combine
import CryptoKit
import Foundation
import WebKit

/// Google sign-in captured from the WKWebView cookie jar.
///
/// shortcut: cookies live in UserDefaults rather than the Keychain; move them
/// there if this app ever leaves one device.
final class AccountManager: ObservableObject {
    static let shared = AccountManager()

    @Published private(set) var signedIn = false
    @Published private(set) var visitorData: String?

    private(set) var cookies: String?
    private(set) var sapisid: String?

    private let defaults = UserDefaults.standard
    private enum Key {
        static let cookies = "giza.cookies"
        static let sapisid = "giza.sapisid"
        static let visitor = "giza.visitor"
    }

    private init() {
        cookies = defaults.string(forKey: Key.cookies)
        sapisid = defaults.string(forKey: Key.sapisid)
        visitorData = defaults.string(forKey: Key.visitor)
        signedIn = cookies != nil && sapisid != nil
    }

    var authHeaders: [String: String]? {
        guard let cookies, let sapisid else { return nil }
        return [
            "Cookie": cookies,
            "Authorization": authorization(sapisid: sapisid),
            "X-Origin": "https://music.youtube.com",
            "X-Goog-AuthUser": "0",
        ]
    }

    func accept(cookies newCookies: [HTTPCookie]) {
        let relevant = newCookies.filter {
            $0.domain.hasSuffix("google.com") || $0.domain.hasSuffix("youtube.com")
        }
        guard !relevant.isEmpty else { return }

        let sapisidValue = relevant.first { $0.name == "SAPISID" }?.value
            ?? relevant.first { $0.name == "__Secure-3PAPISID" }?.value
            ?? relevant.first { $0.name == "__Secure-1PAPISID" }?.value
        guard let sapisidValue else { return }

        let header = relevant.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
        cookies = header
        sapisid = sapisidValue
        signedIn = true
        defaults.set(header, forKey: Key.cookies)
        defaults.set(sapisidValue, forKey: Key.sapisid)
    }

    func recordVisitor(_ value: String) {
        guard visitorData != value else { return }
        visitorData = value
        defaults.set(value, forKey: Key.visitor)
    }

    func signOut() {
        cookies = nil
        sapisid = nil
        signedIn = false
        defaults.removeObject(forKey: Key.cookies)
        defaults.removeObject(forKey: Key.sapisid)
        let store = WKWebsiteDataStoreStorage.shared
        store.clear()
    }

    private func authorization(sapisid: String) -> String {
        let timestamp = Int(Date().timeIntervalSince1970)
        let origin = "https://music.youtube.com"
        let input = "\(timestamp) \(sapisid) \(origin)"
        let digest = Insecure.SHA1.hash(data: Data(input.utf8))
        let hex = digest.map { String(format: "%02x", $0) }.joined()
        return "SAPISIDHASH \(timestamp)_\(hex)"
    }
}

/// Small wrapper so AccountManager can clear the shared web data store.
final class WKWebsiteDataStoreStorage {
    static let shared = WKWebsiteDataStoreStorage()

    func clear() {
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast) {}
    }
}
