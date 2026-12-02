//
//  VideoPlayerVCExtension.swift
//  Qabeela
//
//  Created by macbook pro on 20/02/2025.
//

import UIKit
import AVKit

extension VideoPlayerViewController {
    
    /// Only allow automatic playback when this VC is still visible on screen.
    private func canAutoplayNow() -> Bool {
        return isViewLoaded && view.window != nil && isTopViewController()
    }
    
    /// Pauses any off-screen player instance kept alive after pop (PiP handoff) and stops PiP if it is active.
    /// Call before pushing a new `VideoPlayerViewController` so a previous session cannot keep playing audio.
    static func silenceStoredPlaybackIfNeeded() {
        guard let vc = storedPlayerVC else { return }
        vc.pipSilenceIfNotActivatedWorkItem?.cancel()
        vc.pipSilenceIfNotActivatedWorkItem = nil
        vc.player?.pause()
        vc.isPlaying = false
        if let pip = vc.pipController, pip.isPictureInPictureActive {
            pip.stopPictureInPicture()
        }
    }
    
    func setupAVPlayerObservers() {
        guard let player = player else { return }
        
        // Observe player item status (Loading, Ready, Failed)
        player.currentItem?.addObserver(self, forKeyPath: "status", options: [.new, .old], context: nil)
        
        // Observe buffering status
        player.currentItem?.addObserver(self, forKeyPath: "playbackBufferEmpty", options: [.new, .old], context: nil)
        player.currentItem?.addObserver(self, forKeyPath: "playbackLikelyToKeepUp", options: [.new, .old], context: nil)
        player.currentItem?.addObserver(self, forKeyPath: "loadedTimeRanges", options: [.new], context: nil)

        // Observe playback completion
        NotificationCenter.default.addObserver(self, selector: #selector(videoDidEnd), name: .AVPlayerItemDidPlayToEndTime, object: player.currentItem)
        NotificationCenter.default.addObserver(self, selector: #selector(videoFailed(_:)), name: .AVPlayerItemFailedToPlayToEndTime, object: player.currentItem)

        // Periodically check playback time to save progress
        addPeriodicTimeObserver()

        playbackStartObservation = ViewTracker.observePlaybackStart(of: player) { [weak self] player in
            guard let self = self, self.player === player,
                  let videoID = self.pendingViewVideoID else { return }
            // Report once per play, including replays. Pausing or buffering does not reset it.
            self.pendingViewVideoID = nil
            ViewTracker.reportView(videoId: videoID)
        }

        isObservingPlayer = true
    }

    func removeAVPlayerObservers() {
        playbackStartObservation?.invalidate()
        playbackStartObservation = nil

        if let token = periodicTimeObserverToken, let player = player {
            player.removeTimeObserver(token)
            periodicTimeObserverToken = nil
        }
        
        guard isObservingPlayer, let currentItem = player?.currentItem else {
            isObservingPlayer = false
            return
        }
        
        currentItem.removeObserver(self, forKeyPath: "status")
        currentItem.removeObserver(self, forKeyPath: "playbackBufferEmpty")
        currentItem.removeObserver(self, forKeyPath: "playbackLikelyToKeepUp")
        currentItem.removeObserver(self, forKeyPath: "loadedTimeRanges")
        
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: currentItem)
        NotificationCenter.default.removeObserver(self, name: .AVPlayerItemFailedToPlayToEndTime, object: currentItem)
        
        isObservingPlayer = false
    }
    
    // Handle Video Playback Completion
    @objc func videoDidEnd() {
        guard let topVC = UIApplication.shared.topViewController(), topVC is VideoPlayerViewController else {
            print("Video did end, but VideoPlayerViewController is not the top VC. Skipping play next video.")
            playNextVideoContV.isHidden = true
            countdownTimer?.invalidate()
            return
        }
        
        print("AVPlayerDelegate: ENDED")
        bufferingAnimation.isHidden = true
        bufferingAnimation.stop()
        isPlaying = false
        playPauseIcon.image = UIImage(named: "PlayIcon")
        
        if let videoID = selectedVideo?.videoID {
            saveWatchedDuration(videoID: videoID, duration: 0)
            saveWatchHistoryDuration(videoID: videoID, duration: 0)
        }
        
        // Show next video UI
        if !relatedVideos.isEmpty {
            playNextVideoContV.isHidden = false
            nextVideoCountdownLabel.text = "Next video in 00:05 seconds"
            updateNextVideoUI()
            startCountdown()
        }
    }

    @objc private func videoFailed(_ notification: Notification) {
        logPlayerError(context: "FailedToPlayToEnd")
    }
    
    // Handle KVO Observers
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        guard let playerItem = player?.currentItem else { return }

        if keyPath == "status" {
            if playerItem.status == .readyToPlay {
                print("AVPlayerDelegate: READY TO PLAY")
                isPlayerReady = true // Set player ready when status is readyToPlay
                player?.automaticallyWaitsToMinimizeStalling = false
                setupSlider()
                
                guard canAutoplayNow() else {
                    // User already left this screen (e.g. tapped Back before ready); never autoplay in background.
                    player?.pause()
                    isPlaying = false
                    playPauseIcon.image = UIImage(named: "PlayIcon")
                    return
                }
                
                isPlaying = true
                playPauseIcon.image = UIImage(named: "pauseIcon") // Update icon when ready
                player?.play()
                
                if let watchedDuration = selectedVideo?.watchedDuration, watchedDuration > 0 {
                    let seekTime = CMTime(seconds: watchedDuration, preferredTimescale: 1)
                    player?.seek(to: seekTime, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
                        if finished {
                            if self?.canAutoplayNow() == true {
                                self?.player?.play()
                            } else {
                                self?.player?.pause()
                            }
                        }
                    }
                }
            } else if playerItem.status == .failed {
                isPlayerReady = false
                print("AVPlayerDelegate: ERROR")
                isPlaying = false
                playPauseIcon.image = UIImage(named: "PlayIcon") // Update icon on error
                logPlayerError(context: "statusFailed")
            }
        }
        
        if keyPath == "playbackBufferEmpty" {
            if playerItem.isPlaybackBufferEmpty {
                showBufferingIndicator()
                print("AVPlayerDelegate: BUFFERING")
            }
        }
        
        if keyPath == "playbackLikelyToKeepUp" {
            if playerItem.isPlaybackLikelyToKeepUp {
                isPlayerReady = true
                hideBufferingIndicator()
                print("AVPlayerDelegate: BUFFERING DONE")
                if player?.rate ?? 0 > 0 {
                    isPlaying = true
                    playPauseIcon.image = UIImage(named: "pauseIcon") // Keep play state updated
                }
            }
        }

        if keyPath == "loadedTimeRanges" {
            updateBufferProgress()
        }
    }

