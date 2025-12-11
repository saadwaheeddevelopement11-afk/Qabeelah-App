//
//  DiscoverTblVDelegatesExtension.swift
//  Qabeela
//
//  Created by macbook pro on 16/01/2025.
//

import UIKit
import SDWebImage

extension SearchViewController: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        
        if isSearching {
            // Search mode sections (profile + reels + videos)
            var sections = 0
            if profileData != nil { sections += 1 }
            if !reelsData.isEmpty { sections += 1 }
            if !videosData.isEmpty || searchUsers.count > 1 { sections += 1 }
            return sections
        } else {
            // Category mode sections (reels + videos)
            var sections = 0
            if !reelsData.isEmpty { sections += 1 }
            if !videosData.isEmpty { sections += 1 }
            return sections
        }
        
        // If searching, return the count of the search response
//        if !isSearching {
//            return categoryVideos.count
//        }
//        var sections = 0
//        if profileData != nil { sections += 1 }
//        if !reelsData.isEmpty { sections += 1 }
//        if !videosData.isEmpty { sections += 1 }
//        return sections
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if isSearching {
            // Search mode
            if profileData != nil && section == 0 {
                return 1
            } else if (!reelsData.isEmpty && section == (profileData != nil ? 1 : 0)) {
                return 1 // Reels section is always 1 row (contains collection view)
            } else {
                return videosData.count + max(searchUsers.count - 1, 0)
            }
        } else {
            // Category mode
            if !reelsData.isEmpty && section == 0 {
                return 1 // Reels section is always 1 row
            } else {
                return videosData.count
            }
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if isSearching {
            // Search mode cells (same as before)
            if profileData != nil && indexPath.section == 0 {
                // Profile cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "ProfileTableViewCell", for: indexPath) as? ProfileTableViewCell else {return UITableViewCell()}
                if let profile = profileData {
                    configureProfileCell(cell, with: profile, profileIndex: 0, at: indexPath)
                }
                return cell
            }
            
            let reelsSectionIndex = (profileData != nil ? 1 : 0)
            let isReelsSection = (!reelsData.isEmpty && indexPath.section == reelsSectionIndex)
            if isReelsSection {
                // Reels cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomTableViewCellForReels", for: indexPath) as? CustomTableViewCellForReels else {
                    return UITableViewCell()
                }
                //Configure reels cell...
                cell.isLoadingReels = false //self.isLoadingReels
                // Convert SearchVideos to Reel before passing
                let convertedReels = reelsData.compactMap { searchVideo -> Reel? in
                    guard let videoID = searchVideo.videoID else {
                        print("⚠️ Warning: SearchVideo has nil videoID, skipping conversion")
                        return nil
                    }
                    
                    var reel = Reel(
                        videoID: videoID,
                        title: searchVideo.title,
                        description: searchVideo.description,
                        videoLocation: searchVideo.videoLocation,
                        thumbnail: searchVideo.thumbnail,
                        duration: searchVideo.duration,
                        views: searchVideo.views,
                        likes: searchVideo.likes ?? 0,
                        dislikes: searchVideo.dislikes ?? 0,
                        commentsCount: searchVideo.commentCount,
                        allowedComments: searchVideo.allowComments,
                        username: searchVideo.username,
                        userID: searchVideo.userID,
                        avatar: searchVideo.avatar,
                        time: searchVideo.time,
                        subscriberCount: searchVideo.subscriberCount,
                        allowComments: searchVideo.allowComments,
                        privacy: searchVideo.privacy,
                        currentLocation: searchVideo.currentLocation,
                        videoKey: searchVideo.videoKey
                    )
                    
                    // Explicitly ensure videoID is set (safeguard)
                    reel.videoID = videoID
                    
                    // Debug: Verify videoID is set
                    print("🔍 [Search Mode] Converting SearchVideo to Reel - SearchVideo.videoID: \(videoID), Reel.videoID: \(reel.videoID ?? -1)")
                    
                    // Verify all critical fields
                    if reel.videoID == nil {
                        print("⚠️ ERROR: Reel.videoID is nil after creation! This should not happen.")
                    }
                    
                    return reel
                }
                cell.isFromSearch = true
                cell.configure(with: convertedReels)
                cell.delegate = self
                return cell
            } else if let videosSectionIndex = videosSectionIndex(), indexPath.section == videosSectionIndex {
                if let userIndex = additionalUserIndex(forRow: indexPath.row) {
                    guard let cell = tableView.dequeueReusableCell(withIdentifier: "ProfileTableViewCell", for: indexPath) as? ProfileTableViewCell else {
                        return UITableViewCell()
                    }
                    let profile = searchUsers[userIndex]
                    configureProfileCell(cell, with: profile, profileIndex: userIndex, at: indexPath)
                    return cell
                }
                
                guard let videoIndex = videoIndexForRow(indexPath.row) else { return UITableViewCell() }
                // Videos cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell", for: indexPath) as? HomeVideosCell else {
                    return UITableViewCell()
                }
                // Configure video cell...
                let video = videosData[videoIndex]
                cell.videoNameLbl.text = video.title
                cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
                cell.videoDuration.text = formatDuration(video.duration ?? "")
                
                // Cancel any previous image loading to prevent memory buildup
                cell.videoThumbnail?.sd_cancelCurrentImageLoad()
                cell.profileImg?.sd_cancelCurrentImageLoad()
                
                // Set placeholder only if image is not already loaded (prevents flicker on scroll)
                // Don't clear existing images - let SDWebImage handle it with placeholders
                if cell.profileImg?.image == nil {
                    cell.profileImg?.image = UIImage(named: "profilePlaceholder")
                }
                
                // Use SDWebImage with transformers for smooth, memory-efficient loading
                // Resize large images (11MB+) to prevent memory crashes
                let imageUrl = URL(string: "\(video.thumbnail ?? "")")
                
                // Use safe image loading with memory-efficient downsampling
                cell.videoThumbnail?.setSafeThumbnail(from: imageUrl)
                cell.profileImg?.setSafeAvatar(from: URL(string: video.avatar ?? ""))
                
                cell.nameLbl.text = video.username ?? ""
                
                cell.profileBtnTapped.tag = videoIndex
                cell.profileBtnTapped.addTarget(self, action: #selector(goToProfileBtnTapped(_:)), for: .touchUpInside)
                return cell
            } else {
                return UITableViewCell()
            }
        } else {
            // Category mode cells
            let isReelsSection = (!reelsData.isEmpty && indexPath.section == 0)
            
            if isReelsSection {
                // Reels cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomTableViewCellForReels", for: indexPath) as? CustomTableViewCellForReels else {
                    return UITableViewCell()
                }
                
                cell.isLoadingReels = false
                // Convert SearchVideos to Reel before passing
                let convertedReels = reelsData.map { searchVideo -> Reel in
                    let reel = Reel(
                        videoID: searchVideo.videoID,
                        title: searchVideo.title,
                        description: searchVideo.description,
                        videoLocation: searchVideo.videoLocation,
                        thumbnail: searchVideo.thumbnail,
                        duration: searchVideo.duration,
                        views: searchVideo.views,
                        likes: searchVideo.likes ?? 0,
                        dislikes: searchVideo.dislikes ?? 0,
                        commentsCount: searchVideo.commentCount,
                        allowedComments: searchVideo.allowComments,
                        username: searchVideo.username,
                        userID: searchVideo.userID,
                        avatar: searchVideo.avatar,
                        time: searchVideo.time,
                        subscriberCount: searchVideo.subscriberCount,
                        allowComments: searchVideo.allowComments,
                        privacy: searchVideo.privacy,
                        currentLocation: searchVideo.currentLocation,
                        videoKey: searchVideo.videoKey
                    )
                    // Debug: Verify videoID is set (category mode)
                    print("🔍 [Category Mode] Converting SearchVideo to Reel - SearchVideo.videoID: \(searchVideo.videoID ?? -1), Reel.videoID: \(reel.videoID ?? -1)")
                    return reel
                }
                cell.isFromSearch = false
                cell.configure(with: convertedReels)
                cell.delegate = self
                return cell
            } else {
                // Videos cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell", for: indexPath) as? HomeVideosCell else {
                    return UITableViewCell()
                }
                guard indexPath.row < videosData.count else {return UITableViewCell()}
                let video = videosData[indexPath.row]
                // Configure video cell...
                cell.videoNameLbl.text = video.title
                cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
                cell.videoDuration.text = formatDuration(video.duration ?? "")
                
                // Cancel any previous image loading to prevent memory buildup
                cell.videoThumbnail?.sd_cancelCurrentImageLoad()
                cell.profileImg?.sd_cancelCurrentImageLoad()
                
                // Set placeholder only if image is not already loaded (prevents flicker on scroll)
                // Don't clear existing images - let SDWebImage handle it with placeholders
                if cell.profileImg?.image == nil {
                    cell.profileImg?.image = UIImage(named: "profilePlaceholder")
                }
                
                // Use safe image loading with memory-efficient downsampling
                cell.videoThumbnail?.setSafeThumbnail(from: URL(string: "\(video.thumbnail ?? "")"))
                cell.profileImg?.setSafeAvatar(from: URL(string: "\(video.avatar ?? "")"))
                cell.nameLbl.text = video.username ?? ""
                
                cell.profileBtnTapped.tag = indexPath.item
                cell.profileBtnTapped.addTarget(self, action: #selector(goToProfileBtnTapped(_:)), for: .touchUpInside)
                return cell
            }
        }
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if isSearching {
            // Handle search mode selection
            if profileData != nil && indexPath.section == 0 {
                // Profile section selected
                print("Profile Selected with Name: \(profileData?.username ?? "nil")")
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
                    vc.otherUserID = profileData?.id ?? 0
                    vc.isOtherProfile = true
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            } else {
                let reelsSectionIndex = (profileData != nil ? 1 : 0)
                let isReelsSection = (!reelsData.isEmpty && indexPath.section == reelsSectionIndex)
                
                if isReelsSection {
                    // Reels section is handled by the CustomTableViewCellForReels delegate
                    return
                }
                
                if let videosSectionIndex = videosSectionIndex(), indexPath.section == videosSectionIndex {
                    if let userIndex = additionalUserIndex(forRow: indexPath.row) {
                        let profile = searchUsers[userIndex]
                        print("Profile Selected with Name: \(profile.username ?? "nil")")
                        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
                            vc.otherUserID = profile.id ?? 0
                            vc.isOtherProfile = true
                            self.navigationController?.pushViewController(vc, animated: true)
                        }
                        return
                    }
                    
                    guard let videoIndex = videoIndexForRow(indexPath.row), videoIndex < videosData.count else { return }
                    let video = videosData[videoIndex]
                    print("Video Selected at: \(indexPath.row) with name: \(video.title ?? "")")
                    
                    if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                        let convertedVideo = Video(
                            videoID: video.videoID,
                            userID: video.userID ?? 0,
                            username: video.username,
                            title: video.title,
                            likes: video.likes ?? 0,
                            dislikes: video.dislikes ?? 0,
                            subscribersCount: video.subscriberCount,
                            avatar: video.avatar,
                            commentsCount: video.commentCount,
                            allowedComments: video.allowComments,
                            description: video.description,
                            thumbnail: video.thumbnail,
                            videoLocation: video.videoLocation,
                            time: video.time,
                            duration: video.duration,
                            views: video.views,
                            privacy: video.privacy
                        )
                        vc.selectedVideo = convertedVideo
                        self.navigationController?.pushViewController(vc, animated: true)
                        
                        guard let storedVC = storedPlayerVC else { return }
                        if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                            pipController.stopPictureInPicture()
                        }
                    }
                }
            }
        } else {
            // Handle category mode selection
            let isReelsSection = (!reelsData.isEmpty && indexPath.section == 0)
            
            if isReelsSection {
                // Reels section is handled by the CustomTableViewCellForReels delegate
                return
            } else {
                // Videos section selected
                guard indexPath.row < videosData.count else { return }
                let video = videosData[indexPath.row]
                
                if let vc = storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                    let convertedVideo = Video(
                        videoID: video.videoID,
                        userID: video.userID ?? 0,
                        username: video.username,
                        title: video.title,
                        likes: video.likes ?? 0,
                        dislikes: video.dislikes ?? 0,
                        subscribersCount: video.subscriberCount,
                        avatar: video.avatar,
                        commentsCount: video.commentCount,
                        allowedComments: video.allowComments,
                        description: video.description,
                        thumbnail: video.thumbnail,
                        videoLocation: video.videoLocation,
                        time: video.time,
                        duration: video.duration,
                        views: video.views,
                        privacy: video.privacy
                    )
                    vc.selectedVideo = convertedVideo
                    self.navigationController?.pushViewController(vc, animated: true)
                    
                    guard let storedVC = storedPlayerVC else { return }
                    if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                        pipController.stopPictureInPicture()
                    }
                }
            }
        }
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard isSearching else { return }
        guard let videosSectionIndex = videosSectionIndex(), indexPath.section == videosSectionIndex else { return }
        guard additionalUserIndex(forRow: indexPath.row) == nil else { return }
        guard let videoIndex = videoIndexForRow(indexPath.row), videoIndex == videosData.count - 1 else { return }
        loadNextSearchPageIfNeeded()
    }
    
    func tableView(_ tableView: UITableView, didEndDisplaying cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Cancel image loading when cell is no longer visible to free memory
        if let videoCell = cell as? HomeVideosCell {
            videoCell.videoThumbnail?.sd_cancelCurrentImageLoad()
            videoCell.profileImg?.sd_cancelCurrentImageLoad()
        }
        if let profileCell = cell as? ProfileTableViewCell {
            profileCell.profileImg.sd_cancelCurrentImageLoad()
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if isSearching {
            if profileData != nil && indexPath.section == 0 {
                return 120
            }
            if let videosSectionIndex = videosSectionIndex(),
               indexPath.section == videosSectionIndex,
               additionalUserIndex(forRow: indexPath.row) != nil {
                return 120
            }
        }
        return (view.bounds.height / 100) * 37
    }
    
    // MARK: - Helper Methods
    private func configureProfileCell(_ cell: ProfileTableViewCell, with profile: SearchProfile, profileIndex: Int, at indexPath: IndexPath) {
        cell.selectionStyle = .none
        
        // Cancel any previous image loading to prevent memory buildup
        cell.profileImg.sd_cancelCurrentImageLoad()
        
        // Set placeholder immediately to prevent flickering
        cell.profileImg.image = UIImage(named: "profilePlaceholder")
                
        // Use safe image loading with memory-efficient downsampling
        cell.profileImg.setSafeAvatar(from: URL(string: profile.avatar ?? ""))
        
        cell.profileNameTitle.text = profile.username
        cell.followersLbl.text = "\(formatNumbers(profile.followers ?? 0)) Followers"
        
        let subscribedProfiles = getSubscriptionList()
        if let userID = profile.id, subscribedProfiles.contains(userID) {
            cell.followLbl.text = "Following"
            cell.followLbl.textColor = .black
            cell.followContView.backgroundColor = .white
        } else {
            cell.followLbl.text = "Follow"
            cell.followLbl.textColor = .white
            cell.followContView.backgroundColor = .clear
        }
        
        if let currentUserId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int,
           let profileId = profile.id {
            cell.followContView.isHidden = currentUserId == profileId
        } else {
            cell.followContView.isHidden = false
        }
        
        cell.ProfileBtn.removeTarget(nil, action: nil, for: .touchUpInside)
        cell.ProfileBtn.tag = profileIndex
        cell.ProfileBtn.addTarget(self, action: #selector(followBtnTapped(_:)), for: .touchUpInside)
    }
    
    // Note: downsampleImage function removed - now using SDImageResizingTransformer
    // which is more efficient and integrated with SDWebImage's caching system

    
    private func configureVideoCell(_ cell: HomeVideosCell, with video: Video) {
        cell.videoNameLbl.text = video.title
        cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
        cell.videoDuration.text = formatDuration(video.duration ?? "")
        
        // Cancel any previous image loading to prevent memory buildup
        cell.videoThumbnail?.sd_cancelCurrentImageLoad()
        cell.profileImg?.sd_cancelCurrentImageLoad()
        
        // Use safe image loading with memory-efficient downsampling
        cell.videoThumbnail?.setSafeThumbnail(from: URL(string: video.thumbnail ?? ""))
        cell.profileImg?.setSafeAvatar(from: URL(string: video.avatar ?? ""))
        cell.nameLbl.text = video.username
    }
    
    private func videosSectionIndex() -> Int? {
        var index = 0
        if profileData != nil { index += 1 }
        if !reelsData.isEmpty { index += 1 }
        if !videosData.isEmpty || searchUsers.count > 1 {
            return index
        }
        return nil
    }
    
    private func rowIndexForUserIndex(_ userIndex: Int) -> Int? {
        guard userIndex > 0 else {
            return profileData != nil ? 0 : nil
        }
        let extraPosition = userIndex - 1
        var insertionIndex = (extraPosition + 1) * searchPageLimit + extraPosition
        let maxIndex = videosData.count + extraPosition
        if insertionIndex > maxIndex {
            insertionIndex = maxIndex
        }
        return insertionIndex
    }
    
    private func additionalUserIndex(forRow row: Int) -> Int? {
        guard searchUsers.count > 1 else { return nil }
        for userIndex in 1..<searchUsers.count {
            if let insertionIndex = rowIndexForUserIndex(userIndex), insertionIndex == row {
                return userIndex
            }
        }
        return nil
    }
    
    private func additionalUserCountBeforeRow(_ row: Int) -> Int {
        guard searchUsers.count > 1 else { return 0 }
        var count = 0
        for userIndex in 1..<searchUsers.count {
            if let insertionIndex = rowIndexForUserIndex(userIndex), insertionIndex < row {
                count += 1
            }
        }
        return count
    }
    
    private func videoIndexForRow(_ row: Int) -> Int? {
        let userCountBefore = additionalUserCountBeforeRow(row)
        let videoIndex = row - userCountBefore
        guard videoIndex >= 0, videoIndex < videosData.count else { return nil }
        return videoIndex
    }
    
    private func indexPathForUserIndex(_ userIndex: Int) -> IndexPath? {
        if userIndex == 0 {
            guard profileData != nil else { return nil }
            return IndexPath(row: 0, section: 0)
        }
        guard let row = rowIndexForUserIndex(userIndex),
              let videosSectionIndex = videosSectionIndex() else { return nil }
        return IndexPath(row: row, section: videosSectionIndex)
    }
    
    @objc func followBtnTapped(_ sender: UIButton) {
        print("Follow Button tapped at \(sender.tag)")
                
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        let profileIndex = sender.tag
        guard profileIndex >= 0, profileIndex < searchUsers.count else {
            sender.isUserInteractionEnabled = true
            return
        }
        
        guard let indexPath = indexPathForUserIndex(profileIndex),
              let cell = searchTblView.cellForRow(at: indexPath) as? ProfileTableViewCell else {
            sender.isUserInteractionEnabled = true
            return
        }
        
        self.animateFollowView(label: cell.followLbl)
        if cell.followLbl.text == "Follow" {
            cell.followLbl.text = "Following"
            cell.followLbl.textColor = .black
            cell.followContView.backgroundColor = .white
        } else {
            cell.followLbl.text = "Follow"
            cell.followLbl.textColor = .white
            cell.followContView.backgroundColor = .clear
        }
        
        // Construct API URL
        let profile = searchUsers[profileIndex]
        guard let userID = profile.id else {
            sender.isUserInteractionEnabled = true
            return
        }
        let urlString = Constants().kBaseURL1 + Constants().subscribeProfile + "?user_id=\(userID)"
        
        // Call API
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            
            // Re-enable the button after API call
            DispatchQueue.main.async {
                sender.isUserInteractionEnabled = true
            }
            
            // Parse the response
            if let jsonResponse = try? JSONSerialization.jsonObject(with: response, options: []) as? [String: Any] {
                
                let message = jsonResponse["message"] as? String
                let action = jsonResponse["action"] as? String
                let subscriptionList = jsonResponse["subscription_list"] as? [Int] // Get the subscription list
                
                print("API Response: \(message ?? "")")
                
                DispatchQueue.main.async {
                    if action == "subscribed" {
                        // User subscribed successfully
                        self.updateFollowButton(index: profileIndex, labelText: "Following")
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        self.updateFollowButton(index: profileIndex, labelText: "Follow")
                    } else {
                        print("Unexpected response")
                    }
                    
                    // Persist subscription list locally
                    if let subscriptionList = subscriptionList {
                        self.saveSubscriptionListLocally(subscriptionList)
                    }
                }
            } else {
                DispatchQueue.main.async {
                    print("Failed to parse response")
                    sender.isUserInteractionEnabled = true
                }
            }
        }
    }
    
    /// Updates the follow label text
    private func updateFollowButton(index: Int, labelText: String) {
        guard let indexPath = indexPathForUserIndex(index),
              let cell = searchTblView.cellForRow(at: indexPath) as? ProfileTableViewCell else { return }
        cell.followLbl.text = labelText
        if labelText == "Follow" {
            cell.followLbl.textColor = .white
            cell.followContView.backgroundColor = .clear
        } else {
            cell.followLbl.textColor = .black
            cell.followContView.backgroundColor = .white
        }
        
        if index < searchUsers.count,
           let currentUserId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int,
           let profileId = searchUsers[index].id {
            cell.followContView.isHidden = currentUserId == profileId
        }
    }
}

