import SwiftUI

struct CrossMediaBar: View {
    enum Route: Equatable {
        case songs
        case nowPlaying(XMBItem)
        case placeholder(String)
    }

    @State private var column = 0
    @State private var row = 0
    @State private var listOpen = true
    @State private var routes: [Route] = []
    @State private var optionItem: XMBItem?

    private var columns: [XMBColumn] { Demo.columns }
    private var current: XMBColumn { columns[min(column, columns.count - 1)] }

    var body: some View {
        ZStack {
            WaveView(paused: !routes.isEmpty)

            ClockView()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.top, 16)
                .padding(.trailing, 22)
                .allowsHitTesting(false)

            cross

            if let route = routes.last {
                page(for: route)
                    .zIndex(2)
                    .transition(.asymmetric(insertion: .move(edge: .trailing),
                                            removal: .move(edge: .trailing)))
                    .gesture(dismissGesture)
            }

            if let item = optionItem {
                OptionsPullout(item: item) { optionItem = nil }
                    .zIndex(3)
                    .transition(.opacity)
            }
        }
        .background(Palette.bgBottom)
        .animation(.easeOut(duration: 0.28), value: routes)
        .animation(.easeOut(duration: 0.18), value: optionItem)
    }

    private var cross: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let iconY = height * Metrics.iconRowY
            let visibleRows = min(current.items.count, Metrics.maxVisibleRows)
            let listHeight = CGFloat(visibleRows) * Metrics.rowHeight
            let listTop = iconY + 42

            ZStack {
                IconRow(columns: columns, selected: column, hue: Palette.accentHue) { index in
                    select(column: index)
                }
                .position(x: width / 2, y: iconY)

                if listOpen {
                    ColumnList(
                        items: current.items,
                        selected: row,
                        accentHue: Palette.accentHue,
                        onSelect: { index in open(index: index) },
                        onLongPress: { index in showOptions(index: index) }
                    )
                    .frame(width: width - 2 * Metrics.margin, height: listHeight, alignment: .top)
                    .position(x: width / 2, y: listTop + listHeight / 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Text("swipe to move · hold for options")
                    .font(.system(size: 9, weight: .light))
                    .foregroundColor(.white.opacity(0.28))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 22)
                    .padding(.bottom, height * 0.04)
                    .allowsHitTesting(false)
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
            .gesture(navigationGesture)
        }
        .animation(.easeOut(duration: 0.2), value: listOpen)
        .animation(.easeOut(duration: 0.2), value: column)
    }

    private var navigationGesture: some Gesture {
        DragGesture(minimumDistance: 18)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dx) > abs(dy) {
                    guard abs(dx) > 40 else { return }
                    move(column: dx < 0 ? 1 : -1)
                } else {
                    guard abs(dy) > 30 else { return }
                    move(row: dy < 0 ? 1 : -1)
                }
            }
    }

    private var dismissGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                if value.translation.width > 70 || value.translation.height > 120 {
                    pop()
                }
            }
    }

    @ViewBuilder
    private func page(for route: Route) -> some View {
        switch route {
        case .songs:
            PageShell(title: "Songs", message: nil, items: Demo.songs, hue: 0.60, onBack: pop) { item in
                Sounds.shared.play(.confirm)
                routes.append(.nowPlaying(item))
            }
        case .nowPlaying(let track):
            NowPlayingPage(track: track, onBack: pop)
        case .placeholder(let title):
            PageShell(title: title,
                      message: "This screen arrives in a later milestone.",
                      items: [],
                      hue: 0.60,
                      onBack: pop) { _ in }
        }
    }

    private func select(column index: Int) {
        guard index != column else {
            listOpen = true
            Sounds.shared.play(.tick)
            return
        }
        column = index
        row = 0
        listOpen = true
        Sounds.shared.play(.tick)
    }

    private func move(column delta: Int) {
        let count = columns.count
        guard count > 0 else { return }
        column = (column + delta + count) % count
        row = 0
        Sounds.shared.play(.tick)
    }

    private func move(row delta: Int) {
        guard !current.items.isEmpty else { return }
        if !listOpen {
            listOpen = true
            row = 0
        } else if delta > 0 {
            if row < current.items.count - 1 {
                row += 1
            } else {
                listOpen = false
            }
        } else {
            if row > 0 {
                row -= 1
            } else {
                listOpen = false
            }
        }
        Sounds.shared.play(.tick)
    }

    private func open(index: Int) {
        let item = current.items[index]
        row = index
        Sounds.shared.play(.confirm)

        if item.kind == .song {
            routes.append(.nowPlaying(item))
        } else if item.destination == .songs {
            routes.append(.songs)
        } else {
            routes.append(.placeholder(item.title))
        }
    }

    private func showOptions(index: Int) {
        row = index
        optionItem = current.items[index]
        Sounds.shared.play(.tick)
    }

    private func pop() {
        guard !routes.isEmpty else { return }
        Sounds.shared.play(.back)
        routes.removeLast()
    }
}
