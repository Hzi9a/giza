import Combine
import Foundation

final class SearchModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var filter: SearchFilter = .songs
    @Published private(set) var results: [Track] = []
    @Published private(set) var entries: [HomeTile] = []
    @Published private(set) var loading = false
    @Published private(set) var error: String?
    @Published private(set) var recent: [String] = []

    private var task: Task<Void, Never>?
    private let recentKey = "giza.recentSearches"

    init() {
        recent = UserDefaults.standard.stringArray(forKey: recentKey) ?? []
    }

    func use(_ text: String) {
        query = text
        submit()
    }

    private func record(_ text: String) {
        var updated = recent.filter { $0.caseInsensitiveCompare(text) != .orderedSame }
        updated.insert(text, at: 0)
        recent = Array(updated.prefix(8))
        UserDefaults.standard.set(recent, forKey: recentKey)
    }

    func setFilter(_ newFilter: SearchFilter) {
        guard newFilter != filter else { return }
        filter = newFilter
        results = []
        entries = []
        submit()
    }

    /// Preview-as-you-type, debounced.
    func schedule() {
        task?.cancel()
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else {
            results = []
            entries = []
            loading = false
            error = nil
            return
        }
        task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard let self, !Task.isCancelled else { return }
            await self.run(text)
        }
    }

    func submit() {
        task?.cancel()
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.count >= 2 else { return }
        task = Task { [weak self] in
            await self?.run(text)
        }
    }

    private func run(_ text: String) async {
        DispatchQueue.main.async {
            self.loading = true
            self.error = nil
        }

        let activeFilter = filter
        do {
            let found = try await InnerTube.shared.search(text, filter: activeFilter)
            DispatchQueue.main.async {
                guard self.filter == activeFilter else { return }
                self.results = found.tracks
                self.entries = found.entries
                self.loading = false
                if !found.tracks.isEmpty || !found.entries.isEmpty {
                    self.record(text)
                }
            }
        } catch {
            DispatchQueue.main.async {
                self.loading = false
                self.error = "Search failed"
            }
        }
    }
}