extension SearchViewController: ReelSelectionDelegate {
    
    func didSelectReel(_ reel: [Reel], selectedIndex: IndexPath) {
        
        guard selectedIndex.item < reel.count else {
            print("⚠️ Error: Selected index \(selectedIndex.item) is out of bounds for reels array of size \(reel.count)")
            return
        }
        
        var updatedReels = reel
        
        // Move the selected reel to the first position
        let selectedReel = updatedReels.remove(at: selectedIndex.item)
        updatedReels.insert(selectedReel, at: 0)
        
        // Debug: Print reel information
        print("🔍 Selected Reel Info:")
        print("   - Title: \(selectedReel.title ?? "nil")")
        print("   - videoID: \(selectedReel.videoID ?? -1)")
        print("   - videoLocation: \(selectedReel.videoLocation ?? "nil")")
        print("   - Total reels to pass: \(updatedReels.count)")
        print("   - First reel videoID: \(updatedReels.first?.videoID ?? -1)")
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
            vc.reels = updatedReels
            vc.playReelID = selectedReel.videoID // Use the selected reel that's now at position 0
            vc.currentPlayingIndex = IndexPath(item: 0, section: 0) // Update index since it's now first
            
            // Debug: Verify what we're passing
            print("🔍 Passing to SelectedReelsPlayerViewController:")
            print("   - playReelID: \(vc.playReelID ?? -1)")
            print("   - currentPlayingIndex: \(vc.currentPlayingIndex?.item ?? -1)")
            print("   - reels count: \(vc.reels.count)")
            print("   - First reel in array videoID: \(vc.reels.first?.videoID ?? -1)")
            
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}
