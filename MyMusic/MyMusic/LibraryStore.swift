import Foundation
import Combine

/// Favorites + recently played. Stores track *metadata only* in
/// UserDefaults — never audio, never iCloud.
final class LibraryStore: ObservableObject {
    @Published private(set) var favorites: [Track] = []
    @Published private(set) var recents: [Track] = []

    private let favoritesKey = "library.favorites.v1"
    private let recentsKey = "library.recents.v1"
    private let recentsCap = 50

    init() {
        favorites = Self.load(key: favoritesKey)
        recents = Self.load(key: recentsKey)
    }

    func isFavorite(_ track: Track) -> Bool {
        favorites.contains { $0.id == track.id }
    }

    func toggleFavorite(_ track: Track) {
        if let index = favorites.firstIndex(where: { $0.id == track.id }) {
            favorites.remove(at: index)
        } else {
            favorites.insert(track, at: 0)
        }
        save(favorites, key: favoritesKey)
    }

    func recordPlayed(_ track: Track) {
        recents.removeAll { $0.id == track.id }
        recents.insert(track, at: 0)
        if recents.count > recentsCap {
            recents = Array(recents.prefix(recentsCap))
        }
        save(recents, key: recentsKey)
    }

    func clearRecents() {
        recents = []
        save(recents, key: recentsKey)
    }

    // MARK: - Persistence (metadata only)

    private static func load(key: String) -> [Track] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let tracks = try? JSONDecoder().decode([Track].self, from: data) else {
            return []
        }
        return tracks
    }

    private func save(_ tracks: [Track], key: String) {
        if let data = try? JSONEncoder().encode(tracks) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
