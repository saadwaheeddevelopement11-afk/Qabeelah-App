//
//  VideoPlayerView.swift
//
//  Created by andrii.golovin on 31.07.17.
//  Copyright © 2017 Andrey Golovin. All rights reserved.
//

import UIKit
import AVKit
import AVFoundation

protocol AGVideoPlayerViewDelegate: AnyObject {
    func videoPlayerView(_ videoPlayerView: AGVideoPlayerView, didUpdateProgress progress: Float)
    func videoPlayerViewDidPause(_ videoPlayerView: AGVideoPlayerView)
    func videoPlayerViewDidPlay(_ videoPlayerView: AGVideoPlayerView, reel: Reel?)
    func videoPlayerViewDidResume(_ videoPlayerView: AGVideoPlayerView)
    func videoPlayerViewIsBuffering(_ videoPlayerView: AGVideoPlayerView, isBuffering: Bool)
}

extension Notification.Name {
    static let playerDidChangeFullscreenMode = Notification.Name("playerDidEnterFullscreenMode")
}

class AGVideoPlayerView: UIView {
    
    var reel: Reel?
    
    //MARK: Public variables
    var videoUrl: URL? {
        didSet {
            prepareVideoPlayer()
        }
    }
    
    var previewImageUrl: URL? {
        didSet {
            previewImageView.sd_setImage(with: previewImageUrl, placeholderImage: UIImage())
            previewImageView.isHidden = false
        }
    }
    
    //Automatically play the video when its view is visible on the screen.
    var shouldAutoplay: Bool = false {
        didSet {
            if shouldAutoplay {
                runTimer()
                runProgressTimer()
            } else {
                removeTimer()
                removeProgressTimer()
            }
        }
    }
    
    //Automatically replay video after playback is complete.
    var shouldAutoRepeat: Bool = false {
        didSet {
            if oldValue == shouldAutoRepeat { return }
            if shouldAutoRepeat {
                NotificationCenter.default.addObserver(self, selector: #selector(itemDidFinishPlaying), name: .AVPlayerItemDidPlayToEndTime, object: nil)
            } else {
                NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: nil)
            }
        }
    }
    
    //MARK: - Video Play and Pause Stuff
    var isPaused: Bool = false {
        didSet {
            if isPaused {
                delegate?.videoPlayerViewDidPause(self)
            } else {
                delegate?.videoPlayerViewDidPlay(self, reel: self.reel)
            }
        }
    }
    
    // Toggle play/pause
    func togglePlayPause() {
        guard let player = playerController.player else { return }
        
        if player.timeControlStatus == .paused {
            player.play()
            isPaused = false
        } else {
            player.pause()
            isPaused = true
        }
    }
    
    //MARK: - ProgressBar Stuff
    weak var delegate: AGVideoPlayerViewDelegate?
    
    var progressUpdateTimer: Timer?
    
