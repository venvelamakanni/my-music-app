import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var player: PlayerManager
    @AppStorage("jamendoClientID") private var jamendoClientID = ""

    @State private var telugu: [Track] = []
    @State private var hindi: [Track] = []
    @State private var englishTrending: [Track] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedLanguage = "Telugu"

    private let languages = ["Telugu", "Hindi", "English"]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        languageChips(proxy: proxy)

                        if isLoading, telugu.isEmpty, hindi.isEmpty, englishTrending.isEmpty {
                            HStack {
                                Spacer()
                                ProgressView("Loading songs…")
                                Spacer()
                            }
                            .padding(.vertical, 40)
                        } else if let errorMessage,
                                  telugu.isEmpty, hindi.isEmpty, englishTrending.isEmpty {
                            ContentUnavailableView {
                                Label("Couldn't load songs", systemImage: "wifi.exclamationmark")
                            } description: {
                                Text(errorMessage)
                            } actions: {
                                Button("Try again") {
                                    Task { await load() }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        } else {
                            rail(title: "Telugu", subtitle: "Telugu songs from the free catalog", tracks: telugu)
                                .id("Telugu")
                            rail(title: "Hindi", subtitle: "Hindi & Bollywood-style picks", tracks: hindi)
                                .id("Hindi")
                            rail(title: "English & Trending", subtitle: "What's trending right now", tracks: englishTrending)
                                .id("English")
                        }

                        catalogNote
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("My Music")
            .refreshable { await load() }
            .task { await load() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greeting)
                .font(.title2.weight(.bold))
            Text("Telugu, Hindi and English — streamed free, nothing stored on your phone.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 4)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Good night"
        }
    }

    private func languageChips(proxy: ScrollViewProxy) -> some View {
        HStack(spacing: 10) {
            ForEach(languages, id: \.self) { language in
                Button {
                    selectedLanguage = language
                    withAnimation {
                        proxy.scrollTo(language, anchor: .top)
                    }
                } label: {
                    Text(language)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(
                            selectedLanguage == language ? Color.accentColor : Color.white.opacity(0.12),
                            in: Capsule()
                        )
                        .foregroundStyle(selectedLanguage == language ? Color.white : Color.primary)
                }
                .accessibilityLabel("Show \(language) songs")
            }
            Spacer()
        }
    }

    private func rail(title: String, subtitle: String, tracks: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.title3.weight(.bold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if tracks.isEmpty {
                Text("No songs found right now. Pull to refresh, or try Search.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 14) {
                        ForEach(tracks) { track in
                            Button {
                                player.play(track: track, in: tracks)
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    ArtworkView(url: track.artworkURL, size: 150, cornerRadius: 12)
                                    Text(track.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                    Text(track.artist)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                .frame(width: 150, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Play \(track.title) by \(track.artist)")
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private var catalogNote: some View {
        Text("Free independent catalog (Audius, plus Jamendo if you add your client ID in Settings). Telugu and Hindi songs are included, but exact Tollywood / Bollywood film hits aren't guaranteed — some results are remixes, mashups or covers, shown with their real titles and artists.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(12)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        let clientID = jamendoClientID.isEmpty ? nil : jamendoClientID

        async let teluguTask = MusicAPI.search(query: "telugu", jamendoClientID: clientID, limit: 20)
        async let hindiTask = MusicAPI.search(query: "hindi bollywood", jamendoClientID: clientID, limit: 20)
        async let trendingTask = MusicAPI.trending(limit: 20)

        let teluguResult = try? await teluguTask
        let hindiResult = try? await hindiTask
        let trendingResult = try? await trendingTask

        if let teluguResult { telugu = teluguResult }
        if let hindiResult { hindi = hindiResult }
        if let trendingResult { englishTrending = trendingResult }

        if teluguResult == nil, hindiResult == nil, trendingResult == nil {
            errorMessage = "Check your internet connection and try again."
        }
        isLoading = false
    }
}
