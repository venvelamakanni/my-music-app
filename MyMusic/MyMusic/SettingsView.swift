import SwiftUI

struct SettingsView: View {
    @AppStorage("jamendoClientID") private var jamendoClientID = ""
    @State private var draftClientID = ""
    @State private var savedMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Music streams free from Audius — no account or key needed. Telugu, Hindi and English songs are in the catalog, but it's an independent-music catalog: exact Tollywood / Bollywood film hits aren't guaranteed, and some results are remixes, mashups or covers, always shown with their real titles and artists.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Catalog")
                }

                Section {
                    TextField("Jamendo client ID (optional)", text: $draftClientID)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.body.monospaced())

                    Button("Save client ID") {
                        jamendoClientID = draftClientID.trimmingCharacters(in: .whitespacesAndNewlines)
                        savedMessage = jamendoClientID.isEmpty
                            ? "Jamendo turned off. Audius only."
                            : "Saved. Jamendo results will now appear in Search and Home."
                    }

                    if !jamendoClientID.isEmpty {
                        Button("Remove client ID", role: .destructive) {
                            jamendoClientID = ""
                            draftClientID = ""
                            savedMessage = "Removed. Audius only."
                        }
                    }

                    if let savedMessage {
                        Text(savedMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Jamendo (optional)")
                } footer: {
                    Text("Want the Jamendo catalog too? Register free at devportal.jamendo.com, create an app, and paste its Client ID here. It's stored only on this phone, never in the app code. Free Jamendo use is for personal, non-commercial listening.")
                }

                Section {
                    LabeledContent("Streaming", value: "Internet only")
                    LabeledContent("Downloads / offline", value: "None, by design")
                    LabeledContent("iCloud storage", value: "Not used")
                    LabeledContent("Background play", value: "Lock screen + other apps")
                } header: {
                    Text("How it works")
                } footer: {
                    Text("Songs stream over the internet and are never saved to your iPhone. Favorites and recently played save only song names on this device.")
                }

                Section {
                    Text("My Music is a personal-use player. Music is streamed from Audius (and Jamendo, if you add your client ID). Artists retain their rights; each track shows its source and license in Now Playing, with a link to its page.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("About & credits")
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                draftClientID = jamendoClientID
            }
        }
    }
}