    private func runProgressTimer() {
        progressUpdateTimer = Timer.scheduledTimer(timeInterval: 0.5, target: self, selector: #selector(updateProgress), userInfo: nil, repeats: true)
    }
    
    private func removeProgressTimer() {
        progressUpdateTimer?.invalidate()
        progressUpdateTimer = nil
    }
    
    @objc private func updateProgress() {
        guard let player = playerController.player,
              let currentItem = player.currentItem else { return }
        
        let currentTime = CMTimeGetSeconds(player.currentTime())
        let totalTime = CMTimeGetSeconds(currentItem.duration)
        
        if totalTime > 0 {
            let progress = Float(currentTime / totalTime)
            delegate?.videoPlayerView(self, didUpdateProgress: progress)
        }
    }
    
    //MARK: - Buffering Stuff
    private var isBuffering: Bool = false {
        didSet {
            delegate?.videoPlayerViewIsBuffering(self, isBuffering: isBuffering)
        }
    }
    
    private func addBufferingObserver() {
        guard let player = playerController.player else { return }
        
        // Remove existing observers first - try both stored and current player
        if hasTimeControlStatusObserver {
            // Try to remove from stored player first (the one that actually has the observer)
            if let storedPlayer = observedPlayer {
                safeRemoveObserver(storedPlayer, forKeyPath: "timeControlStatus")
                // Only try current player if it's different
                if player !== storedPlayer {
                    safeRemoveObserver(player, forKeyPath: "timeControlStatus")
                }
            } else {
                // No stored player, try current player
                safeRemoveObserver(player, forKeyPath: "timeControlStatus")
            }
            hasTimeControlStatusObserver = false
        }
        
        if hasBufferEmptyObserver {
            // Try to remove from stored item first
            if let storedItem = observedPlayerItem {
                safeRemoveObserver(storedItem, forKeyPath: "isPlaybackBufferEmpty")
            }
            // Also try current item if it's different from stored item
            if let currentItem = player.currentItem {
                if observedPlayerItem === nil || currentItem !== observedPlayerItem {
                    safeRemoveObserver(currentItem, forKeyPath: "isPlaybackBufferEmpty")
                }
            }
            hasBufferEmptyObserver = false
        }
        
        // Now add observers to the current player
        // Observe timeControlStatus for buffering
        let timeControlOptions: NSKeyValueObservingOptions = [.new, .old]
        safeAddObserver(player, forKeyPath: "timeControlStatus", options: timeControlOptions)
        hasTimeControlStatusObserver = true
        observedPlayer = player
        
        // Observe AVPlayerItem playback buffer
        if let item = player.currentItem {
            let bufferOptions: NSKeyValueObservingOptions = [.new, .old]
            safeAddObserver(item, forKeyPath: "isPlaybackBufferEmpty", options: bufferOptions)
            hasBufferEmptyObserver = true
            observedPlayerItem = item
        }
    }
    
    private func removeBufferingObserver() {
        // Remove timeControlStatus observer
        if hasTimeControlStatusObserver {
            // Try to remove from current player first (most likely to have the observer)
            if let currentPlayer = playerController.player {
                safeRemoveObserver(currentPlayer, forKeyPath: "timeControlStatus")
            }
            // Also try to remove from stored reference if it's different
            if let storedPlayer = observedPlayer, storedPlayer !== playerController.player {
                safeRemoveObserver(storedPlayer, forKeyPath: "timeControlStatus")
            }
            hasTimeControlStatusObserver = false
        }
        
        // Remove buffer empty observer
        if hasBufferEmptyObserver {
            // Try to remove from current player item first
            if let currentItem = playerController.player?.currentItem {
                safeRemoveObserver(currentItem, forKeyPath: "isPlaybackBufferEmpty")
            }
            // Also try to remove from stored reference if it's different
            if let storedItem = observedPlayerItem, storedItem !== playerController.player?.currentItem {
                safeRemoveObserver(storedItem, forKeyPath: "isPlaybackBufferEmpty")
            }
            hasBufferEmptyObserver = false
        }
        
        // Clear stored references
        observedPlayer = nil
        observedPlayerItem = nil
    }
    
    //Automatically switch to full-screen mode when device orientation did change to landscape.
    //    var shouldSwitchToFullscreen: Bool = false {
    //        didSet {
    //            if oldValue == shouldSwitchToFullscreen { return }
    //            if shouldSwitchToFullscreen {
    //                NotificationCenter.default.addObserver(self, selector: #selector(deviceOrientationDidChange(_:)), name: .playerDidChangeFullscreenMode, object: nil)
    //            } else {
    //                NotificationCenter.default.removeObserver(self, name: .AVPlayerItemDidPlayToEndTime, object: nil)
    //            }
    //        }
    //    }
    
    //Use AVPlayer's controls or custom. Now custom control view has only "Play" button. Add additional controls if needed.
    var showsCustomControls: Bool = true {
        didSet {
            //playerController.showsPlaybackControls = !showsCustomControls
            customControlsContentView.isHidden = !showsCustomControls
        }
    }
    
    //Value from 0.0 to 1.0, which sets the minimum percentage of the video player's view visibility on the screen to start playback.
    var minimumVisibilityValueForStartAutoPlay: CGFloat = 0.9
    
    //Mute the video.
    var isMuted: Bool = false {
        didSet {
            playerController.player?.isMuted = isMuted
        }
    }
    
    //MARK: Private variables
    //private var progressBar: UIProgressView!
    let playerController = AVPlayerViewController()
    fileprivate var isPlaying: Bool = false
    fileprivate var videoAsset: AVURLAsset?
    fileprivate var displayLink: CADisplayLink?
    
    fileprivate var previewImageView: UIImageView!
    fileprivate var customControlsContentView: UIView!
    fileprivate var isFullscreen = false
    
    // Track observer state to prevent crashes
    private var hasPlayerRateObserver = false
    private var hasContentOverlayBoundsObserver = false
    private var hasTimeControlStatusObserver = false
    private var hasBufferEmptyObserver = false
    private weak var observedContentOverlayView: UIView?
    private weak var observedPlayer: AVPlayer?
    private weak var observedPlayerItem: AVPlayerItem?
    private var reelPlaybackObservation: NSKeyValueObservation?
    private var hasReportedVisiblePlay = false
    
    //MARK: Life cycle
    deinit {
        NotificationCenter.default.removeObserver(self)
        removePlayerObservers()
        displayLink?.invalidate()
        removeBufferingObserver()
    }
    
    required override init(frame: CGRect) {
        super.init(frame: frame)
        setUpView()
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setUpView()
    }
    
    override func willMove(toWindow newWindow: UIWindow?) {
        super.willMove(toWindow: newWindow)
        if newWindow == nil {
            // View is being removed from window - clean up observers before deallocation
            pause()
            hasReportedVisiblePlay = false
            removeTimer()
            removePlayerObservers()
            removeBufferingObserver()
        } else {
            if shouldAutoplay {
                runTimer()
            }
        }
    }
}

//MARK: View configuration
extension AGVideoPlayerView {
    fileprivate func setUpView() {
        self.backgroundColor = .black
        addVideoPlayerView()
        configurateControls()
    }
    
