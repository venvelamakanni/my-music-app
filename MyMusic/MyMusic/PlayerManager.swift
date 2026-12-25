import Foundation
import Combine
import AVFoundation
import MediaPlayer
import UIKit

/// Streaming player. Audio is streamed with AVPlayer directly from the
/// catalog URL — nothing is downloaded to disk or cached for offline use.
/// Background playback comes from the `.playback` audio session plus the
/// `audio` background mode in Info.plist; lock-screen controls come from
/// MPRemoteCommandCenter + MPNowPlayingInfoCenter.
@MainActor
final class PlayerManager: ObservableObject {
    enum RepeatMode: CaseIterable {
        case off
        case all
        case one
    }

    @Published private(set) var queue: [Track] = []
    @Published private(set) var currentIndex: Int?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published var shuffle = false
    @Published var repeatMode: RepeatMode = .off

    var currentTrack: Track? {
        guard let currentIndex, queue.indices.contains(currentIndex) else { return nil }
        return queue[currentIndex]
    }

    private let player = AVPlayer()
    private var artworkTrackID: String?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var interruptionObserver: NSObjectProtocol?

    init() {
        configureAudioSession()
        configureRemoteCommands()
        observeTime()
        observeInterruptions()
    }

    // MARK: - Playback control

    /// Play `track`, using `tracks` as the queue (next/previous walk it).
    func play(track: Track, in tracks: [Track]) {
        queue = tracks.isEmpty ? [track] : tracks
        currentIndex = queue.firstIndex(where: { $0.id == track.id }) ?? 0
        loadCurrent(autoplay: true)
    }

    func togglePlayPause() {
        guard currentTrack != nil else { return }
        if isPlaying {
            pause()
        } else {
            resume()
        }
    }

    func resume() {
        guard currentTrack != nil else { return }
        activateAudioSession()
        player.play()
        isPlaying = true
        updateNowPlaying()
    }

    func pause() {
        player.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func next(manual: Bool = true) {
        guard !queue.isEmpty, let currentIndex else { return }

        if shuffle, queue.count > 1 {
            var nextIndex = currentIndex
            while nextIndex == currentIndex {
                nextIndex = Int.random(in: queue.indices)
            }
            self.currentIndex = nextIndex
            loadCurrent(autoplay: true)
            return
        }

        let nextIndex = currentIndex + 1
        if nextIndex < queue.count {
            self.currentIndex = nextIndex
            loadCurrent(autoplay: true)
        } else if repeatMode == .all || manual {
            self.currentIndex = 0
            loadCurrent(autoplay: true)
        } else {
            // End of queue, repeat off: stop on the last track.
            pause()
            seek(to: 0)
        }
    }

    func previous() {
        guard !queue.isEmpty, let currentIndex else { return }
        // Like most players: restart the track first if we're a few
        // seconds in, otherwise go to the previous track.
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        let previousIndex = currentIndex - 1
        self.currentIndex = previousIndex >= 0 ? previousIndex : queue.count - 1
        loadCurrent(autoplay: true)
    }

    func seek(to seconds: Double) {
        let target = max(0, min(seconds, duration > 0 ? duration : seconds))
        let time = CMTime(seconds: target, preferredTimescale: 600)
        player.seek(to: time) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = target
                self.updateNowPlaying()
            }
        }
    }

    func cycleRepeatMode() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    // MARK: - Loading

    private func loadCurrent(autoplay: Bool) {
        guard let track = currentTrack else { return }

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }

        // Stream straight from the network URL. No file is written,
        // so there is no offline copy and no iCloud usage.
        let item = AVPlayerItem(url: track.streamURL)
        item.preferredForwardBufferDuration = 10
        player.replaceCurrentItem(with: item)
        currentTime = 0
        duration = track.duration

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleTrackEnded()
            }
        }

        updateNowPlaying()
        loadArtwork(for: track)

        if autoplay {
            resume()
        } else {
            isPlaying = false
        }
    }

    private func handleTrackEnded() {
        if repeatMode == .one {
            seek(to: 0)
            resume()
        } else {
            next(manual: false)
        }
    }

    // MARK: - Audio session

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        } catch {
            // Playback still works in-app; background audio may be limited.
        }
    }

    private func activateAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Ignore: AVPlayer will surface any real failure as silence,
            // and the user can tap play again.
        }
    }

    private func observeInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard let info = notification.userInfo,
                  let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
                return
            }
            let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            Task { @MainActor in
                guard let self else { return }
                switch type {
                case .began:
                    self.isPlaying = false
                    self.updateNowPlaying()
                case .ended:
                    if options.contains(.shouldResume) {
                        self.resume()
                    }
                @unknown default:
                    break
                }
            }
        }
    }

    // MARK: - Time observer

    private func observeTime() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                let seconds = CMTimeGetSeconds(time)
                if seconds.isFinite {
                    self.currentTime = seconds
                }
                if let itemDuration = self.player.currentItem?.duration {
                    let itemSeconds = CMTimeGetSeconds(itemDuration)
                    if itemSeconds.isFinite, itemSeconds > 0 {
                        self.duration = itemSeconds
                    }
                }
            }
        }
    }

    // MARK: - Lock screen / remote controls

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.resume() }
            return .success
        }

        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }

        center.togglePlayPauseCommand.isEnabled = true
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }

        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }

        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }

        center.changePlaybackPositionCommand.isEnabled = true
        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            let target = positionEvent.positionTime
            Task { @MainActor in self?.seek(to: target) }
            return .success
        }
    }

    private func updateNowPlaying() {
        guard let track = currentTrack else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyPlaybackDuration: duration > 0 ? duration : track.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let album = track.album, !album.isEmpty {
            info[MPMediaItemPropertyAlbumTitle] = album
        }
        // Keep artwork already attached for this same track, if any.
        if artworkTrackID == track.id,
           let existing = MPNowPlayingInfoCenter.default().nowPlayingInfo,
           let artwork = existing[MPMediaItemPropertyArtwork] {
            info[MPMediaItemPropertyArtwork] = artwork
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    /// Fetch artwork into memory only (for the lock screen). Never saved.
    private func loadArtwork(for track: Track) {
        guard let artworkURL = track.artworkURL else { return }
        let trackID = track.id
        Task { [weak self] in
            guard let (data, _) = try? await URLSession.shared.data(from: artworkURL),
                  let image = UIImage(data: data) else {
                return
            }
            await MainActor.run {
                guard let self, self.currentTrack?.id == trackID else { return }
                self.artworkTrackID = trackID
                var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
                info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in
                    image
                }
                MPNowPlayingInfoCenter.default().nowPlayingInfo = info
            }
        }
    }
}
