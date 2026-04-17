//
//  ReelsPlayerCollectionViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 04/09/2024.
//

import UIKit
import AVFoundation
import RealmSwift

class ReelsPlayerCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var descriptionLbl: UILabel!
    @IBOutlet weak var viewsLbl: UILabel!
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var mediaPlayer: AGVideoPlayerView!
    @IBOutlet weak var videoProgressBar: UIProgressView!
    @IBOutlet weak var likeBtn: UIButton!
    @IBOutlet weak var disLikeBtn: UIButton!
    @IBOutlet weak var commentsBtn: UIButton!
    @IBOutlet weak var shareBtn: UIButton!
    @IBOutlet weak var followBtn: UIButton!
    @IBOutlet weak var openOtherProfileBtn: UIButton!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var verifyImg: UIImageView!
    @IBOutlet weak var likesCountLbl: UILabel!
    @IBOutlet weak var disLikesCountLbl: UILabel!
    @IBOutlet weak var commentsCountLbl: UILabel!
    @IBOutlet weak var threeDotsBtn: UIButton!
    @IBOutlet weak var backBtn: UIButton!
    @IBOutlet weak var backbtnContView: UIView!
    
    @IBOutlet weak var profileContView: UIView!
    @IBOutlet weak var titleContView: UILabel!
    @IBOutlet weak var viewsContView: UIView!
    @IBOutlet weak var likesContView: UIView!
    @IBOutlet weak var commentsContView: UIView!
    @IBOutlet weak var shareContView: UIView!
    @IBOutlet weak var dotsContView: UIView!
    @IBOutlet weak var followContView: UIView!
    
    @IBOutlet weak var likeHeartImg: UIImageView!
    @IBOutlet weak var disLikeImg: UIImageView!
    @IBOutlet weak var userProfileImg: UIImageView!
    @IBOutlet weak var playPauseIcon: UIImageView!
    @IBOutlet weak var followLbl: UILabel!
    
    @IBOutlet weak var scrubberSlider: UISlider! // Add this new IBOutlet

    private var isScrubbing = false
    private var isSeeking = false
    
    // Add this property to store tap handler
    private var urlTapHandler: ((URL) -> Void)?
    
    // Track reel view
    private var currentReelId: Int?
    private var watchStartTime: Date?
    private var viewTrackingTimer: Timer?
    private var hasTrackedView = false
    
    override func awakeFromNib() {
        super.awakeFromNib()
        
        userNameLbl.font = UIFont(name: "Lexend-Bold", size: 13)
        titleLbl.font = UIFont(name: "Lexend-Regular", size: 12)
        descriptionLbl.font = UIFont(name: "Lexend-Regular", size: 12)
        viewsLbl.font = UIFont(name: "Roboto-Medium", size: 12)
        
        // Disable user interaction
        playPauseIcon.isUserInteractionEnabled = false
        
        configureScrubber()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        
        scrubberSlider.value = 0
        videoProgressBar.progress = 0
        let thumbImage = UIImage(named: "Ellipse 19")?.withRenderingMode(.alwaysTemplate)
        scrubberSlider.setThumbImage(thumbImage, for: .normal)
        scrubberSlider.tintColor = .clear
        isScrubbing = false
        isSeeking = false
        
        // Reset view tracking
        viewTrackingTimer?.invalidate()
        viewTrackingTimer = nil
        currentReelId = nil
        watchStartTime = nil
        hasTrackedView = false
    }
    
    // Prepare the player with the provided video URL
    func configureCell(with reel: Reel) {
        
        // Reset view tracking for new reel
        viewTrackingTimer?.invalidate()
        viewTrackingTimer = nil
        currentReelId = reel.videoID
        watchStartTime = nil
        hasTrackedView = false
        
        if let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int, userId == reel.userID {
            followContView.isHidden = true
        } else {
            followContView.isHidden = false
        }
        
        followContView.layer.borderWidth = 1
        followContView.layer.borderColor = UIColor.white.cgColor
        playPauseIcon.isHidden = true
        playPauseIcon.layer.opacity = 0.8
        videoProgressBar.progress = 0
        mediaPlayer?.delegate = self
        titleLbl.text = reel.title
        //descriptionLbl.text = reel.description
        if let description = reel.description, !description.isEmpty {
            configureDescriptionWithLinks(description) { [weak self] url in
                self?.handleURLTap(url)
            }
        } else {
            descriptionLbl.text = ""
            descriptionLbl.isUserInteractionEnabled = false
        }
        viewsLbl.text = Int(formatNumbers(reel.views ?? 0)) == 1 ? "\(formatNumbers(reel.views ?? 0)) View" : "\(formatNumbers(reel.views ?? 0)) Views"
        userNameLbl.text = reel.username
        likesCountLbl.text = "\(reel.likes)"
        disLikesCountLbl.text = "\(reel.dislikes)"
        commentsCountLbl.text = "\(reel.commentsCount ?? 0)"
        userProfileImg.sd_setImage(with: URL(string: reel.avatar ?? ""), placeholderImage: UIImage(named: "profilePlaceholder"))
        if let userID = reel.userID {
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
    
    // Handle URL tap
    private func handleURLTap(_ url: URL) {
        // Find parent view controller to present the web view
        if let parentVC = findParentViewController() {
            // Open in Safari or in-app web view
            if UIApplication.shared.canOpenURL(url) {
                // Option 1: Open in Safari
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
                
                // Option 2: Or open in an in-app web view controller
                // let webVC = WebViewController()
                // webVC.url = url
                // parentVC.present(webVC, animated: true)
            }
        }
    }
    
    /// Retrieves the subscription list from UserDefaults
    func getSubscriptionList() -> [Int] {
        return UserDefaults.standard.array(forKey: Constants().kSubscriptionList) as? [Int] ?? []
    }
    
    func formatNumbers(_ num: Int) -> String {
        switch num {
        case 1_000_000_000...:
            return String(format: "%.1fB", Double(num) / 1_000_000_000)
        case 1_000_000...:
            return String(format: "%.1fM", Double(num) / 1_000_000)
        case 1_000...:
            return String(format: "%.1fK", Double(num) / 1_000)
        default:
            return "\(num)"
        }
    }
    
    // MARK: Slider Handlers
    private func configureScrubber() {
        // Hide thumb by default
        scrubberSlider.thumbTintColor = .clear
        let thumbImage = UIImage(named: "Ellipse 19")?.withRenderingMode(.alwaysTemplate)
        scrubberSlider.setThumbImage(thumbImage, for: .normal)
        scrubberSlider.minimumTrackTintColor = .clear
        scrubberSlider.maximumTrackTintColor = .clear
        scrubberSlider.tintColor = .clear
        
        scrubberSlider.addTarget(self, action: #selector(sliderBeganTracking), for: .touchDown)
        scrubberSlider.addTarget(self, action: #selector(sliderEndedTracking), for: [.touchUpInside, .touchUpOutside])
        scrubberSlider.addTarget(self, action: #selector(sliderValueChanged), for: .valueChanged)
        
        // 👇 Add tap gesture for track tapping
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(scrubberTapped(_:)))
        scrubberSlider.addGestureRecognizer(tapGesture)
    }

    @objc private func sliderBeganTracking() {
        isScrubbing = true
        scrubberSlider.tintColor = .white
        mediaPlayer?.pause()
    }

    @objc private func sliderEndedTracking() {
        isScrubbing = false
        seekToCurrentSliderValue()
    }

    @objc private func sliderValueChanged() {
        // Update progress bar during scrubbing
        videoProgressBar.progress = scrubberSlider.value
    }

    @objc private func scrubberTapped(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: scrubberSlider)
        let percentage = Float(location.x / scrubberSlider.bounds.width)
        let value = max(0, min(1, percentage)) // clamp between 0...1
        scrubberSlider.setValue(value, animated: true)
        
        // 👇 Immediately update progress bar
        videoProgressBar.progress = value
        
        seekToCurrentSliderValue()
    }

    private func seekToCurrentSliderValue() {
        guard let player = mediaPlayer?.playerController.player else { return }
        let duration = CMTimeGetSeconds(player.currentItem?.duration ?? .zero)
        let targetTime = Double(scrubberSlider.value) * duration
        
        isSeeking = true
        player.seek(to: CMTime(seconds: targetTime, preferredTimescale: 1000)) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isSeeking = false
                self.scrubberSlider.tintColor = .clear
                self.videoProgressBar.progress = self.scrubberSlider.value // 👈 keep them in sync
                self.mediaPlayer?.play()
            }
        }
    }
}