    private func addVideoPlayerView() {
        playerController.view.frame = self.bounds
        playerController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        playerController.showsPlaybackControls = false // Ensure controls are hidden
        playerController.view.isUserInteractionEnabled = false // Prevent interaction with AVPlayer
        self.insertSubview(playerController.view, at: 0)
    }
    
    fileprivate func configurateControls() {
        customControlsContentView = UIView(frame: self.bounds)
        customControlsContentView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        customControlsContentView.backgroundColor = .clear
        
        previewImageView = UIImageView(frame: self.bounds)
        previewImageView.contentMode = .scaleAspectFit
        previewImageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        previewImageView.clipsToBounds = true
        
        addSubview(previewImageView)
        addSubview(customControlsContentView)
        
        // Add custom tap gesture for play/pause
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(didTapOnView))
        self.addGestureRecognizer(tapGesture)
    }
    
    // Handle custom tap
    @objc private func didTapOnView() {
        
        if isPlaying {
            didTapPause()
        } else {
            didTapPlay()
        }
    }
}

//MARK: Timer part
extension AGVideoPlayerView {
    fileprivate func runTimer() {
        if displayLink != nil {
            displayLink?.isPaused = false
            return
        }
        displayLink = CADisplayLink(target: self, selector: #selector(timerAction))
        if #available(iOS 10.0, *) {
            displayLink?.preferredFramesPerSecond = 5
        } else {
            displayLink?.frameInterval = 5
        }
        displayLink?.add(to: .current, forMode: .common)
    }
    
    fileprivate func removeTimer() {
        displayLink?.invalidate()
        displayLink = nil
    }
    
    @objc private func timerAction() {
        guard videoUrl != nil else {
            return
        }
        if isVisible() {
            play()
        } else {
            pause()
            hasReportedVisiblePlay = false
        }
    }
}

