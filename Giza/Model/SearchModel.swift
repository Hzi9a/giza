import Combine
import Foundation

final class SearchModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var filter: SearchFilter = .songs
    @Published private(set) var results: [Track] = []
    @Published private(set) var entries: [HomeTile] = []
    @Published private(set) var loading = false
    @Published private(set) var error: String?

    private var task: Task<Void, Never>?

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
            }
        } catch {
            DispatchQueue.main.async {
                self.loading = false
                self.error = "Search failed"
            }
        }
    }
}
