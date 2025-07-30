//
//  ProfileColvDelegateExtension.swift
//  Qabeela
//
//  Created by macbook pro on 23/07/2024.
//

import UIKit

extension ProfileViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        
        if segmentedControl.selectedSegmentIndex == 0 {
            return uploadedVideosByUser.count
        } else {
            return uploadedReelsByUser.count
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "DiscoverVideosCell", for: indexPath) as? DiscoverVideosCell else {return UICollectionViewCell()}
        if segmentedControl.selectedSegmentIndex == 0 {
            let video = uploadedVideosByUser[indexPath.item]
            let urlString = video.thumbnail ?? ""
            let videoThumbnailURL = URL(string: urlString)
            cell.thumbnailImg.sd_setImage(with: videoThumbnailURL)
            cell.commentsCountLbl.text = formatNumbers(video.commentsCount ?? 0)
            cell.viewsCountLbl.text = formatNumbers(video.views ?? 0)
            cell.lockImg.isHidden = video.privacy != 1
        } else {
            let reel = uploadedReelsByUser[indexPath.item]
            let urlString = reel.thumbnail ?? ""
            let reelThumbnailURL = URL(string: urlString)
            cell.thumbnailImg.sd_setImage(with: reelThumbnailURL)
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
            
            // Add long press gesture recognizer to the cell
            let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
            cell.addGestureRecognizer(longPressGesture)
        }
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        
        if segmentedControl.selectedSegmentIndex == 0 {
            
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
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                
                var updatedReels = uploadedReelsByUser
                
                // Move the selected reel to the first position
                let selectedReel = updatedReels.remove(at: indexPath.item)
                updatedReels.insert(selectedReel, at: 0)
                
                vc.reels = updatedReels
                vc.paginatedReels?.data = uploadedReelsByUser
                vc.currentPlayingIndex = indexPath
                vc.playReelID = uploadedReelsByUser[indexPath.item].videoID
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
