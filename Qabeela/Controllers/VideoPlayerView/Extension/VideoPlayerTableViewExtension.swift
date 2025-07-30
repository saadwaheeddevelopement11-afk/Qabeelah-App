//
//  VideoPlayerTableViewExtension.swift
//  Qabeela
//
//  Created by macbook pro on 27/11/2024.
//

import UIKit

extension VideoPlayerViewController: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return relatedVideos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell", for: indexPath) as? HomeVideosCell else {return UITableViewCell()}
        let video = relatedVideos[indexPath.row]
        cell.videoNameLbl.text = video.title
        cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
        cell.videoDuration.text = formatDuration(video.duration ?? "")
        // Use SDWebImage to load and cache the image
        let imageUrl = URL(string: "\(video.thumbnail ?? "")")
        cell.videoThumbnail?.sd_setImage(with: imageUrl, completed: nil)
        let avatarUrl = URL(string: "\(video.avatar ?? "")")
        cell.profileImg?.sd_setImage(with: avatarUrl, placeholderImage: UIImage(named: "profilePlaceholder"), completed: nil)
        cell.nameLbl.text = video.username ?? ""
        
        cell.profileBtnTapped.tag = indexPath.item
        cell.profileBtnTapped.addTarget(self, action: #selector(goToProfileBtnTapped(_:)), for: .touchUpInside)
        
        // Show progress and "Continue watching" label if watchedDuration > 0
        if let watchedDuration = video.watchedDuration, watchedDuration > 0 {
            cell.watchedProgressView.isHidden = false
            cell.continueWatchingLbl.isHidden = false
            cell.watchedProgressContView.isHidden = false
            
            // Set progress on the progress view
            let totalDuration = convertToSeconds(video.duration ?? "") //Double(video.duration ?? "")
            let progress = watchedDuration / (totalDuration ?? 0.0)
            cell.watchedProgressView.progress = Float(progress)
            
            // Set "Continue watching" label text
            let formattedTime = formatTime(seconds: Int(watchedDuration)) // Format watched duration to "00:00"
            cell.continueWatchingLbl.text = "Continue watching from \(formattedTime)"
        } else {
            // Hide progress view and label if no watched duration
            cell.watchedProgressView.isHidden = true
            cell.continueWatchingLbl.isHidden = true
            cell.watchedProgressContView.isHidden = true
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("Selected Index: \(indexPath.row)")
        selectedVideo = relatedVideos[indexPath.row]
        countdownTimer?.invalidate()
        countdownTimer = nil
        playNextVideoContV.isHidden = true
        
        self.startStreaming()
        self.getRelatedVideos(videoId: selectedVideo?.videoID ?? 0)
        
        guard let storedVC = storedPlayerVC else {
            self.pipController?.stopPictureInPicture()
            return
        }
        
        // Stop PiP before restoring
        if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
            pipController.stopPictureInPicture()
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let screenHeight = self.view.bounds.height
        print("screen Height: \(screenHeight)")
        let cellHeight = (screenHeight/100) * 37
        return cellHeight
    }
    
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        return headerView
    }
    
    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        var height = 200
        if selectedVideo?.allowedComments != 1 {
            height -= 30
        }
        return CGFloat(height)
    }
}
