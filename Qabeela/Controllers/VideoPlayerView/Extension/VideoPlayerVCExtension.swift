//
//  VideoPlayerVCExtension.swift
//  Qabeela
//
//  Created by macbook pro on 20/02/2025.
//

import UIKit
import AVKit

extension VideoPlayerViewController {
    
    func setupAVPlayerObservers() {
        guard let player = player else { return }
        
        // Observe player item status (Loading, Ready, Failed)
        player.currentItem?.addObserver(self, forKeyPath: "status", options: [.new, .old], context: nil)
        
        // Observe buffering status
        player.currentItem?.addObserver(self, forKeyPath: "playbackBufferEmpty", options: [.new, .old], context: nil)
        player.currentItem?.addObserver(self, forKeyPath: "playbackLikelyToKeepUp", options: [.new, .old], context: nil)

        // Observe playback completion
        NotificationCenter.default.addObserver(self, selector: #selector(videoDidEnd), name: .AVPlayerItemDidPlayToEndTime, object: player.currentItem)

        // Periodically check playback time to save progress
        addPeriodicTimeObserver()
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
        
        if isPlaying {
            playPauseIcon.image = UIImage(named: "PlayIcon")
        } else {
            playPauseIcon.image = UIImage(named: "pauseIcon")
        }
        
        isPlaying.toggle()
        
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
    
    // Handle KVO Observers
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        guard let playerItem = player?.currentItem else { return }

        if keyPath == "status" {
            if playerItem.status == .readyToPlay {
                print("AVPlayerDelegate: READY TO PLAY")
                setupSlider()
                isPlaying = true
                playPauseIcon.image = UIImage(named: "pauseIcon") // Update icon when ready
                
                if let watchedDuration = selectedVideo?.watchedDuration, watchedDuration > 0 {
                    let seekTime = CMTime(seconds: watchedDuration, preferredTimescale: 1)
                    player?.seek(to: seekTime, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] finished in
                        if finished {
                            if ((self?.isTopViewController()) != nil) {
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

        // Observe every 1 second
        let time = CMTimeMakeWithSeconds(1.0, preferredTimescale: 600)
        player.addPeriodicTimeObserver(forInterval: time, queue: .main) { [weak self] time in
            guard let self = self, let playerItem = self.player?.currentItem else { return }

            let duration = CMTimeGetSeconds(playerItem.duration)
            let currentTime = CMTimeGetSeconds(player.currentTime())

            guard duration.isFinite else { return } // Avoid NaN issues

            let progress = Float(currentTime / duration)

            self.currentVideoTime.text = self.formatTime(seconds: Int(currentTime))
            self.totalVideoDuration.text = self.formatTime(seconds: Int(duration))

            self.progressBar.setProgress(progress, animated: true)
            self.videoSlider.value = Float(time.seconds)
//            print("Progress Time: \(Float(time.seconds))")
            self.isPlaying = true
        }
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
