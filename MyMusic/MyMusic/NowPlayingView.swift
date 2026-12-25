import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var isScrubbing = false
    @State private var scrubValue: Double = 0

    var body: some View {
        NavigationStack {
            Group {
                if let track = player.currentTrack {
                    content(track: track)
                } else {
                    ContentUnavailableView {
                        Label("Nothing playing", systemImage: "music.note")
                    } description: {
                        Text("Pick a song from Home or Search.")
                    }
                }
            }
            .navigationTitle("Now Playing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private func content(track: Track) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                ArtworkView(url: track.artworkURL, size: 320, cornerRadius: 20)
                    .shadow(color: .black.opacity(0.45), radius: 24, y: 12)
                    .padding(.top, 8)

                VStack(spacing: 4) {
                    Text(track.title)
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                    Text(track.artist)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if let album = track.album, !album.isEmpty {
                        Text(album)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal)

                progress(track: track)
                controls(track: track)
                credit(track: track)

                if player.queue.count > 1 {
                    queueList
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
    }

    private func progress(track: Track) -> some View {
        let total = max(player.duration > 0 ? player.duration : track.duration, 1)
        let shownTime = isScrubbing ? scrubValue : player.currentTime

        return VStack(spacing: 4) {
            Slider(
                value: Binding(
                    get: { shownTime },
                    set: { scrubValue = $0 }
                ),
                in: 0...total
            ) { editing in
                if editing {
                    isScrubbing = true
                    scrubValue = player.currentTime
                } else {
                    isScrubbing = false
                    player.seek(to: scrubValue)
                }
            }
            .accessibilityLabel("Playback position")

            HStack {
                Text(shownTime.formattedDuration)
                Spacer()
                Text("-" + max(total - shownTime, 0).formattedDuration)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }

    private func controls(track: Track) -> some View {
        HStack(spacing: 8) {
            Button {
                player.shuffle.toggle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.title3)
                    .foregroundStyle(player.shuffle ? Color.accentColor : Color.secondary)
                    .frame(width: 48, height: 48)
            }
            .accessibilityLabel(player.shuffle ? "Shuffle on" : "Shuffle off")

            Button {
                player.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.largeTitle)
                    .frame(width: 56, height: 56)
            }
            .accessibilityLabel("Previous track")

            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 72))
                    .frame(width: 84, height: 84)
            }
            .accessibilityLabel(player.isPlaying ? "Pause" : "Play")

            Button {
                player.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.largeTitle)
                    .frame(width: 56, height: 56)
            }
            .accessibilityLabel("Next track")

            Button {
                player.cycleRepeatMode()
            } label: {
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.title3)
                    .foregroundStyle(player.repeatMode == .off ? Color.secondary : Color.accentColor)
                    .frame(width: 48, height: 48)
            }
            .accessibilityLabel(repeatAccessibilityLabel)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }

    private var repeatAccessibilityLabel: String {
        switch player.repeatMode {
        case .off: return "Repeat off"
        case .all: return "Repeat all"
        case .one: return "Repeat one"
        }
    }

    private func credit(track: Track) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    library.toggleFavorite(track)
                } label: {
                    Label(
                        library.isFavorite(track) ? "Favorited" : "Favorite",
                        systemImage: library.isFavorite(track) ? "heart.fill" : "heart"
                    )
                    .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(.pink)
                .accessibilityLabel(library.isFavorite(track) ? "Remove from favorites" : "Add to favorites")

                if let pageURL = track.pageURL {
                    Link(destination: pageURL) {
                        Label("Open on \(track.source.displayName)", systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                }
            }

            Text("Streamed from \(track.source.displayName) • \(track.artist)")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let license = track.license, !license.isEmpty {
                if let licenseURL = URL(string: license), license.hasPrefix("http") {
                    Link("License: Creative Commons", destination: licenseURL)
                        .font(.caption)
                } else {
                    Text("License: \(license)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private var queueList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Up Next")
                .font(.headline)

            ForEach(Array(player.queue.enumerated()), id: \.element.id) { _, queuedTrack in
                Button {
                    player.play(track: queuedTrack, in: player.queue)
                } label: {
                    TrackRow(
                        track: queuedTrack,
                        isCurrent: player.currentTrack?.id == queuedTrack.id,
                        isPlaying: player.isPlaying
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play \(queuedTrack.title) by \(queuedTrack.artist)")

                Divider()
            }
        }
        .padding(.top, 8)
    }
}
