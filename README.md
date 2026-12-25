# My Music — cloud build (no Xcode on your Mac)

This repo builds the native iPhone app on a **GitHub Actions cloud Mac** and gives
you an **unsigned IPA**. You then sign/install it on your iPhone with your own
free Apple ID using **AltStore Classic** (AltServer on your Mac is only ~14 MB).
No Xcode download, no paid developer account.

Catalog note: free independent catalog (Audius by default, optional Jamendo with
your own client ID in app Settings). Telugu/Hindi/English search and rails are
included, but exact Tollywood/Bollywood hits are not guaranteed and some
results are remixes/mashups/covers — the app shows exact title and artist.

## Step 1 — Put this code in a GitHub repo (one time)

1. On your Mac, unzip `MyMusic-CloudBuild.zip`. You should see a folder
   containing `MyMusic/`, `.github/`, `README.md`, `.gitignore`.
2. Go to github.com, sign in (create a free account if needed), click **+ →
   New repository**. Name it e.g. `my-music-app`. Choose **Private**
   (recommended — this is your personal app). Do NOT add a README/gitignore
   (the upload already has them). Click **Create repository**.
3. On the empty repo page, click **uploading an existing file**.
4. In Finder, open the unzipped folder, select **everything inside it**
   (including the `.github` folder — press Cmd+Shift+. if hidden files are not
   shown), and drag it into the GitHub upload area. Wait for all files to
   list, then click **Commit changes**.

   Private-repo cost: GitHub Free includes about $12/month of Actions usage,
   roughly 190 standard macOS minutes. One build of this app should take only
   a few minutes, so occasional builds stay within the free allowance. (Public
   repos get standard macOS runners free, but then anyone can see the code —
   private is the better default here.)

## Step 2 — Run the cloud build

1. In your repo, open the **Actions** tab. If GitHub asks, enable workflows.
2. The push from Step 1 may already start **Build MyMusic IPA (unsigned)**.
   Otherwise select it on the left and click **Run workflow → Run workflow**.
3. Wait for the green check (a few minutes). Open the finished run and
   download the **MyMusic-unsigned-ipa** artifact at the bottom.
4. Unzip the artifact — inside is `MyMusic-unsigned.ipa`.

If the build fails, open the failed step, copy the red error text, and send it
to Muse to fix the code. Then re-upload the changed file(s) and run again.

## Step 3 — Install on iPhone with AltStore (one time setup)

1. On your Mac, download **AltServer for macOS** from altstore.io
   (AltStore **Classic**, not PAL), move it to Applications, and open it.
   It lives in the menu bar. If it asks to install the Mail plug-in, follow
   the prompts.
2. Connect your iPhone to the Mac with a cable, unlock it, tap **Trust**.
   In Finder, select the iPhone and enable **Sync with this iPhone over Wi-Fi**
   so refreshes can happen wirelessly later.
3. Click the AltServer menu-bar icon → **Install AltStore** → your iPhone.
   Enter your Apple ID when asked (sent to Apple for signing).
4. On the iPhone: **Settings → General → VPN & Device Management** → trust
   your Apple ID profile. Also enable **Developer Mode** under
   **Settings → Privacy & Security** if prompted (iOS 16+), and restart.

## Step 4 — Install My Music

1. Copy `MyMusic-unsigned.ipa` to your iPhone (AirDrop it to yourself, or
   download the artifact in Safari on the iPhone and unzip in Files).
2. Keep AltServer running on the Mac and both devices on the same Wi-Fi.
3. Open **AltStore** on the iPhone → **My Apps** → **+** → pick
   `MyMusic-unsigned.ipa`. Enter your Apple ID password if asked.
4. Open **My Music**, search a Telugu/Hindi/English song, play it, lock the
   screen, and check background playback + lock-screen controls.

## The 7-day rule (free Apple ID)

Apps signed with a free Apple ID expire after **7 days** and stop opening
until refreshed. AltStore refreshes in the background when AltServer is
running on your Mac and the iPhone is on the same Wi-Fi; you can also open
AltStore → My Apps → **Refresh All** manually. Refreshing keeps your
favorites/recents. A free Apple ID allows at most **3 active sideloaded apps**
(AltStore itself counts as one). The $99/year Apple Developer Program removes
the 7-day limit, but it is not required.

## Updating the app later

Upload changed files to the repo (or edit on GitHub), run the workflow again,
download the new IPA, and install it over the old one in AltStore.
