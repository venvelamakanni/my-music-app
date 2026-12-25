import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var player: PlayerManager
    @AppStorage("jamendoClientID") private var jamendoClientID = ""

    @State private var query = ""
    @State private var results: [Track] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var hasSearched = false

    var body: some View {
        NavigationStack {
            Group {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    suggestions
                } else if isSearching, results.isEmpty {
                    ProgressView("Searching…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage, results.isEmpty {
                    ContentUnavailableView {
                        Label("Search failed", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(errorMessage)
                    }
                } else if hasSearched, results.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    resultsList
                }
            }
            .navigationTitle("Search")
            .searchable(text: $query, prompt: "Song, artist, Telugu, Hindi…")
            .task(id: query) {
                await searchDebounced()
            }
        }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Try searching")
                .font(.headline)
            FlowChips(items: ["Telugu melody", "Hindi romantic", "Bollywood", "Tollywood", "English pop", "Lofi"]) { item in
                query = item
            }
            Text("Search looks through the free catalog by song title and artist. Exact commercial film songs may not be available — results always show the real title and artist, including remixes and covers.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var resultsList: some View {
        List(results) { track in
            Button {
                player.play(track: track, in: results)
            } label: {
                TrackRow(
                    track: track,
                    isCurrent: player.currentTrack?.id == track.id,
                    isPlaying: player.isPlaying
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Play \(track.title) by \(track.artist)")
        }
        .listStyle(.plain)
    }

    private func searchDebounced() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            results = []
            hasSearched = false
            errorMessage = nil
            isSearching = false
            return
        }

        // Debounce: wait briefly; a newer keystroke cancels this task.
        do {
            try await Task.sleep(nanoseconds: 400_000_000)
        } catch {
            return
        }
        guard !Task.isCancelled else { return }

        isSearching = true
        errorMessage = nil
        do {
            let clientID = jamendoClientID.isEmpty ? nil : jamendoClientID
            let found = try await MusicAPI.search(query: trimmed, jamendoClientID: clientID, limit: 30)
            guard !Task.isCancelled else { return }
            results = found
            hasSearched = true
        } catch {
            guard !Task.isCancelled else { return }
            results = []
            hasSearched = true
            errorMessage = (error as? LocalizedError)?.errorDescription
                ?? "Check your internet connection and try again."
        }
        isSearching = false
    }
}

/// Simple wrapping chip row (avoids a custom Layout for compatibility).
private struct FlowChips: View {
    let items: [String]
    let onTap: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ForEach(Array(items.prefix(3)), id: \.self) { item in
                    chip(item)
                }
            }
            HStack(spacing: 10) {
                ForEach(Array(items.dropFirst(3)), id: \.self) { item in
                    chip(item)
                }
            }
        }
    }

    private func chip(_ item: String) -> some View {
        Button {
            onTap(item)
        } label: {
            Text(item)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.12), in: Capsule())
                .foregroundStyle(.primary)
        }
        .accessibilityLabel("Search \(item)")
    }
}