extension ReelsPlayerCollectionViewCell: AGVideoPlayerViewDelegate {
    
    func videoPlayerViewDidResume(_ videoPlayerView: AGVideoPlayerView) {
        playPauseIcon.isHidden = true
    }
    
    func videoPlayerViewDidPause(_ videoPlayerView: AGVideoPlayerView) {
        playPauseIcon.isHidden = false
    }
    
    func videoPlayerViewDidPlay(_ videoPlayerView: AGVideoPlayerView, reel: Reel?) {
        playPauseIcon.isHidden = true
        if let reel = reel {
            self.saveReelWatchHistoryDuration(reel: reel, duration: 0.0)
            
            // Start tracking watch time for view tracking
            if let reelId = reel.videoID, reelId == currentReelId, !hasTrackedView {
                watchStartTime = Date()
                startViewTrackingTimer(for: reelId)
            }
        }
    }
    
    func videoPlayerView(_ videoPlayerView: AGVideoPlayerView, didUpdateProgress progress: Float) {
        guard !isSeeking else { return }
        
        DispatchQueue.main.async {
            if !self.isScrubbing {
                self.scrubberSlider.setValue(progress, animated: false) // No animation for smooth transition
                if progress == 0.0 {
                    print("Progress is 0.0")
                    self.videoProgressBar.setProgress(progress, animated: false)
                } else {
                    self.videoProgressBar.setProgress(progress, animated: true)
                    print("Progress is not 0.0")
                }
                
                // Track watch time for view tracking
                if let reelId = self.currentReelId, let startTime = self.watchStartTime, !self.hasTrackedView {
                    let watchTime = Date().timeIntervalSince(startTime)
                    ViewTracker.shared.recordReelWatchTime(reelId: reelId, watchTime: watchTime)
                    
                    // If watched for at least 1 second, track the view
                    if watchTime >= 1.0 {
                        self.trackReelView(reelId: reelId)
                    }
                }
            }
        }
    }
    