    func logPlayerError(context: String) {
        if let error = player?.currentItem?.error {
            print("AVPlayerDelegate: \(context) error -> \(error.localizedDescription)")
            if let underlying = (error as NSError).userInfo[NSUnderlyingErrorKey] as? NSError {
                print("AVPlayerDelegate underlying -> \(underlying.localizedDescription)")
            }
        }

        if let errorLog = player?.currentItem?.errorLog() {
            for (idx, event) in errorLog.events.enumerated() {
                let code = event.errorStatusCode
                let domain = event.errorDomain ?? "nil"
                let comment = event.errorComment ?? "nil"
                let uri = event.uri ?? "nil"
                print("AVPlayerDelegate \(context) errorLog[\(idx)] statusCode=\(code) domain=\(domain) comment=\(comment) uri=\(uri)")
            }
        }

        if let accessLog = player?.currentItem?.accessLog() {
            for (idx, event) in accessLog.events.enumerated() {
                print("AVPlayerDelegate \(context) accessLog[\(idx)] indicatedBitrate=\(event.indicatedBitrate)bps transferDuration=\(event.transferDuration) segments=\(event.numberOfMediaRequests) serverAddress=\(event.serverAddress ?? "nil") playbackStalls=\(event.numberOfStalls)")
            }
        }

        if player?.currentItem?.error == nil && (player?.currentItem?.errorLog() == nil) {
            print("AVPlayerDelegate: \(context) unknown error")
        }
    }
    
    func isTopViewController() -> Bool {
        return navigationController?.visibleViewController == self
    }
    
    func updateNextVideoUI() {
        guard let nextVideo = relatedVideos.first else { return }

        // Set thumbnail & title
        if let imageUrl = URL(string: nextVideo.thumbnail ?? "") {
            nextVideoThumbnail.sd_setImage(with: imageUrl)
        }
        nextVideoTitleLabel.text = nextVideo.title
    }
    
