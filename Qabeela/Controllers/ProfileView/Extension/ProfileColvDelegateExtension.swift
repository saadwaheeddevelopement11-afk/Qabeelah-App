//
//  ProfileColvDelegateExtension.swift
//  Qabeela
//
//  Created by macbook pro on 23/07/2024.
//

import UIKit

extension ProfileViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    // Allow horizontal swipe gestures to work alongside vertical scrolling
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Allow swipe gestures to work with collection view scrolling
        if gestureRecognizer is UISwipeGestureRecognizer && otherGestureRecognizer is UIPanGestureRecognizer {
            return true
        }
        return false
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        
        if segmentedControl.selectedSegmentIndex == 0 {
            return uploadedVideosByUser.count
        } else {
            return uploadedReelsByUser.count
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "DiscoverVideosCell", for: indexPath) as? DiscoverVideosCell else {return UICollectionViewCell()}
        
        // Remove existing gesture recognizers to prevent duplicates
        cell.gestureRecognizers?.forEach { cell.removeGestureRecognizer($0) }
        
        // Remove existing target from button to prevent duplicate actions
        cell.infoBtn.removeTarget(nil, action: nil, for: .allEvents)
        
        // Bounds check to prevent crashes
        if segmentedControl.selectedSegmentIndex == 0 {
            guard indexPath.item < uploadedVideosByUser.count else {
                return cell
            }
            let video = uploadedVideosByUser[indexPath.item]
            let urlString = video.thumbnail ?? ""
            let videoThumbnailURL = URL(string: urlString)
            // Optimize image loading with options to reduce memory usage
            cell.thumbnailImg.sd_setImage(
                with: videoThumbnailURL,
                placeholderImage: UIImage(named: "placeholder"),
                options: [.lowPriority, .retryFailed, .scaleDownLargeImages]
            )
            cell.commentsCountLbl.text = formatNumbers(video.commentsCount ?? 0)
            cell.viewsCountLbl.text = formatNumbers(video.views ?? 0)
            cell.lockImg.isHidden = video.privacy != 1
        } else {
            guard indexPath.item < uploadedReelsByUser.count else {
                return cell
            }
            let reel = uploadedReelsByUser[indexPath.item]
            let urlString = reel.thumbnail ?? ""
            let reelThumbnailURL = URL(string: urlString)
            // Optimize image loading with options to reduce memory usage
            cell.thumbnailImg.sd_setImage(
                with: reelThumbnailURL,
                placeholderImage: UIImage(named: "placeholder"),
                options: [.lowPriority, .retryFailed, .scaleDownLargeImages]
            )
            cell.commentsCountLbl.text = formatNumbers(reel.commentsCount ?? 0)
            cell.viewsCountLbl.text = formatNumbers(reel.views ?? 0)
            cell.lockImg.isHidden = reel.privacy != 1
        }
        
        if isOtherProfile {
            cell.infoBtn.isHidden = true
            cell.infoIcon.isHidden = true
            cell.lockImg.isHidden = true
        } else {
            cell.infoIcon.isHidden = false
            cell.infoBtn.tag = indexPath.item
            cell.infoBtn.addTarget(self, action: #selector(infoButtonForVideosTapped(_:)), for: .touchUpInside)
            
            // Add long press gesture recognizer to the cell (only once)
            let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
            cell.addGestureRecognizer(longPressGesture)
        }
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        // Bounds check to prevent crashes
        if segmentedControl.selectedSegmentIndex == 0 {
            guard indexPath.item < uploadedVideosByUser.count else {
                print("⚠️ Index out of bounds for videos: \(indexPath.item)")
                return
            }
            
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                let selectedVideo = uploadedVideosByUser[indexPath.item]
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
        } else {
            guard indexPath.item < uploadedReelsByUser.count else {
                print("⚠️ Index out of bounds for reels: \(indexPath.item)")
                return
            }
            
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                
                var updatedReels = uploadedReelsByUser
                
                // Move the selected reel to the first position
                let selectedReel = updatedReels.remove(at: indexPath.item)
                updatedReels.insert(selectedReel, at: 0)
                
                vc.reels = updatedReels
                vc.paginatedReels?.data = uploadedReelsByUser
                vc.playReelID = selectedReel.videoID  // Use the selected reel's ID (now first in array)
                vc.currentPlayingIndex = IndexPath(item: 0, section: 0)  // Update index since it's now first
                vc.currentPage = 1
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
        print("Selected Index: \(indexPath.item)")
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = (collectionView.frame.width / 3) - 2
        let size = segmentedControl.selectedSegmentIndex == 0 ? CGSize(width: width, height: width) : CGSize(width: width, height: width*1.75)
        return size
    }
}
