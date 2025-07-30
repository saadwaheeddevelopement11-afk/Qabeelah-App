//
//  HomeTableViewDelegate.swift
//  Qabeela
//
//  Created by macbook pro on 07/07/2024.
//

import UIKit
import SkeletonView
import AVKit

extension HomeViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard videos.count != 0 else { if isLoadingVideos {return 3} else {return 0}}
        return videos.count + 1
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if indexPath.item == 1 {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomTableViewCellForReels") as? CustomTableViewCellForReels else {return UITableViewCell()}
            cell.isLoadingReels = self.isLoadingReels
            cell.configure(with: self.reels)
            cell.delegate = self
            return cell
        } else {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell") as? HomeVideosCell else {return UITableViewCell()}
            
            if isLoadingVideos == true {
                cell.videoInfoLbl.showSkeleton()
                cell.videoInfoLbl.startSkeletonAnimation()
                cell.videoNameLbl.showSkeleton()
                cell.videoNameLbl.startSkeletonAnimation()
                cell.profileImgContView.showSkeleton()
                cell.profileImgContView.startSkeletonAnimation()
                cell.nameLbl.showSkeleton()
                cell.nameLbl.startSkeletonAnimation()
                cell.videoThumbnail.showSkeleton()
                cell.videoThumbnail.startSkeletonAnimation()
            } else {
                var video = Video()
                if indexPath.row == 0 {
                    video = videos[indexPath.row]
                    cell.profileBtnTapped.tag = indexPath.item
                } else {
                    video = videos[indexPath.row - 1]
                    cell.profileBtnTapped.tag = indexPath.item - 1
                }
                cell.videoNameLbl.stopSkeletonAnimation()
                cell.videoNameLbl.hideSkeleton()
                cell.videoInfoLbl.stopSkeletonAnimation()
                cell.videoInfoLbl.hideSkeleton()
                cell.profileImgContView.stopSkeletonAnimation()
                cell.profileImgContView.hideSkeleton()
                cell.nameLbl.stopSkeletonAnimation()
                cell.nameLbl.hideSkeleton()
                cell.videoThumbnail.stopSkeletonAnimation()
                cell.videoThumbnail.hideSkeleton()
                
                cell.videoNameLbl.text = video.title
                cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
                cell.videoDuration.text = formatDuration(video.duration ?? "")
                
                // Use SDWebImage to load and cache the image
                let imageUrl = URL(string: "\(video.thumbnail ?? "")")
                cell.videoThumbnail?.sd_setImage(with: imageUrl, completed: nil)
                let avatarUrl = URL(string: "\(video.avatar ?? "")")
                cell.profileImg?.sd_setImage(with: avatarUrl, placeholderImage: UIImage(named: "profilePlaceholder"), completed: nil)
                cell.nameLbl.text = video.username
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
            }
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        guard videos.count != 0 else {return}
        print("selected Index: \(indexPath.row)")
        if indexPath.row != 1 {
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                
                var index = 0
                if indexPath.row == 0 {
                    index = indexPath.row
                } else {
                    index = indexPath.row - 1
                }
                let selectedVideo = videos[index]
                vc.selectedVideo = selectedVideo
                self.navigationController?.pushViewController(vc, animated: true)
                
                guard let storedVC = storedPlayerVC else {
                    return
                }

                // Stop PiP before restoring
                if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                    pipController.stopPictureInPicture()
                }
            }
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let screenHeight = self.view.bounds.height
        let cellHeight = (screenHeight/100) * 37
        return cellHeight
    }
}