//MARK: Logic of the view's position search on the app screen.
extension AGVideoPlayerView {
    fileprivate func isVisible() -> Bool {
        if self.window == nil {
            return false
        }
        let displayBounds = UIScreen.main.bounds
        let selfFrame = self.convert(self.bounds, to: UIApplication.shared.keyWindow)
        let intersection = displayBounds.intersection(selfFrame)
        let visibility = (intersection.width * intersection.height) / (frame.width * frame.height)
        return visibility >= minimumVisibilityValueForStartAutoPlay
    }
}

//MARK: Video player part
extension AGVideoPlayerView {
    
    fileprivate func prepareVideoPlayer() {
        // Remove existing observers before creating new player
        removePlayerObservers()
        removeBufferingObserver()
        reelPlaybackObservation?.invalidate()
        reelPlaybackObservation = nil
        hasReportedVisiblePlay = false
        
        guard let url = videoUrl else {
            videoAsset = nil
            playerController.player = nil
            return
        }
        videoAsset = AVURLAsset(url: url)
        let item = AVPlayerItem(asset: videoAsset!)
        let player = AVPlayer(playerItem: item)
        playerController.player = player
        reelPlaybackObservation = ViewTracker.observePlaybackStart(of: player) { [weak self] player in
            guard let self = self, self.playerController.player === player,
                  self.isVisible(), !self.hasReportedVisiblePlay, let videoID = self.reel?.videoID else { return }
            // Pausing, seeking and automatic looping keep the same visible play.
            self.hasReportedVisiblePlay = true
            ViewTracker.reportView(videoId: videoID)
        }
        addPlayerObservers()
//        player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.1, preferredTimescale: 600), queue: .main) { [weak self] _ in
//            //            self?.updateProgress()
//        }
    }
    
    @objc fileprivate func didTapPlay() {
        isPaused = false
        displayLink?.isPaused = false
        play()
    }
    
    @objc fileprivate func didTapPause() {
        isPaused = true
        displayLink?.isPaused = true
        pause()
    }
    
    func play() {
        if isPlaying { return }
        isPlaying = true
        
        videoAsset?.loadValuesAsynchronously(forKeys: ["playable", "tracks", "duration"], completionHandler: {
            DispatchQueue.main.async {
                if self.isPlaying == true {
                    self.previewImageView.isHidden = true
                    self.playerController.player?.play()
                    self.delegate?.videoPlayerViewDidResume(self)
                    self.delegate?.videoPlayerViewDidPlay(self, reel: self.reel)
                }
            }
        })
    }
    
    func pause() {
        if isPlaying {
            isPlaying = false
            playerController.player?.pause()
        }
    }
    
    @objc fileprivate func itemDidFinishPlaying() {
        if isPlaying {
            playerController.player?.seek(to: CMTime.zero, toleranceBefore: CMTime.zero, toleranceAfter: CMTime.zero)
            playerController.player?.play()
        }
    }
}

//MARK: Player size observing part
extension AGVideoPlayerView {
    
    // Safe observer addition helper
    private func safeAddObserver(_ object: NSObject, forKeyPath keyPath: String, options: NSKeyValueObservingOptions = []) {
        object.addObserver(self, forKeyPath: keyPath, options: options, context: nil)
    }
    
    // Safe observer removal helper using Objective-C category
    // This safely catches NSException if observer wasn't registered
    private func safeRemoveObserver(_ object: NSObject?, forKeyPath keyPath: String) {
        guard let object = object else { return }
        
        // Try to use the Objective-C safeRemoveObserver method if available
        let selector = NSSelectorFromString("safeRemoveObserver:forKeyPath:")
        if object.responds(to: selector) {
            // Use the safe Objective-C method that catches NSException
            _ = object.perform(selector, with: self, with: keyPath)
        } else {
            // Fallback: use regular removeObserver (will crash if not registered)
            // This should only happen if the Objective-C category isn't loaded
            // In that case, we rely on proper state tracking
            object.removeObserver(self, forKeyPath: keyPath)
        }
    }
    