    func startCountdown() {
        countdownSeconds = 5
        countdownTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(updateCountdownLabel), userInfo: nil, repeats: true)
    }

    @objc func updateCountdownLabel() {
        countdownSeconds -= 1
        nextVideoCountdownLabel.text = "Next video in 00:0\(countdownSeconds) seconds"
        
        if countdownSeconds <= 0 {
            countdownTimer?.invalidate()
            countdownTimer = nil
            playNextVideo()
        }
    }
    
    func playNextVideo() {
        guard !relatedVideos.isEmpty else { return }

        // Select next video
        selectedVideo = relatedVideos.removeFirst()

        // Hide countdown UI
        playNextVideoContV.isHidden = true

        // Start playing the next video
        self.startStreaming()
        
        self.getRelatedVideos(videoId: selectedVideo?.videoID ?? 0)
    }

    // Periodically Save Playback Progress
    func addPeriodicTimeObserver() {
        guard let player = player else { return }
        
        if let token = periodicTimeObserverToken {
            player.removeTimeObserver(token)
            periodicTimeObserverToken = nil
        }

        // Observe every 1 second
        let time = CMTimeMakeWithSeconds(1.0, preferredTimescale: 600)
        periodicTimeObserverToken = player.addPeriodicTimeObserver(forInterval: time, queue: .main) { [weak self] _ in
            guard let self = self, let playerItem = self.player?.currentItem else { return }

            let duration = CMTimeGetSeconds(playerItem.duration)
            let currentTime = CMTimeGetSeconds(player.currentTime())

            guard duration.isFinite else { return } // Avoid NaN issues

            let progress = Float(currentTime / duration)

            self.currentVideoTime.text = self.formatTime(seconds: Int(currentTime))
            self.totalVideoDuration.text = self.formatTime(seconds: Int(duration))

            self.bufferProgressBar?.setProgress(self.bufferProgress(), animated: true) // buffered amount (secondary, white)
            self.progressBar.setProgress(progress, animated: true) // playback progress
            self.videoSlider.maximumValue = Float(duration)
            self.videoSlider.value = Float(currentTime)
            self.isPlaying = true
        }
    }

    // Buffer progress for showing a buffered (white) track on the progress bar
    func bufferProgress() -> Float {
        guard let timeRange = player?.currentItem?.loadedTimeRanges.first?.timeRangeValue else {
            return 0
        }
        let bufferedTime = CMTimeGetSeconds(timeRange.start + timeRange.duration)
        if let duration = player?.currentItem?.duration.seconds, duration.isFinite, duration > 0 {
            return Float(bufferedTime / duration)
        }
        return 0
    }

    func updateBufferProgress() {
        let buffer = bufferProgress()
        bufferProgressBar?.setProgress(buffer, animated: true)
    }

    // Show Buffering Animation
    func showBufferingIndicator() {
        bufferingAnimation.isHidden = false
        bufferingAnimation.play()
    }

    // Hide Buffering Animation
    func hideBufferingIndicator() {
        bufferingAnimation.isHidden = true
        bufferingAnimation.stop()
    }
    
    // Allow all orientations (portrait, landscape left, landscape right)
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return .allButUpsideDown
    }
    
    // Allow auto-rotation
    override var shouldAutorotate: Bool {
        return true
    }
    
    //MARK: - Enter or exit fullScreen mode
    func enterFullScreen() {
        guard !isFullScreen else { return }
        
        // Get the key window properly for iOS 15+
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else { return }
        
        NSLayoutConstraint.deactivate(originalConstraints)
        controlsContView.translatesAutoresizingMaskIntoConstraints = false
        
        fullScreenConstraints = [
            controlsContView.topAnchor.constraint(equalTo: window.topAnchor),
            controlsContView.bottomAnchor.constraint(equalTo: window.bottomAnchor),
            controlsContView.leadingAnchor.constraint(equalTo: window.leadingAnchor),
            controlsContView.trailingAnchor.constraint(equalTo: window.trailingAnchor)
        ]
        NSLayoutConstraint.activate(fullScreenConstraints)
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
            self.updatePlayerLayerFrame() // Update AVPlayerLayer frame
        }
        
        isFullScreen = true
        fullScreenIconImg.image = UIImage(named: "minimizeIcon")
    }
    
    func exitFullScreen() {
        guard isFullScreen else { return }
        
        NSLayoutConstraint.deactivate(fullScreenConstraints)
        NSLayoutConstraint.activate(originalConstraints)
        
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
            self.updatePlayerLayerFrame() // Update AVPlayerLayer frame
        }
        
        isFullScreen = false
        fullScreenIconImg.image = UIImage(named: "maximiseIcon")
        
        let isLandscape = UIDevice.current.orientation.isLandscape
        self.updateVideoHeight(isLandscape: isLandscape)
    }
    
    func updatePlayerLayerFrame() {
        playerLayer?.frame = vlcPlayView.bounds
    }
}
