import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        NavigationStack {
            Group {
                if library.favorites.isEmpty, library.recents.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing here yet", systemImage: "music.note.list")
                    } description: {
                        Text("Songs you play and favorite will show up here. Only song names are saved on this phone — never the audio.")
                    }
                } else {
                    List {
                        if !library.favorites.isEmpty {
                            Section("Favorites") {
                                ForEach(library.favorites) { track in
                                    row(track: track, queue: library.favorites)
                                }
                            }
                        }

                        if !library.recents.isEmpty {
                            Section {
                                ForEach(library.recents) { track in
                                    row(track: track, queue: library.recents)
                                }
                            } header: {
                                HStack {
                                    Text("Recently Played")
                                    Spacer()
                                    Button("Clear") {
                                        library.clearRecents()
                                    }
                                    .font(.caption.weight(.semibold))
                                    .textCase(nil)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Library")
        }
    }

    private func row(track: Track, queue: [Track]) -> some View {
        Button {
            player.play(track: track, in: queue)
        } label: {
            TrackRow(
                track: track,
                isCurrent: player.currentTrack?.id == track.id,
                isPlaying: player.isPlaying
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Play \(track.title) by \(track.artist)")
        .swipeActions(edge: .trailing) {
            Button {
                library.toggleFavorite(track)
            } label: {
                Label(
                    library.isFavorite(track) ? "Unfavorite" : "Favorite",
                    systemImage: library.isFavorite(track) ? "heart.slash" : "heart"
                )
            }
            .tint(.pink)
        }
    }
}
