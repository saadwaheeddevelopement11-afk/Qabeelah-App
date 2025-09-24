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
    }
    
    // Prepare the player with the provided video URL
    func configureCell(with reel: Reel) {
        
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
        descriptionLbl.text = reel.description
        viewsLbl.text = Int(formatNumbers(reel.views ?? 0)) == 1 ? "\(formatNumbers(reel.views ?? 0)) View" : "\(formatNumbers(reel.views ?? 0)) Views"
        userNameLbl.text = reel.username
        likesCountLbl.text = "\(reel.likes)"
        disLikesCountLbl.text = "\(reel.dislikes)"
        commentsCountLbl.text = "\(reel.commentsCount ?? 0)"
        userProfileImg.sd_setImage(with: URL(string: "https://reels.ideationtec.live/\(reel.avatar ?? "")"), placeholderImage: UIImage(named: "profilePlaceholder"))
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

    
//    private func configureScrubber() {
//        // Hide thumb by default
//        scrubberSlider.thumbTintColor = .clear
//        let thumbImage = UIImage(named: "Ellipse 19")?.withRenderingMode(.alwaysTemplate)
//        scrubberSlider.setThumbImage(thumbImage, for: .normal)
//        scrubberSlider.minimumTrackTintColor = .clear
//        scrubberSlider.maximumTrackTintColor = .clear
//        scrubberSlider.tintColor = .clear
//        
//        scrubberSlider.addTarget(self, action: #selector(sliderBeganTracking), for: .touchDown)
//        scrubberSlider.addTarget(self, action: #selector(sliderEndedTracking), for: [.touchUpInside, .touchUpOutside])
//        scrubberSlider.addTarget(self, action: #selector(sliderValueChanged), for: .valueChanged)
//    }
//    
//    @objc private func sliderBeganTracking() {
//        isScrubbing = true
//        scrubberSlider.tintColor = .white
//        mediaPlayer?.pause()
//    }
//    
//    @objc private func sliderEndedTracking() {
//        isScrubbing = false
//        isSeeking = true
//        
//        guard let player = mediaPlayer?.playerController.player else { return }
//        let duration = CMTimeGetSeconds(player.currentItem?.duration ?? CMTime.zero)
//        let targetTime = Double(scrubberSlider.value) * duration
//        
//        player.seek(to: CMTime(seconds: targetTime, preferredTimescale: 1000)) { [weak self] _ in
//            DispatchQueue.main.async {
//                self?.isSeeking = false
//                self?.scrubberSlider.tintColor = .clear
//                self?.mediaPlayer?.play()
//            }
//        }
//    }
//
//    @objc private func sliderValueChanged() {
//        // Update progress bar to match slider position during scrubbing
//        videoProgressBar.progress = scrubberSlider.value
//    }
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
        }
    }
    
    func videoPlayerView(_ videoPlayerView: AGVideoPlayerView, didUpdateProgress progress: Float) {
        guard !isSeeking else { return }
        
        DispatchQueue.main.async {
            if !self.isScrubbing {
                self.scrubberSlider.setValue(progress, animated: false) // No animation for smooth transition
                self.videoProgressBar.setProgress(progress, animated: true)
            }
        }
    }
    
    func videoPlayerViewIsBuffering(_ videoPlayerView: AGVideoPlayerView, isBuffering: Bool) {
        if isBuffering {
            Loader.shared.showLoader(on: self.mediaPlayer, lottieFileName: "bufferingAnimation")
        } else {
            Loader.shared.hideLoader()
        }
    }
    
    func saveReelWatchHistoryDuration(reel: Reel, duration: Double) {
        let realm = try! Realm()

        if let existingReel = realm.object(ofType: VideoHistoryObject.self, forPrimaryKey: reel.videoID) {
            // Update watched duration if already exists
            try! realm.write {
                existingReel.watchedDuration = duration
                existingReel.date = Date()
            }
        } else {
            // Create and save new reel history object
            let reelObject = VideoHistoryObject()
            reelObject.videoID = reel.videoID // Assuming Reel model has reelID
            reelObject.title = reel.title
            reelObject.userID = reel.userID
            reelObject.username = reel.username
            reelObject.thumbnail = reel.thumbnail
            reelObject.videoLocation = reel.videoLocation
            reelObject.duration = reel.duration
            reelObject.watchedDuration = duration
            reelObject.avatar = reel.avatar
            reelObject.videoType = 0 // 0 indicates it's a reel, 1 would be for video

            try! realm.write {
                realm.add(reelObject)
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
