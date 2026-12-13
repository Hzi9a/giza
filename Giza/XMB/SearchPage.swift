import SwiftUI

struct SearchPage: View {
    @ObservedObject var search: SearchModel
    let layout: XMBLayout
    let onBack: () -> Void
    let onOpen: (Track) -> Void

    @State private var showKeyboard = false

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)

                Button {
                    showKeyboard = true
                    Sounds.shared.play(.confirm)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.45))

                        Text(search.query.isEmpty ? "Search YouTube Music" : search.query)
                            .font(.system(size: 15, weight: .light))
                            .foregroundColor(search.query.isEmpty ? .white.opacity(0.35) : .white)
                            .lineLimit(1)

                        Spacer(minLength: 8)

                        if !search.query.isEmpty {
                            Button {
                                search.query = ""
                                search.schedule()
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundColor(.white.opacity(0.35))
                            }
                            .buttonStyle(.plain)
                        }
                    }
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
                }
                .buttonStyle(.plain)

                results

                Spacer(minLength: 0)
            }
            .padding(layout.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            if showKeyboard {
                XMBKeyboard(text: $search.query,
                            layout: layout,
                            onSubmit: {
                                showKeyboard = false
                                search.submit()
                            },
                            onClose: { showKeyboard = false })
                    .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onChange(of: search.query) { _ in search.schedule() }
        .animation(.easeOut(duration: 0.18), value: showKeyboard)
    }

    @ViewBuilder
    private var results: some View {
        if let error = search.error {
            Text(error)
                .font(.system(size: 12))
                .foregroundColor(Palette.dim)
        } else if search.loading && search.results.isEmpty {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .padding(.top, 10)
        } else if search.results.isEmpty {
            Text(search.query.count < 2
                 ? "Search YouTube Music. Results preview as you type."
                 : "No results.")
                .font(.system(size: 12))
                .foregroundColor(Palette.dim)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(search.results.enumerated()), id: \.element.id) { pair in
                        TrackRow(track: pair.element, rowHeight: layout.rowHeight)
                            .onTapGesture { onOpen(pair.element) }
                    }
                }
            }
        }
    }
}
