import Foundation

/// Free-catalog access. Default catalog is Audius (free, no key needed).
/// Jamendo is optional and only used when the user pastes their own
/// client_id in Settings — no key is ever hardcoded in this app.
enum MusicAPI {
    private static let appName = "MyMusicPersonal"

    enum APIError: LocalizedError {
        case badURL
        case badResponse(Int)

        var errorDescription: String? {
            switch self {
            case .badURL:
                return "Could not build the request."
            case .badResponse(let code):
                return "The music service replied with an error (\(code)). Check your connection and try again."
            }
        }
    }

    // MARK: - Public API

    /// Search the catalog(s). Audius always; Jamendo too when a client_id
    /// is provided. A Jamendo failure never hides Audius results.
    static func search(query: String, jamendoClientID: String?, limit: Int = 30) async throws -> [Track] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        var results = try await audiusSearch(query: trimmed, limit: limit)

        if let clientID = jamendoClientID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !clientID.isEmpty {
            if let jamendoTracks = try? await jamendoSearch(query: trimmed, clientID: clientID, limit: limit) {
                results.append(contentsOf: jamendoTracks)
            }
        }

        return deduplicated(results)
    }

    /// Audius trending tracks (used for the English / Trending rail).
    static func trending(limit: Int = 30) async throws -> [Track] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.audius.co"
        components.path = "/v1/tracks/trending"
        components.queryItems = [
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "app_name", value: appName)
        ]
        guard let url = components.url else { throw APIError.badURL }
        let response: AudiusResponse = try await fetch(url)
        return deduplicated(response.data.compactMap { $0.asTrack })
    }

    // MARK: - Audius

    private static func audiusSearch(query: String, limit: Int) async throws -> [Track] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.audius.co"
        components.path = "/v1/tracks/search"
        components.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "app_name", value: appName)
        ]
        guard let url = components.url else { throw APIError.badURL }
        let response: AudiusResponse = try await fetch(url)
        return response.data.compactMap { $0.asTrack }
    }

    private struct AudiusResponse: Decodable {
        let data: [AudiusTrack]
    }

    private struct AudiusTrack: Decodable {
        let id: String
        let title: String
        let duration: Double?
        let genre: String?
        let license: String?
        let isStreamable: Bool?
        let artwork: Artwork?
        let user: User?
        let permalink: String?
        let stream: Stream?

        enum CodingKeys: String, CodingKey {
            case id, title, duration, genre, license, artwork, user, permalink, stream
            case isStreamable = "is_streamable"
        }

        struct Artwork: Decodable {
            let small: String?
            let medium: String?
            let large: String?

            enum CodingKeys: String, CodingKey {
                case small = "150x150"
                case medium = "480x480"
                case large = "1000x1000"
            }
        }

        struct User: Decodable {
            let name: String?
            let handle: String?
        }

        struct Stream: Decodable {
            let url: String?
        }

        var asTrack: Track? {
            guard isStreamable == true else { return nil }
            let streamURL: URL
            if let raw = stream?.url, let url = URL(string: raw) {
                streamURL = url
            } else if let fallback = URL(string: "https://api.audius.co/v1/tracks/\(id)/stream?app_name=\(MusicAPI.appName)") {
                streamURL = fallback
            } else {
                return nil
            }
            let artworkRaw = artwork?.medium ?? artwork?.large ?? artwork?.small
            let pageURL = permalink.flatMap { URL(string: "https://audius.co\($0)") }
            return Track(
                id: "audius-\(id)",
                title: title,
                artist: user?.name ?? user?.handle ?? "Unknown artist",
                album: genre,
                artworkURL: artworkRaw.flatMap { URL(string: $0) },
                streamURL: streamURL,
                duration: duration ?? 0,
                source: .audius,
                license: license,
                pageURL: pageURL
            )
        }
    }

    // MARK: - Jamendo (optional, user's own client_id)

    private static func jamendoSearch(query: String, clientID: String, limit: Int) async throws -> [Track] {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.jamendo.com"
        components.path = "/v3.0/tracks/"
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "format", value: "json"),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "search", value: query),
            URLQueryItem(name: "audioformat", value: "mp32")
        ]
        guard let url = components.url else { throw APIError.badURL }
        let response: JamendoResponse = try await fetch(url)
        return response.results.compactMap { $0.asTrack }
    }

    private struct JamendoResponse: Decodable {
        let results: [JamendoTrack]
    }

    private struct JamendoTrack: Decodable {
        let id: FlexibleString
        let name: String
        let artistName: String?
        let albumName: String?
        let image: String?
        let audio: String?
        let duration: Double?
        let licenseCCURL: String?
        let shareURL: String?

        enum CodingKeys: String, CodingKey {
            case id, name, image, audio, duration
            case artistName = "artist_name"
            case albumName = "album_name"
            case licenseCCURL = "license_ccurl"
            case shareURL = "shareurl"
        }

        var asTrack: Track? {
            guard let audio, let streamURL = URL(string: audio) else { return nil }
            return Track(
                id: "jamendo-\(id.value)",
                title: name,
                artist: artistName ?? "Unknown artist",
                album: albumName,
                artworkURL: image.flatMap { URL(string: $0) },
                streamURL: streamURL,
                duration: duration ?? 0,
                source: .jamendo,
                license: licenseCCURL,
                pageURL: shareURL.flatMap { URL(string: $0) }
            )
        }
    }

    /// Jamendo sometimes returns ids as numbers, sometimes as strings.
    private struct FlexibleString: Decodable {
        let value: String

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let string = try? container.decode(String.self) {
                value = string
            } else if let int = try? container.decode(Int.self) {
                value = String(int)
            } else {
                value = ""
            }
        }
    }

    // MARK: - Helpers

    private static func fetch<T: Decodable>(_ url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw APIError.badResponse(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func deduplicated(_ tracks: [Track]) -> [Track] {
        var seen = Set<String>()
        return tracks.filter { track in
            guard track.duration > 0 else { return false }
            return seen.insert(track.id).inserted
        }
    }
}