    fileprivate func addPlayerObservers() {
        // Remove existing observers first to prevent duplicates
        removePlayerObservers()
        
        // Add player rate observer
        if let player = playerController.player {
            safeAddObserver(player, forKeyPath: "rate", options: .new)
            hasPlayerRateObserver = true
            observedPlayer = player
        }
        
        // Add content overlay bounds observer
        if let contentOverlayView = playerController.contentOverlayView {
            safeAddObserver(contentOverlayView, forKeyPath: "bounds", options: .new)
            hasContentOverlayBoundsObserver = true
            observedContentOverlayView = contentOverlayView
        }
        
        addBufferingObserver()
    }
    
    fileprivate func removePlayerObservers() {
        // Remove player rate observer only if we added it
        if hasPlayerRateObserver {
            if let player = observedPlayer ?? playerController.player {
                safeRemoveObserver(player, forKeyPath: "rate")
            }
            hasPlayerRateObserver = false
        }
        
        // Remove content overlay bounds observer only if we added it
        // This is the most problematic one since contentOverlayView can change
        if hasContentOverlayBoundsObserver {
            // Try to remove from stored reference first (most reliable)
            if let contentOverlayView = observedContentOverlayView {
                safeRemoveObserver(contentOverlayView, forKeyPath: "bounds")
            } else if let contentOverlayView = playerController.contentOverlayView {
                // Fallback to current contentOverlayView if stored reference is nil
                safeRemoveObserver(contentOverlayView, forKeyPath: "bounds")
            }
            // Always clear the flag even if we couldn't remove (object might be deallocated)
            hasContentOverlayBoundsObserver = false
            observedContentOverlayView = nil
        }
        
        observedPlayer = nil
    }
    
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        switch keyPath! {
        case "rate":
            self.previewImageView.isHidden = true
        case "bounds":
            let fullscreen = playerController.contentOverlayView?.bounds == UIScreen.main.bounds
            if isFullscreen != fullscreen {
                isFullscreen = fullscreen
                NotificationCenter.default.post(name: .playerDidChangeFullscreenMode, object: isFullscreen)
            }
        case "timeControlStatus":
            switch playerController.player?.timeControlStatus {
            case .waitingToPlayAtSpecifiedRate:
                isBuffering = true
            case .playing:
                isBuffering = false
            default:
                break
            }
        case "isPlaybackBufferEmpty":
            if let isEmpty = playerController.player?.currentItem?.isPlaybackBufferEmpty, isEmpty {
                isBuffering = true
            } else {
                isBuffering = false
            }
            
        default:
            break
        }
    }
}

////MARK: Device orientation observing
extension AGVideoPlayerView {
    
    @objc fileprivate func deviceOrientationDidChange(_ notification: Notification) {
        if isFullscreen || !isVisible() { return }
        if let orientation = (notification.object as? UIDevice)?.orientation, orientation == .landscapeLeft || orientation == .landscapeRight {
            playerController.forceFullScreenMode()
            updateDeviceOrientation(with: orientation)
        }
    }
    
    private func updateDeviceOrientation(with orientation: UIDeviceOrientation) {
        UIDevice.current.setValue(UIDeviceOrientation.portrait.rawValue, forKey: "orientation")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: {
            UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
        })
    }
}

////MARK: AVPlayerViewController extension for force fullscreen mode
extension AVPlayerViewController {
    func forceFullScreenMode() {
        let selectorName : String = {
            if #available(iOS 11, *) {
                return "_transitionToFullScreenAnimated:completionHandler:"
            } else {
                return "_transitionToFullScreenViewControllerAnimated:completionHandler:"
            }
        }()
        let selectorToForceFullScreenMode = NSSelectorFromString(selectorName)
        if self.responds(to: selectorToForceFullScreenMode) {
            self.perform(selectorToForceFullScreenMode, with: true, with: nil)
        }
    }
}
