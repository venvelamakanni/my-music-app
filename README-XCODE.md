# My Music — personal iPhone music streaming app

A real native iOS app (SwiftUI) for your own iPhone. Search and stream
Telugu, Hindi and English songs over the internet, with a Home screen,
Search, Library (favorites + recently played), a mini-player, and a full
Now Playing screen with shuffle, repeat and queue.

- **Free catalog, no subscription.** Songs stream from **Audius** (free,
  no account or key needed). Optionally add **Jamendo** with your own free
  client ID (see below).
- **Telugu & Hindi: yes** — there are Telugu and Hindi rails on Home, and
  Search covers all three languages. Honest limit: this is a free
  independent-music catalog, so exact Tollywood / Bollywood film hits are
  **not guaranteed**. Some results are remixes, mashups or covers — the app
  always shows the real title and artist, never relabels them as originals.
- **No downloads, no offline, no iCloud.** Audio streams only; nothing is
  saved to your phone. Favorites/recents save only song names on-device.
- **Background playback.** Music keeps playing when you lock the iPhone or
  switch apps, with lock-screen / Control Center controls (play, pause,
  next, previous, scrub) and artwork.

## Install it on your iPhone (one-time setup)

Your MacBook Air doesn't have Xcode yet, so step 1 is the big one.

1. **Install Xcode (free)** from the Mac App Store on your MacBook.
   It's a large download (several GB) — start it on Wi-Fi and let it finish.
   Cursor can't build iOS apps; Xcode is required for this step.
2. **Unzip** `MyMusic-iOS.zip`, then open **`MyMusic/MyMusic.xcodeproj`**
   in Xcode (double-click it).
3. **Pick your signing team:** select the **MyMusic** project in the left
   sidebar → target **MyMusic** → **Signing & Capabilities** → set **Team**
   to your personal Apple ID. If it's not listed, add it first in
   **Xcode → Settings → Accounts** (your normal Apple ID works; no paid
   developer account needed). If Xcode complains the bundle identifier is
   taken, change `com.personal.mymusic` to something unique, e.g.
   `com.yourname.mymusic`.
4. **Connect your iPhone** to the Mac with a cable. Unlock the iPhone and
   tap **Trust** if asked. If Xcode prompts about **Developer Mode**,
   enable it on the iPhone in **Settings → Privacy & Security →
   Developer Mode**, then restart the iPhone when asked.
5. In Xcode's top bar, choose **your iPhone** as the run destination
   (instead of a simulator), then press **Run** (▶). The app installs and
   launches on your phone. The first launch may ask you to trust the
   developer certificate: **Settings → General → VPN & Device Management**
   → your Apple ID → **Trust**.
6. **7-day expiry (free Apple ID):** apps installed with a free Apple ID
   stop opening after **7 days**. Just plug in and press Run in Xcode again
   to renew — your favorites stay. A paid Apple Developer account
   ($99/year) extends this to 1 year, but it's optional.

After that, the app lives on your Home Screen like any other app, and you
only need the Mac again when the 7 days run out.

## Optional: add the Jamendo catalog

1. Register free at <https://devportal.jamendo.com> and create an app
   (read-only is fine).
2. Copy the app's **Client ID**.
3. In My Music on your iPhone: **Settings → Jamendo → paste → Save**.
   Jamendo results then appear alongside Audius in Search and Home, with a
   "Jamendo" badge and credit/link on each track. The client ID is stored
   only on your phone. Free Jamendo use is personal/non-commercial, which
   matches this app.

## Notes

- Requires iOS 17 or later; iPhone only; portrait.
- Streaming needs internet (Wi-Fi or mobile data). There is deliberately
  no offline mode.
- Artists retain their rights. Each track shows its source (Audius /
  Jamendo) and license in Now Playing, with a link to its page.
- Personal use only — not for publishing or selling.
