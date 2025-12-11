//
//  HomeTableViewDelegate.swift
//  Qabeela
//
//  Created by macbook pro on 07/07/2024.
//

import UIKit
import SkeletonView
import AVKit
import SDWebImage

extension HomeViewController: UITableViewDelegate, UITableViewDataSource {
    
    private var reelsRowIndex: Int { 1 }
    
    private var continueWatchingRowIndex: Int? {
        guard !continueWatchingItems.isEmpty else { return nil }
        let hasReels = !reels.isEmpty
        
        if videos.isEmpty {
            return hasReels ? min(continueWatchingPreferredRow, 1) : 0
        }
        
        let baseRowsWithoutContinue = videos.count + (hasReels ? 1 : 0)
        return min(continueWatchingPreferredRow, baseRowsWithoutContinue)
    }
    
    private var shouldShowContinueWatchingSection: Bool {
        return continueWatchingRowIndex != nil
    }
    
    private func videoIndex(for row: Int) -> Int? {
        let hasReels = !reels.isEmpty
        if hasReels && row == reelsRowIndex { return nil }
        if let continueRow = continueWatchingRowIndex, row == continueRow { return nil }
        
        var index = row
        if hasReels && row > reelsRowIndex { index -= 1 }
        if let continueRow = continueWatchingRowIndex, row > continueRow { index -= 1 }
        return index
    }
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let hasReels = !reels.isEmpty
        var totalRows = videos.count
        
        if hasReels || isLoadingReels {
            totalRows += 1
        }
        
        if shouldShowContinueWatchingSection {
            totalRows += 1
        }
        
        if totalRows == 0 && isLoadingVideos {
            return 3
        }
        
        return totalRows
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if indexPath.row == reelsRowIndex && !reels.isEmpty {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomTableViewCellForReels") as? CustomTableViewCellForReels else {return UITableViewCell()}
            cell.isLoadingReels = self.isLoadingReels
            cell.configure(with: self.reels)
            cell.delegate = self
            return cell
        } else if let continueRow = continueWatchingRowIndex, indexPath.row == continueRow {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: ContinueWatchingTableViewCell.reuseIdentifier, for: indexPath) as? ContinueWatchingTableViewCell else {
                return UITableViewCell()
            }
            cell.configure(with: continueWatchingItems)
            cell.delegate = self
            return cell
        } else {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell") as? HomeVideosCell else {return UITableViewCell()}
            guard let videoIndex = videoIndex(for: indexPath.row), videoIndex >= 0 else { return UITableViewCell() }
            
            if isLoadingVideos {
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
            } else if videoIndex < videos.count {
                let video = videos[videoIndex]
                configure(videoCell: cell, with: video, at: videoIndex)
            }
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        guard videos.count != 0 else {return}
        print("selected Index: \(indexPath.row)")
        guard indexPath.row != reelsRowIndex else { return }
        
        if let continueRow = continueWatchingRowIndex, indexPath.row == continueRow {
            return
        }
        
        guard let videoIndex = videoIndex(for: indexPath.row), videoIndex < videos.count else { return }
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
            let selectedVideo = videos[videoIndex]
            vc.selectedVideo = selectedVideo
            self.navigationController?.pushViewController(vc, animated: true)
            
            guard let storedVC = storedPlayerVC else {
                return
            }
            
            if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                pipController.stopPictureInPicture()
            }
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let screenHeight = self.view.bounds.height
        if indexPath.row == reelsRowIndex {
            return (screenHeight/100) * 37
        }
        
        if let continueRow = continueWatchingRowIndex, indexPath.row == continueRow {
            return 280
        }
        
        let cellHeight = (screenHeight/100) * 37
        return cellHeight
    }
    
    private func configure(videoCell cell: HomeVideosCell, with video: Video, at index: Int) {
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
        cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(timeAgo(from: video.time ?? 0))"
        cell.videoDuration.text = formatDuration(video.duration ?? "")
        cell.nameLbl.text = video.username
        
        // Use safe image loading with memory-efficient downsampling
        if let thumbnail = video.thumbnail, let url = URL(string: thumbnail) {
            cell.videoThumbnail.setSafeThumbnail(from: url)
        } else {
            cell.videoThumbnail.image = UIImage(named: "videoPlaceholder")
        }
        
        if let avatar = video.avatar, let url = URL(string: avatar) {
            cell.profileImg.setSafeAvatar(from: url)
        } else {
            cell.profileImg.image = UIImage(named: "profilePlaceholder")
        }
        
        cell.profileBtnTapped.tag = index
        cell.profileBtnTapped.removeTarget(nil, action: nil, for: .touchUpInside)
        cell.profileBtnTapped.addTarget(self, action: #selector(goToProfileBtnTapped(_:)), for: .touchUpInside)
    }
}