    // MARK: - View Tracking
    private func startViewTrackingTimer(for reelId: Int) {
        // Invalidate any existing timer
        viewTrackingTimer?.invalidate()
        
        // Set a timer to check after 1 second
        viewTrackingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
            guard let self = self, let startTime = self.watchStartTime else { return }
            let watchTime = Date().timeIntervalSince(startTime)
            if watchTime >= 1.0 && !self.hasTrackedView {
                self.trackReelView(reelId: reelId)
            }
        }
    }
    
    private func trackReelView(reelId: Int) {
        guard !hasTrackedView, reelId > 0 else { return }
        
        // Check if already viewed
        if ViewTracker.shared.hasReelBeenViewed(reelId: reelId) {
            hasTrackedView = true
            return
        }
        
        // Find parent view controller and call setViewForReel
        if let parentVC = self.findParentViewController() as? QabeelaBaseViewController {
            hasTrackedView = true
            parentVC.setViewForReel(reelId: reelId)
        }
    }
    
    private func findParentViewController() -> UIViewController? {
        var responder: UIResponder? = self
        while responder != nil {
            responder = responder?.next
            if let viewController = responder as? UIViewController {
                return viewController
            }
        }
        return nil
    }
    
    func videoPlayerViewIsBuffering(_ videoPlayerView: AGVideoPlayerView, isBuffering: Bool) {
        if isBuffering {
            Loader.shared.showLoader(on: self.mediaPlayer, lottieFileName: "bufferingAnimation")
        } else {
            Loader.shared.hideLoader()
        }
    }
    
    func saveReelWatchHistoryDuration(reel: Reel, duration: Double) {
        guard let reelID = reel.videoID else { return }
        
        // Save to server instead of Realm
        let playedSeconds = Int(duration)
        VideoHistoryService.shared.saveVideoTime(videoId: reelID, playedSeconds: playedSeconds) { success in
            if success {
                print("✅ Reel time saved to server: \(playedSeconds) seconds for reel ID: \(reelID)")
        } else {
                print("⚠️ Failed to save reel time to server")
            }
        }
    }
}

