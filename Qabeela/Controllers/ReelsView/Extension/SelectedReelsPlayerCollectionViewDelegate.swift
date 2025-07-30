//
//  SelectedReelsPlayerCollectionViewDelegate.swift
//  Qabeela
//
//  Created by macbook pro on 22/01/2025.
//

//
//  ReelsPlayerCollectionViewDelegate.swift
//  Qabeela
//
//  Created by macbook pro on 10/09/2024.
//

import UIKit

extension SelectedReelsPlayerViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return reels.isEmpty ? 1 : reels.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ReelsPlayerCollectionViewCell", for: indexPath) as! ReelsPlayerCollectionViewCell
        print("Playing Index: \(indexPath.item)")
        if areReelsLoaded {
            
            cell.userNameLbl.hideSkeleton()
            cell.userNameLbl.stopSkeletonAnimation()
            cell.titleLbl.hideSkeleton()
            cell.titleLbl.stopSkeletonAnimation()
            cell.descriptionLbl.hideSkeleton()
            cell.descriptionLbl.stopSkeletonAnimation()
            cell.userProfileImg.hideSkeleton()
            cell.userProfileImg.stopSkeletonAnimation()
            cell.followLbl.hideSkeleton()
            cell.followLbl.stopSkeletonAnimation()
            
            let reel = reels[indexPath.item]
            if let video = URL(string: reel.videoLocation ?? ""), let image = URL(string: reel.thumbnail ?? "") {
                
                cell.mediaPlayer?.videoUrl = video
                cell.mediaPlayer?.reel = reel
                cell.mediaPlayer?.previewImageUrl = image
                cell.mediaPlayer?.shouldAutoplay = true
                cell.mediaPlayer?.shouldAutoRepeat = true
                cell.mediaPlayer?.showsCustomControls = false
                cell.configureCell(with: reel)
            }
            
            //Check Follow Status and Update Button
            let isFollowing = self.getSubscriptionList().contains(reel.userID ?? 0)
            cell.followLbl.text = isFollowing ? "Following" : "Follow"
            cell.followLbl.textColor = isFollowing ? .black : .white
            cell.followContView.backgroundColor = isFollowing ? .white : .clear
            
            cell.commentsBtn.tag = indexPath.item
            cell.likeBtn.tag = indexPath.item
            cell.shareBtn.tag = indexPath.item
            cell.followBtn.tag = indexPath.item
            cell.disLikeBtn.tag = indexPath.item
            cell.openOtherProfileBtn.tag = indexPath.item
            
            // Assign targets for buttons
            cell.commentsBtn.addTarget(self, action: #selector(commentsBtnTapped(_:)), for: .touchUpInside)
            cell.likeBtn.addTarget(self, action: #selector(likeBtnTapped(_:)), for: .touchUpInside)
            cell.shareBtn.addTarget(self, action: #selector(shareBtnTapped(_:)), for: .touchUpInside)
            cell.threeDotsBtn.addTarget(self, action: #selector(threeDotsBtnTapped(_:)), for: .touchUpInside)
            cell.followBtn.addTarget(self, action: #selector(followBtnTapped(_:)), for: .touchUpInside)
            cell.disLikeBtn.addTarget(self, action: #selector(disLikeBtnTapped(_:)), for: .touchUpInside)
            cell.openOtherProfileBtn.addTarget(self, action: #selector(openOtherProfileBtnTapped(_:)), for: .touchUpInside)
            cell.backBtn.addTarget(self, action: #selector(backBtnTapped(_:)), for: .touchUpInside)
            
        } else {
            cell.userNameLbl.showSkeleton()
            cell.userNameLbl.startSkeletonAnimation()
            cell.titleLbl.showSkeleton()
            cell.titleLbl.startSkeletonAnimation()
            cell.descriptionLbl.showSkeleton()
            cell.descriptionLbl.startSkeletonAnimation()
            cell.userProfileImg.showSkeleton()
            cell.userProfileImg.startSkeletonAnimation()
            cell.followLbl.showSkeleton()
            cell.followLbl.startSkeletonAnimation()
        }
        
        cell.backbtnContView.isHidden = false
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let width = collectionView.bounds.width
        let height = collectionView.bounds.height
        return CGSize(width: width, height: height)
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let scrollViewHeight = scrollView.frame.size.height
        
        if offsetY > contentHeight - scrollViewHeight - 200 {
            loadMoreReels() // Load more data when near the bottom
        }
    }
}

