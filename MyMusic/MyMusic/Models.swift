import Foundation

enum MusicSource: String, Codable, CaseIterable, Hashable {
    case audius
    case jamendo

    var displayName: String {
        switch self {
        case .audius: return "Audius"
        case .jamendo: return "Jamendo"
        }
    }
}

/// One playable track, unified across catalogs.
/// Only metadata is ever stored (favorites / recents) — never audio.
struct Track: Identifiable, Codable, Hashable {
    /// Source-prefixed so ids from different catalogs never collide,
    /// e.g. "audius-YmJWK" or "jamendo-123456".
    let id: String
    let title: String
    let artist: String
    let album: String?
    let artworkURL: URL?
    let streamURL: URL
    /// Seconds, as reported by the catalog.
    let duration: Double
    let source: MusicSource
    /// License name or license URL, when the catalog provides one.
    let license: String?
    /// The track's page on the source service, for credit / attribution.
    let pageURL: URL?
}

extension Double {
    /// "3:45" style duration text.
    var formattedDuration: String {
        guard isFinite, self >= 0 else { return "0:00" }
        let total = Int(self.rounded())
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