extension AVPlayer {
    func smoothSeek(to time: CMTime, completion: @escaping (Bool) -> Void) {
        seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
            // Small delay to ensure smooth transition
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                completion(true)
                self?.play()
            }
        }
    }
}

// MARK: - URL Detection & Handling
extension ReelsPlayerCollectionViewCell {
    
    func configureDescriptionWithLinks(_ text: String, tapHandler: @escaping (URL) -> Void) {
        self.urlTapHandler = tapHandler
        
        // Enable user interaction on the label
        descriptionLbl.isUserInteractionEnabled = true
        
        // Create attributed string
        let attributedString = NSMutableAttributedString(string: text)
        
        // Detect URLs in the text
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let matches = detector?.matches(in: text, options: [], range: NSRange(location: 0, length: text.utf16.count))
        
        // Apply link attributes to detected URLs
        matches?.forEach { match in
            guard let range = Range(match.range, in: text),
                  let url = match.url else { return }
            
            // Add link attribute
            attributedString.addAttribute(.link, value: url, range: match.range)
            
            // Optional: Add underline
            attributedString.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: match.range)
        }
        
        // Set text color and font
        attributedString.addAttribute(.foregroundColor, value: UIColor.white, range: NSRange(location: 0, length: attributedString.length))
        attributedString.addAttribute(.font, value: descriptionLbl.font ?? UIFont(name: "Lexend-Regular", size: 12)!, range: NSRange(location: 0, length: attributedString.length))
        
        descriptionLbl.attributedText = attributedString
        
        // Add tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleLabelTap(_:)))
        descriptionLbl.addGestureRecognizer(tapGesture)
    }
    
    @objc private func handleLabelTap(_ gesture: UITapGestureRecognizer) {
        guard let label = gesture.view as? UILabel else { return }
        
        // Get the location of the tap in the label
        let layoutManager = NSLayoutManager()
        let textContainer = NSTextContainer(size: label.bounds.size)
        let textStorage = NSTextStorage(attributedString: label.attributedText ?? NSAttributedString())
        
        layoutManager.addTextContainer(textContainer)
        textStorage.addLayoutManager(layoutManager)
        
        textContainer.lineFragmentPadding = 0
        textContainer.lineBreakMode = label.lineBreakMode
        textContainer.maximumNumberOfLines = label.numberOfLines
        
        let locationOfTouchInLabel = gesture.location(in: label)
        let textBoundingBox = layoutManager.usedRect(for: textContainer)
        let textContainerOffset = CGPoint(
            x: (label.bounds.size.width - textBoundingBox.size.width) * 0.5 - textBoundingBox.origin.x,
            y: (label.bounds.size.height - textBoundingBox.size.height) * 0.5 - textBoundingBox.origin.y
        )
        let locationOfTouchInTextContainer = CGPoint(
            x: locationOfTouchInLabel.x - textContainerOffset.x,
            y: locationOfTouchInLabel.y - textContainerOffset.y
        )
        
        let characterIndex = layoutManager.characterIndex(for: locationOfTouchInTextContainer, in: textContainer, fractionOfDistanceBetweenInsertionPoints: nil)
        
        // Check if the tapped character is part of a link
        if characterIndex < label.attributedText?.length ?? 0,
           let url = label.attributedText?.attribute(.link, at: characterIndex, effectiveRange: nil) as? URL {
            urlTapHandler?(url)
        }
    }
}
