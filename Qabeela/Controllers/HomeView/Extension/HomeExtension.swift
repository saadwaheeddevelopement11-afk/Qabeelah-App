//
//  HomeExtension.swift
//  Qabeela
//
//  Created by macbook pro on 11/03/2025.
//

import UIKit
import SkeletonView

extension HomeViewController {
    
    func setup() {
        
        SkeletonAppearance.default.tintColor = .darkClouds
        
        refreshControl.tintColor = .white
        
        videosTblView.delegate = self
        videosTblView.dataSource = self
        
        // Hide scroll indicators
        videosTblView.showsVerticalScrollIndicator = false
        videosTblView.showsHorizontalScrollIndicator = false
        
        let nib = UINib(nibName: "HomeVideosCell", bundle: .main)
        videosTblView.register(nib, forCellReuseIdentifier: "HomeVideosCell")
        videosTblView.register(UINib(nibName: "CustomTableViewCellForReels", bundle: .main), forCellReuseIdentifier: "CustomTableViewCellForReels")
        videosTblView.register(ContinueWatchingTableViewCell.self, forCellReuseIdentifier: ContinueWatchingTableViewCell.reuseIdentifier)
        
        //controller to refresh data
        refreshControl.addTarget(self, action: #selector(self.refresh(_:)), for: .valueChanged)
        videosTblView.addSubview(refreshControl)
        
        let cell = CustomTableViewCellForReels()
        cell.delegate = self
    }
    
    func addBadge(to button: UIButton, count: Int) {
        // Remove existing badge (if any)
        button.subviews.forEach { if $0.tag == 99 { $0.removeFromSuperview() }}
        
        // Hide badge if count is 0
        guard count > 0 else { return }
        
        // Create badge label
        let badgeLabel = UILabel()
        badgeLabel.tag = 99
        badgeLabel.text = count > 99 ? "99+" : "\(count)"
        badgeLabel.textColor = .white
        badgeLabel.backgroundColor = .red
        badgeLabel.textAlignment = .center
        badgeLabel.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        badgeLabel.clipsToBounds = true
        
        // Set badge size
        let badgeSize: CGFloat = count < 99 ? 20 : 25
        badgeLabel.layer.cornerRadius = badgeSize / 2
        if badgeSize > 20 {
            badgeLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        }
        badgeLabel.frame = CGRect(x: button.frame.width - 25, y: -2, width: badgeSize, height: badgeSize)
        
        // Add badge to button
        button.addSubview(badgeLabel)
    }
}

extension HomeViewController: ReelSelectionDelegate {
    
    func didSelectReel(_ reel: [Reel], selectedIndex: IndexPath) {
        var updatedReels = reel
        
        // Move the selected reel to the first position
        let selectedReel = updatedReels.remove(at: selectedIndex.item)
        updatedReels.insert(selectedReel, at: 0)
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
            vc.reels = updatedReels
            vc.playReelID = selectedReel.videoID  // Now first in the array
            vc.currentPlayingIndex = IndexPath(item: 0, section: 0)  // Update index since it's now first
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}

extension HomeViewController: ContinueWatchingTableViewCellDelegate {
    
    func continueWatchingCell(_ cell: ContinueWatchingTableViewCell, didSelect item: ContinueWatchingItem) {
        openContinueWatchingItem(item)
    }
    
    func continueWatchingCellDidTapSeeAll(_ cell: ContinueWatchingTableViewCell) {
        guard let vc = storyboard?.instantiateViewController(withIdentifier: "WatchHistoryViewController") as? WatchHistoryViewController else { return }
        navigationController?.pushViewController(vc, animated: true)
    }
    
    private func openContinueWatchingItem(_ item: ContinueWatchingItem) {
        Loader.shared.showLoader(on: view)
        let apiUrl = Constants().kBaseURL + "/videos?video_id=\(item.videoID)"
        
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            guard let self else { return }
            Loader.shared.hideLoader()
            let fetchedVideos = self.parseJSON(data: response)
            if let selectedVideo = fetchedVideos.first {
                DispatchQueue.main.async {
                    self.pushVideoPlayer(with: selectedVideo, resumeFrom: item.watchedDuration)
                }
            } else {
                DispatchQueue.main.async {
                    let fallbackVideo = self.buildVideo(from: item)
                    self.pushVideoPlayer(with: fallbackVideo, resumeFrom: item.watchedDuration)
                }
            }
        }
    }
    
    private func pushVideoPlayer(with video: Video, resumeFrom duration: Double) {
        guard let vc = storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController else { return }
        var videoToPlay = video
        videoToPlay.watchedDuration = duration
        vc.selectedVideo = videoToPlay
        navigationController?.pushViewController(vc, animated: true)
        
        guard let storedVC = storedPlayerVC else { return }
        if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
            pipController.stopPictureInPicture()
        }
    }
    
    private func buildVideo(from item: ContinueWatchingItem) -> Video {
        var video = Video()
        video.videoID = item.videoID
        video.userID = item.userID
        video.title = item.title
        video.thumbnail = item.thumbnailURL
        video.videoLocation = item.videoLocation
        video.duration = item.duration
        video.username = item.username
        video.avatar = item.avatarURL
        video.watchedDuration = item.watchedDuration
        return video
    }
}
