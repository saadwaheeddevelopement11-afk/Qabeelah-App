//
//  VideoPlayerViewController.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit
import SDWebImage
import Lottie
import RealmSwift
import AVKit

var storedPlayerVC: VideoPlayerViewController?

class VideoPlayerViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var headerView: UIView!
    @IBOutlet weak var videosTblView: UITableView!
    @IBOutlet weak var profileImgCont: UIView!
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var commentsProfileImg: UIImageView!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var videoTitle: UILabel!
    @IBOutlet weak var videoInfo: UILabel!
    @IBOutlet weak var likesLbl: UILabel!
    @IBOutlet weak var dislikesLbl: UILabel!
    @IBOutlet weak var commentsLbl: UILabel!
    @IBOutlet weak var commentsSectionLbl: UILabel!
    @IBOutlet weak var subscriberCount: UILabel!
    @IBOutlet weak var videoThumbnail: UIImageView!
    @IBOutlet weak var vlcPlayView: UIView!
    @IBOutlet weak var vlcPlayBtn: UIButton!
    @IBOutlet weak var controlsContView: UIView!
    @IBOutlet weak var playerLeftView: UIView!
    @IBOutlet weak var playerRighttView: UIView!
    @IBOutlet weak var videoViewHeightConstraint: NSLayoutConstraint!
    @IBOutlet weak var progressBar: UIProgressView!
    @IBOutlet weak var currentVideoTime: UILabel!
    @IBOutlet weak var totalVideoDuration: UILabel!
    @IBOutlet weak var likeImg: UIImageView!
    @IBOutlet weak var disLikeImg: UIImageView!
    @IBOutlet var bufferingAnimation: LottieAnimationView!
    @IBOutlet weak var playPauseIcon: UIImageView!
    @IBOutlet weak var videoSlider: UISlider!
    @IBOutlet weak var fullScreenIconImg: UIImageView!
    @IBOutlet weak var followContView: UIView!
    @IBOutlet weak var followLbl: UILabel!
    @IBOutlet weak var seeMoreArrowDownImg: UIImageView!
    
    @IBOutlet weak var tagsLbl: UILabel!
    @IBOutlet weak var tagscontView: UIView!
    
    @IBOutlet weak var watchLaterContView: UIView!
    @IBOutlet weak var watchLaterLbl: UILabel!
    @IBOutlet weak var watchLaterImg: UIImageView!
    
    @IBOutlet weak var commentsTopView: UIView!
    @IBOutlet weak var commentsMiddleView: UIView!
    @IBOutlet weak var commentsBottomView: UIView!
    @IBOutlet weak var commentsBtnOutlet: UIButton!
    
    @IBOutlet weak var vlcPlayViewTopConstraint: NSLayoutConstraint!
    @IBOutlet weak var vlcPlayViewBottomConstraint: NSLayoutConstraint!
    @IBOutlet weak var vlcPlayViewLeadingConstraint: NSLayoutConstraint!
    @IBOutlet weak var vlcPlayViewTrailingConstraint: NSLayoutConstraint!
    @IBOutlet weak var commentsSectionHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var playNextVideoContV: UIView!
    @IBOutlet weak var nextVideoThumbnail: UIImageView!
    @IBOutlet weak var nextVideoTitleLabel: UILabel!
    @IBOutlet weak var nextVideoContHeight: NSLayoutConstraint!
    @IBOutlet weak var nextVideoCountdownLabel: UILabel!
        
    var countdownTimer: Timer?
    var countdownSeconds = 5
    
    @IBOutlet weak var seekFarwardBtn: UIButton!
    @IBOutlet weak var seekBackwardBtn: UIButton!
    
    var player: AVPlayer?
    var playerLayer: AVPlayerLayer!
    var bufferProgressBar: UIProgressView? // shows buffered range behind playback bar
    var pipController: AVPictureInPictureController?
    var playerItem: AVPlayerItem!
    var playerViewController: AVPlayerViewController!
    var periodicTimeObserverToken: Any?
    
    var relatedVideos: [Video] = []
    var selectedVideo: Video?
    
    var categoryRemainingVideos: [CategoryVideo] = []
    var categorySelectedVideo: CategoryVideo?
    
    var hideControlsTimer: Timer?
    var bufferingTimer: Timer?
    var playbackTimer: Timer?
    
    var isPlaying = false
    var isFullScreen = false
    var originalFrame: CGRect?
    var originalConstraints: [NSLayoutConstraint] = []
    
    // Define these at the class level
    var fullScreenConstraints: [NSLayoutConstraint] = []
    
    var isPlayerReady = false
    var isObservingPlayer = false
    private let maxPlaybackResolution = CGSize(width: 1920, height: 1080) // cap resolution for heavy videos
    
    /// If PiP was requested on pop but never activates, we pause the player after a short delay (see `viewWillDisappear`).
    var pipSilenceIfNotActivatedWorkItem: DispatchWorkItem?
    
    var isFetchingRelatedVideos = false
    var currentVideoID: Int? // Track currently loaded video
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        videoInfo.textColor = .lightGray
        
        videosTblView.delegate = self
        videosTblView.dataSource = self
        videosTblView.register(UINib(nibName: "HomeVideosCell", bundle: .main), forCellReuseIdentifier: "HomeVideosCell")
        videoSlider.setThumbImage(UIImage(named: "Ellipse 19"), for: .normal)
        
        // Add a buffer progress bar behind the main progress bar
        let bufferBar = UIProgressView(progressViewStyle: .default)
        bufferBar.translatesAutoresizingMaskIntoConstraints = false
        bufferBar.progressTintColor = UIColor.white.withAlphaComponent(0.6)
        bufferBar.trackTintColor = UIColor.clear
        bufferBar.progress = 0
        if let container = progressBar.superview {
            container.insertSubview(bufferBar, belowSubview: progressBar)
            NSLayoutConstraint.activate([
                bufferBar.leadingAnchor.constraint(equalTo: progressBar.leadingAnchor),
                bufferBar.trailingAnchor.constraint(equalTo: progressBar.trailingAnchor),
                bufferBar.centerYAnchor.constraint(equalTo: progressBar.centerYAnchor),
                bufferBar.heightAnchor.constraint(equalTo: progressBar.heightAnchor)
            ])
            self.bufferProgressBar = bufferBar
        }
        
        setupAudioSession()
        addGestureRecognizer()
        
        pipController?.stopPictureInPicture()
        
        //Play Selected Video
        self.startStreaming()
        
        // Set up the tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        vlcPlayView.addGestureRecognizer(tapGesture)
        vlcPlayView.isUserInteractionEnabled = true
        
        // Initially hide the controls
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.hideControls()
        }
        
        //Start animation
        //Set animation loop mode
        bufferingAnimation!.loopMode = .loop
        //Animation speed
        bufferingAnimation!.animationSpeed = 1.5
        //Play
        bufferingAnimation?.play()
        
        // Add gesture recognizers
        addGestureRecognizers()
        
        self.videosLikedByUser()
        
        getRelatedVideos(videoId: selectedVideo?.videoID ?? 0)
        
        NotificationCenter.default.addObserver(self, selector: #selector(orientationChanged), name: UIDevice.orientationDidChangeNotification, object: nil)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.tabBarController?.tabBar.isHidden = true
        
        // Allow all orientations when this view controller appears
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        appDelegate.restrictRotation = .allButUpsideDown
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        
        if storedPlayerVC != nil {
            VideoPlayerViewController.silenceStoredPlaybackIfNeeded()
            storedPlayerVC = nil
        }
        
        // Check if coming back from a popped VC
        if isMovingToParent {
            print("VideoPlayerViewController was pushed, not returning from pop")
            return
        }
        
        print("Returning to VideoPlayerViewController after pop")
        
        // Check if PiP is active and restore the video
        if let pipController = pipController, pipController.isPictureInPictureActive {
            print("Restoring PiP video on return from pop")
            pipController.stopPictureInPicture()
            
            // Ensure the playerLayer is correctly added back
            vlcPlayView.layer.addSublayer(playerLayer)
            playerLayer.frame = vlcPlayView.bounds
        }
        
        if isPlaying {
            playPauseIcon.image = UIImage(named: "playIcon")
        } else {
            playPauseIcon.image = UIImage(named: "pauseIcon")
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        // Save video time for continue watching only when leaving mid-playback (not when video was played to end)
        playbackTimer?.invalidate()
        playbackTimer = nil
        if let videoID = selectedVideo?.videoID,
           let player = player,
           let item = player.currentItem,
           item.status == .readyToPlay {
            let currentTime = player.currentTime().seconds
            let duration = item.duration.seconds
            if currentTime >= 5, duration.isFinite, duration > 0, currentTime < duration - 0.5 {
                let playedSeconds = Int(currentTime)
                VideoHistoryService.shared.saveVideoTime(videoId: videoID, playedSeconds: playedSeconds, completion: nil)
            }
        }
        
        super.viewWillDisappear(animated)
        
        self.tabBarController?.tabBar.isHidden = false
        
        // Restrict to portrait when this view controller disappears
        let appDelegate = UIApplication.shared.delegate as! AppDelegate
        appDelegate.restrictRotation = .portrait
        
        countdownTimer?.invalidate()
        countdownTimer = nil
        
        pipSilenceIfNotActivatedWorkItem?.cancel()
        pipSilenceIfNotActivatedWorkItem = nil
        
        let canAttemptPiPOnExit = isPlayerReady && (pipController?.isPictureInPicturePossible == true)
        
        if self.isMovingFromParent {
            // Keep a stored instance only when PiP handoff is actually possible.
            storedPlayerVC = canAttemptPiPOnExit ? self : nil
        }
        
        if canAttemptPiPOnExit, let pipController = pipController {
            pipController.startPictureInPicture()
            // PiP starts asynchronously; if it never becomes active, pause or audio continues in the background.
            let work = DispatchWorkItem { [weak self] in
                guard let self = self else { return }
                guard self.pipController?.isPictureInPictureActive != true else { return }
                self.stopAndReleasePlayerForExit()
            }
            pipSilenceIfNotActivatedWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: work)
        } else {
            // If PiP is not possible OR player is not ready, pause and reset the player
            print("Pausing player - either PiP not possible or player not ready.")
            stopAndReleasePlayerForExit()
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        profileImg.layer.cornerRadius = profileImg.bounds.size.height/2
        commentsProfileImg.layer.cornerRadius = commentsProfileImg.bounds.size.height/2
        commentsProfileImg.clipsToBounds = true
        
        followContView.layer.borderWidth = 1
        followContView.layer.borderColor = UIColor.white.cgColor
        followContView.layer.cornerRadius = followContView.bounds.size.height/2
    }
    
    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        
        coordinator.animate(alongsideTransition: { _ in
            // Determine if the new orientation is landscape or portrait
            let isLandscape = UIDevice.current.orientation.isLandscape
            
            // Call the method to update the height constraint based on orientation
            self.updateVideoHeight(isLandscape: isLandscape)
            
        }, completion: nil)
    }
    
    func updateVideoHeight(isLandscape: Bool) {
        // Assuming videoHeightConstraint is your NSLayoutConstraint
        guard isFullScreen == false else {return}
        
        let screenHeight = UIScreen.main.bounds.height
        
        if isLandscape {
            // In landscape, set video height to 80% of the screen height
            self.videoViewHeightConstraint.constant = screenHeight * 0.8
        } else {
            // In portrait, set video height to 24% of the screen height
            self.videoViewHeightConstraint.constant = screenHeight * 0.01
        }
        
        // If the video is in fullscreen mode, you can add a check
        if isFullScreen {
            // Set height to the full screen size if needed
            self.videoViewHeightConstraint.constant = screenHeight
        }
        
        // Apply the changes with animation if needed
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }
    
    func setupSlider() {
        // Configure the slider
        videoSlider.minimumValue = 0
        videoSlider.addTarget(self, action: #selector(sliderTouchDown(_:)), for: .touchDown)
        videoSlider.addTarget(self, action: #selector(sliderTouchUp(_:)), for: [.touchUpInside, .touchUpOutside])
        videoSlider.addTarget(self, action: #selector(sliderValueChanged(_:)), for: .valueChanged)

        // Add tap gesture for seeking by tapping
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(sliderTapped(_:)))
        videoSlider.addGestureRecognizer(tapGesture)

        // Ensure player and item exist
        guard let currentItem = player?.currentItem else { return }

        // Get the duration of the video
        let duration = CMTimeGetSeconds(currentItem.asset.duration)
        if duration.isFinite {
            videoSlider.maximumValue = Float(duration)
            print("Maximum Duration value: \(duration)")
        }
    }

    @objc func sliderTapped(_ gestureRecognizer: UITapGestureRecognizer) {
        //let slider = videoSlider
        let location = gestureRecognizer.location(in: videoSlider)
        let percentage = Float(location.x / (videoSlider.bounds.width)) // 0.0 – 1.0
        let value = percentage * (videoSlider.maximumValue - videoSlider.minimumValue) + videoSlider.minimumValue
        videoSlider.setValue(value, animated: true)
        
        // Seek to tapped position
        sliderValueChanged(videoSlider)
    }

    @objc func sliderTouchDown(_ sender: UISlider) {
        player?.pause()
    }

    @objc func sliderTouchUp(_ sender: UISlider) {
        sliderValueChanged(sender)
        player?.play()
    }

    @objc func sliderValueChanged(_ sender: UISlider) {
        guard let player = player else { return }
        let targetTime = CMTime(seconds: Double(sender.value), preferredTimescale: 600)
        player.seek(to: targetTime, toleranceBefore: .zero, toleranceAfter: .zero) { finished in
            if finished {
                DispatchQueue.main.async {
                    player.play()
                }
            }
        }
    }
    
    @objc func orientationChanged() {
        if UIDevice.current.orientation.isLandscape {
            print("Switched to Landscape Mode")
            // Perform action for landscape
            seeMoreArrowDownImg.isHidden = true
        } else if UIDevice.current.orientation.isPortrait {
            print("Switched to Portrait Mode")
            // Perform action for portrait
            seeMoreArrowDownImg.isHidden = false
        }
    }
    
    @objc func addPeriodicTimeObserverWatchDuration() {
        playbackTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(savePlaybackProgress), userInfo: nil, repeats: true)
    }
    
    @objc func savePlaybackProgress() {
        guard let videoID = selectedVideo?.videoID else { return }
        guard let player = player, player.timeControlStatus == .playing else { return }
        
        let currentTime = player.currentTime().seconds // Get current playback time in seconds
        
        if currentTime >= 5 { // Save progress only after 5 seconds
            // Save to server instead of Realm
            let playedSeconds = Int(currentTime)
            VideoHistoryService.shared.saveVideoTime(videoId: videoID, playedSeconds: playedSeconds) { success in
                if success {
                    print("✅ Video time saved to server: \(playedSeconds) seconds for video ID: \(videoID)")
                } else {
                    print("⚠️ Failed to save video time to server")
        }
    }
        }
    }
    
    // MARK: - Deprecated Realm Methods (kept for backward compatibility if needed)
    // These methods are no longer used but kept in case of rollback
    func saveWatchedDuration(videoID: Int, duration: Double) {
        // Deprecated: Now using server-based history
        // Keeping for backward compatibility
    }
    
    func saveWatchHistoryDuration(videoID: Int, duration: Double) {
        // Deprecated: Now using server-based history
        // Keeping for backward compatibility
    }
    
    func showControls() {
        controlsContView.isHidden = false
        videoThumbnail.isHidden = true
    }
    
    @objc func hideControls() {
        controlsContView.isHidden = true
        videoThumbnail.isHidden = true
    }
    
    @objc func handleTap() {
        // Show the controls
        showControls()
        
        // Invalidate the existing timer
        hideControlsTimer?.invalidate()
        
        // Start a new timer
        hideControlsTimer = Timer.scheduledTimer(timeInterval: 4.0, target: self, selector: #selector(hideControls), userInfo: nil, repeats: false)
    }
    
//    func updateUI(with stats: VideoStats) {
//        viewsLbl.text = "\(stats.new_views ?? 0)"
//    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        self.updatePlayerLayerFrame()
    }
    
    func addGestureRecognizer() {
        
        let swipeDownGesture1 = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeDown(_:)))
        swipeDownGesture1.direction = .down
        controlsContView.addGestureRecognizer(swipeDownGesture1)
        
        let swipeDownGesture2 = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeDown(_:)))
        swipeDownGesture2.direction = .down
        vlcPlayView.addGestureRecognizer(swipeDownGesture2)
    }
    
    @objc func handleSwipeDown(_ gesture: UISwipeGestureRecognizer) {
        guard !isFullScreen else {
            exitFullScreen()
            return
        }
        
        if let pipController = pipController, pipController.isPictureInPicturePossible {
            pipController.startPictureInPicture()
            // Pop the view controller after starting PiP
            self.navigationController?.popViewController(animated: true)
        } else {
            print("PiP is not possible at this time.")
        }
    }
    
    func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
        }
    }
    
    func startStreaming() {
        
        pipSilenceIfNotActivatedWorkItem?.cancel()
        pipSilenceIfNotActivatedWorkItem = nil
        
        isPlayerReady = false
        // Stop Picture-in-Picture if it's active
        if let pipController = pipController, pipController.isPictureInPictureActive {
            pipController.stopPictureInPicture()
        }
        
        videoThumbnail.isHidden = false
        
        //Stop and release the previous player instance
        removeAVPlayerObservers()
        if let existingPlayer = player {
            existingPlayer.pause()
            existingPlayer.replaceCurrentItem(with: nil)
        }
        player = nil
        
        //Remove the previous player layer if it exists
        if let existingPlayerLayer = playerLayer {
            print("Removing old player layer")
            existingPlayerLayer.removeFromSuperlayer()
        }
        playerLayer = nil
        
        guard let urlString = selectedVideo?.videoLocation, let url = URL(string: urlString) else {
            print("Invalid video URL")
            return
        }
        
        // Configure asset to allow constrained networks and cap resolution for huge files
        let assetOptions: [String: Any] = [
            AVURLAssetAllowsCellularAccessKey: true,
            AVURLAssetAllowsConstrainedNetworkAccessKey: true,
            AVURLAssetAllowsExpensiveNetworkAccessKey: true
        ]
        let asset = AVURLAsset(url: url, options: assetOptions)

        playerItem = AVPlayerItem(asset: asset)
        playerItem.preferredForwardBufferDuration = 8 // allow a bit more buffer for long videos
        playerItem.preferredPeakBitRate = 4_000_000 // ~4 Mbps target to help HD without overloading
        playerItem.preferredMaximumResolution = maxPlaybackResolution
        if #available(iOS 10.0, *) {
            playerItem.canUseNetworkResourcesForLiveStreamingWhilePaused = true
        }

        if player?.currentItem != nil {
            player?.replaceCurrentItem(with: playerItem)
        } else {
            player = AVPlayer(playerItem: playerItem)
        }

        player?.automaticallyWaitsToMinimizeStalling = true
        
        setupAVPlayerObservers()
        
        // Setup AVPlayerLayer to display video
        playerLayer = AVPlayerLayer(player: player)
        playerLayer.frame = vlcPlayView.bounds
        playerLayer.videoGravity = .resizeAspect
        playerLayer.backgroundColor = UIColor.black.cgColor
        vlcPlayView.layer.addSublayer(playerLayer)
        
        // Initialize AVPictureInPictureController
        if AVPictureInPictureController.isPictureInPictureSupported() {
            pipController = AVPictureInPictureController(playerLayer: playerLayer!)
            pipController?.delegate = self
        } else {
            print("PiP is not supported on this device.")
        }
        
        player?.play()
        
        // Video running time is saved only when user leaves mid-playback (see viewWillDisappear), not every second.
        
        // Watch Later Logic
        let videoId = selectedVideo?.videoID ?? 0
        let watchLaterList = getSavedWatchLaterVideos()
        
        if watchLaterList.contains(videoId) {
            watchLaterContView.backgroundColor = .white
            watchLaterLbl.textColor = UIColor(named: "grayColorBg")
            watchLaterImg.image = UIImage(named: "watchLaterIconGrey")
        } else {
            watchLaterContView.backgroundColor = UIColor(named: "grayColorBg")
            watchLaterLbl.textColor = .white
            watchLaterImg.image = UIImage(named: "watchLaterIcon")
        }
        
        // Update Video Info
        likeImg.image = UIImage(named: selectedVideo?.islike == 1 ? "likedIcon" : "Unliked")
        disLikeImg.image = UIImage(named: selectedVideo?.isdislike == 1 ? "dislikeIcon" : "UnDislikeIcon")
        likesLbl.text = formatNumbers(selectedVideo?.likes ?? 0)
        dislikesLbl.text = formatNumbers(selectedVideo?.dislikes ?? 0)
        profileImgCont.layer.cornerRadius = profileImgCont.bounds.height / 2
        profileImg.layer.cornerRadius = profileImg.frame.height / 2
        commentsSectionLbl.text = formatNumbers(selectedVideo?.commentsCount ?? 0)
        videoTitle.text = selectedVideo?.title
        subscriberCount.text = "\(formatNumbers(selectedVideo?.subscribersCount ?? 0)) Followers"
        videoInfo.text = "\(selectedVideo?.formattedViews ?? "0") • \(self.timeAgo(from: selectedVideo?.time ?? 0))"
        if let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int, userId == selectedVideo?.userID {
            followContView.isHidden = true
        } else {
            followContView.isHidden = false
        }
        
        // Set Thumbnail & Profile Image
        // Use safe image loading with memory-efficient downsampling
        if let imageUrl = URL(string: selectedVideo?.thumbnail ?? "") {
            videoThumbnail.setSafeThumbnail(from: imageUrl)
        }
        if let avatarUrl = URL(string: selectedVideo?.avatar ?? "") {
            profileImg.setSafeAvatar(from: avatarUrl)
            commentsProfileImg.setSafeAvatar(from: avatarUrl)
        }
        
        userNameLbl.text = selectedVideo?.username ?? ""
        
        // Show or Hide Tags
        if let tags = selectedVideo?.tags, !tags.isEmpty {
            tagscontView.isHidden = false
            tagsLbl.text = tags
        } else {
            tagscontView.isHidden = true
            tagsLbl.text = ""
        }
        
        // Track video view after a short delay to ensure user is actually watching
        // This runs silently in the background without disturbing the UI
        if let videoID = selectedVideo?.videoID {
            // Delay view tracking by 3 seconds to ensure user is actually watching
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
                // Only track if video is still playing and user hasn't navigated away
                guard let self = self,
                      self.selectedVideo?.videoID == videoID else { return }
                
                // Check if player is ready (either isPlayerReady flag or player status)
                let playerIsReady = self.isPlayerReady || 
                                   (self.player?.currentItem?.status == .readyToPlay)
                
                if playerIsReady {
                    self.setView(videoId: videoID)
                } else {
                    // If player not ready yet, wait a bit more and try again
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                        guard let self = self,
                              self.selectedVideo?.videoID == videoID else { return }
                        // Try one more time - track view even if player status is uncertain
                        // This ensures views are tracked even if isPlayerReady flag has issues
                        self.setView(videoId: videoID)
                    }
                }
            }
        }
        self.updatefollowStatus()
    }
    
    func updatefollowStatus() {
        // Follow/Unfollow Status
        if let userID = selectedVideo?.userID {
            let subscribedProfiles = getSubscriptionList()
            
            if subscribedProfiles.contains(userID) {
                followLbl.text = "Following"
                followLbl.textColor = .black
                followContView.backgroundColor = .white
            } else {
                followLbl.text = "Follow"
                followLbl.textColor = .white
                followContView.backgroundColor = .clear
            }
        } else {
            followLbl.text = "Follow"
            followLbl.textColor = .white
            followContView.backgroundColor = .clear
        }
        
        // Comments Section
        if selectedVideo?.allowedComments == 1 {
            commentsSectionHeightConstraint.constant = 90
            commentsBtnOutlet.isUserInteractionEnabled = true
            commentsTopView.isHidden = false
            commentsMiddleView.isHidden = true
            commentsBottomView.isHidden = false
        } else {
            commentsSectionHeightConstraint.constant = 60
            commentsBtnOutlet.isUserInteractionEnabled = false
            commentsTopView.isHidden = true
            commentsMiddleView.isHidden = false
            commentsBottomView.isHidden = true
        }
    }
    
    func addGestureRecognizers() {
        
        self.seekFarwardBtn.addTarget(self, action: #selector(handleRightDoubleTap), for: .touchUpInside)
        self.seekBackwardBtn.addTarget(self, action: #selector(handleLeftDoubleTap), for: .touchUpInside)
        
        let leftTap = UITapGestureRecognizer(target: self, action: #selector(handleLeftDoubleTap))
        leftTap.numberOfTapsRequired = 2
        leftTap.numberOfTouchesRequired = 1
        
        let rightTap = UITapGestureRecognizer(target: self, action: #selector(handleRightDoubleTap))
        rightTap.numberOfTapsRequired = 2
        rightTap.numberOfTouchesRequired = 1
        playerLeftView.addGestureRecognizer(leftTap)
        playerRighttView.addGestureRecognizer(rightTap)
    }
    
    @objc func handleLeftDoubleTap() {
        seekBackward()
    }
    
    @objc func handleRightDoubleTap() {
        seekForward()
    }
    
    func seekForward() {
        guard let player = player else { return }
        let currentTime = player.currentTime() // Get current time
        let newTime = CMTimeAdd(currentTime, CMTimeMake(value: 10, timescale: 1)) // Add 10 seconds
        
        UIView.animate(withDuration: 0.3, animations: {
            self.vlcPlayView.alpha = 0.5 // Fade out the video player
        }) { _ in
            player.seek(to: newTime, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
                UIView.animate(withDuration: 0.3) {
                    self.vlcPlayView.alpha = 1.0 // Fade in the video player
                }
            }
        }
    }
    
    func seekBackward() {
        guard let player = player else { return }
        let currentTime = player.currentTime()
        let newTime = CMTimeSubtract(currentTime, CMTimeMake(value: 10, timescale: 1)) // Subtract 10 seconds
        
        let clampedTime = CMTimeMaximum(newTime, CMTime.zero) // Ensure time does not go below 0
        
        UIView.animate(withDuration: 0.3, animations: {
            self.vlcPlayView.alpha = 0.5 // Fade out the video player
        }) { _ in
            player.seek(to: clampedTime, toleranceBefore: .zero, toleranceAfter: .zero) { _ in
                UIView.animate(withDuration: 0.3) {
                    self.vlcPlayView.alpha = 1.0 // Fade in the video player
                }
            }
        }
    }
    
    @IBAction func seeMoreBtn(_ sender: UIButton) {
        print("See more button tapped.")
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SeeMoreViewController") as? SeeMoreViewController {
            vc.video = selectedVideo
            vc.visitProfileDelagate = self
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func followBtn(_ sender: UIButton) {
        print("Follow button clicked")
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .VideoPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        self.triggerHapticFeedback(type: .medium)
        
        if followLbl.text == "Follow" {
            followLbl.text = "Following"
            followLbl.textColor = .black
            followContView.backgroundColor = .white
        } else {
            followLbl.text = "Follow"
            followLbl.textColor = .white
            followContView.backgroundColor = .clear
        }
        
        // Provide user feedback with animation
        animateFollowView(label: followLbl)
        
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        //call api for setting follow/unfollow
        FollowAPI(sender: sender)
    }
    
    @IBAction func likeBtnAction(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .VideoPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        print("Like button tapped")
        guard let selectedVideoID = selectedVideo?.videoID else {
            print("No video selected.")
            return
        }
        
        sender.isUserInteractionEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now()+2) {
            sender.isUserInteractionEnabled = true
        }
        
        let isLiked = ((selectedVideo?.islike ?? 0) == 0) // Toggle the like status
        let updatedLikeCount = isLiked ? (selectedVideo?.likes ?? 0) + 1 : (selectedVideo?.likes ?? 0) - 1
        
        // Update the model
        selectedVideo?.islike = isLiked ? 1 : 0
        selectedVideo?.likes = updatedLikeCount
        
        // Update the cell directly
        let likeImageName = isLiked ? "likedIcon" : "UnLiked"
        likeImg.image = UIImage(named: likeImageName)
        likesLbl.text = "\(updatedLikeCount)"
        
        // Optionally, send the like/dislike update to the server
        sendLikeStatusToServer(reelID: selectedVideoID, isLiked: true)
    }
    
    @IBAction func dislikeBtnAct(_ sender: UIButton) {
        print("Dislike button tapped")
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .VideoPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        guard let selectedVideoID = selectedVideo?.videoID else {
            print("No video selected.")
            return
        }
        
        sender.isUserInteractionEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now()+2) {
            sender.isUserInteractionEnabled = true
        }
        
        let isDisliked = (selectedVideo?.isdislike ?? 0 == 0)// Toggle the like status
        let updatedDislikeCount = isDisliked ? (selectedVideo?.dislikes ?? 0) + 1 : (selectedVideo?.dislikes ?? 0) - 1
        
        // Update the model
        selectedVideo?.isdislike = isDisliked ? 1 : 0
        selectedVideo?.dislikes = updatedDislikeCount
        
        // Update the cell directly
        let likeImageName = isDisliked ? "dislikeIcon" : "UnDislikeIcon"
        disLikeImg.image = UIImage(named: likeImageName)
        dislikesLbl.text = "\(updatedDislikeCount)"
        
        // Optionally, send the like/dislike update to the server
        sendLikeStatusToServer(reelID: selectedVideoID, isLiked: false)
    }
    
    func updateLikeDislikeState(isLiked: Bool, isLike: Int, dislike: Int) {
        // Update your UI based on the new like/dislike state
        // Example: update a model or reload a specific table/collection view cell
        print("Updated: isLike = \(isLike), dislike = \(dislike)")
    }
    
    func revertLikeState() {
        
        // Revert like status in the data model
        if selectedVideo?.islike == 0 {selectedVideo?.islike = 1} else {selectedVideo?.islike = 0}
        if selectedVideo?.likes != nil {
            selectedVideo?.likes! += selectedVideo?.islike != 0 ? 1 : -1
        }
        
        // Update the UI
        let likeImageName = selectedVideo?.islike == 1 ? "likedIcon" : "UnLiked"
        likeImg.image = UIImage(named: likeImageName)
        likesLbl.text = "\(selectedVideo?.likes ?? 0)"
    }
    
    @IBAction func playPauseButtonTapped(_ sender: UIButton) {
        guard let player = player, let duration = player.currentItem?.duration, duration.isValid, duration.isNumeric else { return }
        
        if isPlaying {
            player.pause()
            playPauseIcon.image = UIImage(named: "PlayIcon")
        } else {
            let currentTime = player.currentTime()
            if CMTimeCompare(currentTime, duration) >= 0 {
                // If video has ended, restart from beginning
                player.seek(to: .zero) { [weak self] _ in
                    self?.player?.play()
                }
            } else {
                // Resume from where it was paused
                player.play()
            }
            playPauseIcon.image = UIImage(named: "pauseIcon")
        }
        isPlaying.toggle()
    }
    
    @IBAction func shareBtnAction(_ sender: UIButton) {
        // Ensure the video URL is valid
        let video = selectedVideo
        let urlString = "https://qabeelah.com/v/\(video?.videoKey ?? "")"
        guard let videoURL = URL(string: urlString) else { return }
        let activityViewController = UIActivityViewController(activityItems: [videoURL], applicationActivities: nil)
        activityViewController.popoverPresentationController?.sourceView = self.view // for iPad support
        self.present(activityViewController, animated: true, completion: nil)
    }
    
    @IBAction func fullScreenButtonTapped(_ sender: UIButton) {
        if isFullScreen {
            exitFullScreen()
            seeMoreArrowDownImg.isHidden = false
        } else {
            enterFullScreen()
            seeMoreArrowDownImg.isHidden = true
        }
    }
    
    @IBAction func reportThisVideoBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ReportVC") as? ReportVC {
            //self.navigationController?.pushViewController(vc, animated: true)
            vc.videoID = selectedVideo?.videoID ?? 0
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func AddToWatchList(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .VideoPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        guard let videoId = self.selectedVideo?.videoID else {return}
        var watchLaterList = getSavedWatchLaterVideos()
        
        self.triggerHapticFeedback(type: .medium)
        
        let action: String
        if watchLaterList.contains(videoId) {
            watchLaterContView.backgroundColor = .white
            watchLaterLbl.textColor = UIColor(named: "grayColorBg")
            watchLaterImg.image = UIImage(named: "watchLaterIconGrey")
            action = "0"
            watchLaterList.removeAll { $0 == videoId }
        } else {
            watchLaterContView.backgroundColor = UIColor(named: "grayColorBg")
            watchLaterLbl.textColor = .white
            watchLaterImg.image = UIImage(named: "watchLaterIcon")
            action = "1"
            watchLaterList.append(videoId)
        }
        
        // Update local storage first
        UserDefaults.standard.set(watchLaterList, forKey: "WatchLaterList")
        UserDefaults.standard.synchronize()
        
        self.setWatchLaterVideo(videoId: videoId, action: action)
    }
    
    func updateWatchLaterUI() {
        let savedWatchLaterVideos = getSavedWatchLaterVideos()
        let isWatchLater = savedWatchLaterVideos.contains(self.selectedVideo?.videoID ?? 0)
        
        if isWatchLater {
            watchLaterContView.backgroundColor = .white
            watchLaterLbl.textColor = UIColor(named: "grayColorBg")
            watchLaterImg.image = UIImage(named: "watchLaterIconGrey")
        } else {
            watchLaterContView.backgroundColor = UIColor(named: "grayColorBg")
            watchLaterLbl.textColor = .white
            watchLaterImg.image = UIImage(named: "watchLaterIcon")
        }
    }
    
    @IBAction func showProfileBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
//            vc.phoneNumber = selectedVideo?.phone ?? 0
            vc.otherUserID = selectedVideo?.userID ?? 0
            vc.isOtherProfile = true
            vc.followDelegate = self
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func playNowTapped(_ sender: UIButton) {
        countdownTimer?.invalidate()
        countdownTimer = nil
        playNextVideo()
    }
    
    @IBAction func closeTapped(_ sender: UIButton) {
        countdownTimer?.invalidate()
        countdownTimer = nil
        playNextVideoContV.isHidden = true
    }
    
    @objc func updateProgressBar() {
        guard let player = player, let playerItem = player.currentItem else { return }
        
        let duration = CMTimeGetSeconds(playerItem.duration)
        let currentTime = CMTimeGetSeconds(player.currentTime())
        
        guard duration.isFinite else { return } // Prevent crash due to NaN
        
        let progress = min(Float(currentTime / duration), 1.0)
        
        currentVideoTime.text = formatTime(seconds: Int(currentTime))
        totalVideoDuration.text = formatTime(seconds: Int(duration))
        
        progressBar.setProgress(progress, animated: true)
        videoSlider.value = progress
        isPlaying = true
    }
    
    deinit {
        pipSilenceIfNotActivatedWorkItem?.cancel()
        pipSilenceIfNotActivatedWorkItem = nil
        
        hideControlsTimer?.invalidate()
        bufferingTimer?.invalidate()
        playbackTimer?.invalidate()

        if let pip = pipController, pip.isPictureInPictureActive {
            pip.stopPictureInPicture()
        }
        stopAndReleasePlayerForExit()
        removeAVPlayerObservers()
        NotificationCenter.default.removeObserver(self)
    }
    
    override var prefersStatusBarHidden: Bool {
        return isFullScreen
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        
        if isFullScreen {
            exitFullScreen()
        } else {
            self.navigationController?.popViewController(animated: false)
        }
    }
    
    private func stopAndReleasePlayerForExit() {
        hideControlsTimer?.invalidate()
        bufferingTimer?.invalidate()
        countdownTimer?.invalidate()
        playbackTimer?.invalidate()
        
        removeAVPlayerObservers()
        
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        
        isPlayerReady = false
        isPlaying = false
        playPauseIcon.image = UIImage(named: "PlayIcon")
    }
    
    @IBAction func commentsBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "CommentsVC") as? CommentsVC {
            vc.currentVideoId = selectedVideo?.videoID ?? 0
            vc.commentsDelegate = self
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    @objc func goToProfileBtnTapped(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
//            vc.phoneNumber = self.relatedVideos[sender.tag].phone ?? 0
            vc.otherUserID = self.relatedVideos[sender.tag].userID ?? 0
            vc.isOtherProfile = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}

extension VideoPlayerViewController: SeeMoreDelegate {
    
    func didTapGoTOProfile(video: Video) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
//            vc.phoneNumber = video.phone ?? 0
            vc.otherUserID = video.userID ?? 0
            vc.isOtherProfile = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func didfollow() {
        if let userID = selectedVideo?.userID {
            // Retrieve the subscription list from UserDefaults
            let subscribedProfiles = getSubscriptionList()
            
            // Check if the user is in the subscription list
            if subscribedProfiles.contains(userID) {
                followLbl.text = "Following" // User is subscribed
                followLbl.textColor = .black
                followContView.backgroundColor = .white
            } else {
                followLbl.text = "Follow" // User is not subscribed
                followLbl.textColor = .white
                followContView.backgroundColor = .clear
            }
        } else {
            followLbl.text = "Follow" // Default fallback if userID is nil
            followLbl.textColor = .white
            followContView.backgroundColor = .clear
        }
    }
}

extension VideoPlayerViewController: UIGestureRecognizerDelegate {
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}

extension VideoPlayerViewController: LoginSignUpControllerDelegate {
    func didPopFromLoginVC() {
        print("Back from LoginSignUpVC")
    }
}

extension VideoPlayerViewController: ProfileFollowDelegate {
    
    func didUpdateFollowStatus(for userID: Int, isFollowing: Bool) {
        
        if isFollowing {
            if selectedVideo?.userID == userID {
                followLbl.text = "Following"
                followLbl.textColor = .black
                followContView.backgroundColor = .white
            }
        } else {
            followLbl.text = "Follow"
            followLbl.textColor = .white
            followContView.backgroundColor = .clear
        }
    }
}

extension VideoPlayerViewController: CommentsVCDelegate {
    func didSentComment(commentCount: Int, videoID: Int) {
        self.commentsSectionLbl.text = self.formatNumbers(commentCount)
    }
}

