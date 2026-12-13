import SwiftUI
import UniformTypeIdentifiers

struct LocalFilesPage: View {
    let layout: XMBLayout
    let onBack: () -> Void
    let onPlay: (Track, [Track]) -> Void

    @ObservedObject private var local = LocalLibrary.shared
    @State private var importing = false

    var body: some View {
        ZStack {
            WaveView(tint: 0.60)

            VStack(alignment: .leading, spacing: 14) {
                BackButton(action: onBack)

                HStack {
                    Text("Local files")
                        .ps3Ink(26)
                    Spacer()
                    Button {
                        importing = true
                        Sounds.shared.play(.confirm)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Import")
                                .font(.system(size: 12, weight: .light))
                        }
                        .foregroundColor(.white.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }

                if local.tracks.isEmpty {
                    Text("Import audio from Files. Copies live in the app's Documents folder.")
                        .font(.system(size: 12))
                        .foregroundColor(Palette.dim)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(local.tracks.enumerated()), id: \.element.id) { pair in
                                TrackRow(track: pair.element, rowHeight: layout.rowHeight)
                                    .onTapGesture { onPlay(pair.element, local.tracks) }
                                    .onLongPressGesture(minimumDuration: 0.5) {
                                        LocalLibrary.shared.remove(pair.element)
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
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.audio],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                local.importFiles(urls)
            }
        }
    }
}
