//
//  DiscoverTblVDelegatesExtension.swift
//  Qabeela
//
//  Created by macbook pro on 16/01/2025.
//

import UIKit

extension DiscoverViewController: UITableViewDelegate, UITableViewDataSource {
    
    func numberOfSections(in tableView: UITableView) -> Int {
        
        if isSearching {
            // Search mode sections (profile + reels + videos)
            var sections = 0
            if profileData != nil { sections += 1 }
            if !reelsData.isEmpty { sections += 1 }
            if !videosData.isEmpty { sections += 1 }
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
                return videosData.count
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
                // Configure profile cell...
                cell.profileImg.sd_setImage(with: URL(string: profileData?.avatar ?? ""))
                cell.profileNameTitle.text = profileData?.username
                cell.followersLbl.text = "\(self.formatNumbers(profileData?.followers ?? 0)) Followers"
                
                if let userID = profileData?.id {
                    // Retrieve the subscription list from UserDefaults
                    let subscribedProfiles = getSubscriptionList()
                    
                    // Check if the user is in the subscription list
                    if subscribedProfiles.contains(userID) {
                        cell.followLbl.text = "Following" // User is subscribed
                        cell.followLbl.textColor = .black
                        cell.followContView.backgroundColor = .white
                    } else {
                        cell.followLbl.text = "Follow" // User is not subscribed
                        cell.followLbl.textColor = .white
                        cell.followContView.backgroundColor = .clear
                    }
                } else {
                    cell.followLbl.text = "Follow" // Default fallback if userID is nil
                    cell.followLbl.textColor = .white
                    cell.followContView.backgroundColor = .clear
                }
                cell.ProfileBtn.tag = indexPath.item
                cell.ProfileBtn.addTarget(self, action: #selector(followBtnTapped(_:)), for: .touchUpInside)
                return cell
            }
            
            let isReelsSection = (!reelsData.isEmpty && indexPath.section == (profileData != nil ? 1 : 0))
            
            if isReelsSection {
                // Reels cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "CustomTableViewCellForReels", for: indexPath) as? CustomTableViewCellForReels else {
                    return UITableViewCell()
                }
                //Configure reels cell...
                cell.isLoadingReels = false //self.isLoadingReels
                // Convert SearchVideos to Reel before passing
                let convertedReels = reelsData.map { searchVideo in
                    Reel(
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
                }
                cell.isFromSearch = true
                cell.configure(with: convertedReels)
                cell.delegate = self
                return cell
            } else {
                // Videos cell
                guard let cell = tableView.dequeueReusableCell(withIdentifier: "HomeVideosCell", for: indexPath) as? HomeVideosCell else {
                    return UITableViewCell()
                }
                // Configure video cell...
                guard indexPath.row < videosData.count else {return UITableViewCell()}
                let video = videosData[indexPath.row]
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
                return cell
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
                let convertedReels = reelsData.map { searchVideo in
                    Reel(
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
                // Use SDWebImage to load and cache the image
                let imageUrl = URL(string: "\(video.thumbnail ?? "")")
                cell.videoThumbnail?.sd_setImage(with: imageUrl, completed: nil)
                let avatarUrl = URL(string: "\(video.avatar ?? "")")
                cell.profileImg?.sd_setImage(with: avatarUrl, placeholderImage: UIImage(named: "profilePlaceholder"), completed: nil)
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
                let isReelsSection = (!reelsData.isEmpty && indexPath.section == (profileData != nil ? 1 : 0))
                
                if isReelsSection {
                    // Reels section is handled by the CustomTableViewCellForReels delegate
                    return
                } else {
                    // Videos section selected
                    guard indexPath.row < videosData.count else { return }
                    let video = videosData[indexPath.row]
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
    
//    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
//        
//        if !isSearching {
//            let selectedVideo = categoryVideos[indexPath.row]
//            if let vc = storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
//                vc.selectedVideo = selectedVideo
//                self.navigationController?.pushViewController(vc, animated: true)
//                
//                guard let storedVC = storedPlayerVC else {
//                    return
//                }
//
//                // Stop PiP before restoring
//                if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
//                    pipController.stopPictureInPicture()
//                }
//            }
//        } else {
//            if profileData != nil && indexPath.section == 0 {
//                print("Profile Selected with Name: \(profileData?.username ?? "nil")")
//                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
//                    vc.otherUserID = profileData?.id ?? 0
//                    vc.isOtherProfile = true
//                    self.navigationController?.pushViewController(vc, animated: true)
//                }
//                
//            } else {
//                let isReelsSection = (!reelsData.isEmpty && indexPath.section == (profileData != nil ? 1 : 0))
//                if !isReelsSection {
//                    print("Video Selected at: \(indexPath.row) with name: \(videosData[indexPath.item].title ?? "")")
//                    if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
//                        let convertedVideo = videosData.map { searchVideo in
//                            Video(
//                                videoID: searchVideo.videoID,
//                                userID: Int(searchVideo.username ?? "") ?? 0,
//                                username: searchVideo.username,
//                                title: searchVideo.title,
//                                likes: searchVideo.likes ?? 0,
//                                dislikes: searchVideo.dislikes ?? 0,
//                                subscribersCount: searchVideo.subscriberCount,
//                                avatar: searchVideo.avatar,
//                                commentsCount: searchVideo.commentCount,
//                                allowedComments: searchVideo.allowComments,
//                                description: searchVideo.description,
//                                thumbnail: searchVideo.thumbnail,
//                                videoLocation: searchVideo.videoLocation,
//                                time: searchVideo.time,
//                                duration: searchVideo.duration,
//                                views: searchVideo.views,
//                                privacy: searchVideo.privacy
//                            )
//                        }
//                        vc.selectedVideo = convertedVideo[indexPath.item]
//                        self.navigationController?.pushViewController(vc, animated: true)
//                        
//                        guard let storedVC = storedPlayerVC else {
//                            return
//                        }
//
//                        // Stop PiP before restoring
//                        if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
//                            pipController.stopPictureInPicture()
//                        }
//                    }
//                }
//            }
//        }
//    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if profileData != nil && indexPath.section == 0 && isSearching {
            return 120
        }
        return (view.bounds.height / 100) * 37
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Trigger pagination when scrolling near the bottom in search mode
        if isSearching {
            let videosSectionIndex = {
                var index = 0
                if profileData != nil { index += 1 }
                if !reelsData.isEmpty { index += 1 }
                return index
            }()
            
            // Check if we're near the bottom of the videos section
            if indexPath.section == videosSectionIndex && indexPath.row >= videosData.count - 3 {
                loadNextSearchPageIfNeeded()
            }
        }
    }
    
    // **Helper function to configure a video cell**
    private func configureVideoCell(_ cell: HomeVideosCell, with video: Video) {
        cell.videoNameLbl.text = video.title
        cell.videoInfoLbl.text = "  •  \(video.views ?? 0) views  •  \(self.timeAgo(from: video.time ?? 0))"
        cell.videoDuration.text = formatDuration(video.duration ?? "")
        
        cell.videoThumbnail?.sd_setImage(with: URL(string: video.thumbnail ?? ""), completed: nil)
        cell.profileImg?.sd_setImage(with: URL(string: video.avatar ?? ""), placeholderImage: UIImage(named: "profilePlaceholder"), completed: nil)
        cell.nameLbl.text = video.username
    }
    
    @objc func followBtnTapped(_ sender: UIButton) {
        print("Follow Button tapped at \(sender.tag)")
                
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        // Update the cell directly
        if let cell = searchTblView.cellForRow(at: IndexPath(item: sender.tag, section: 0)) as? ProfileTableViewCell {
            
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
        }
        
        // Construct API URL
        guard let userID = profileData?.id else { return }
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
                        self.updateFollowButton(index: sender.tag, labelText: "Following")
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        self.updateFollowButton(index: sender.tag, labelText: "Follow")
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
                    sender.isEnabled = true
                }
            }
        }
    }
    
    /// Updates the follow label text
    private func updateFollowButton(index: Int, labelText: String) {
        
        if let cell = searchTblView.cellForRow(at: IndexPath(item: index, section: 0)) as? ProfileTableViewCell {
            cell.followLbl.text = labelText
            if labelText == "Follow" {
                cell.followLbl.textColor = .white
                cell.followContView.backgroundColor = .clear
            } else {
                cell.followLbl.textColor = .black
                cell.followContView.backgroundColor = .white
            }
        }
    }
}

extension DiscoverViewController: ReelSelectionDelegate {
    
    func didSelectReel(_ reel: [Reel], selectedIndex: IndexPath) {
        
        var updatedReels = reel
        
        // Move the selected reel to the first position
        let selectedReel = updatedReels.remove(at: selectedIndex.item)
        updatedReels.insert(selectedReel, at: 0)
        
        print("Selected Reel Name: \(reel[selectedIndex.item].title ?? "nil")")
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
            vc.reels = updatedReels
            vc.playReelID = reel[selectedIndex.item].videoID
            vc.currentPlayingIndex = selectedIndex
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}

struct SearchProfile: Codable {
    let id: Int?
    let username, email, gender: String?
    let isPassword: Int?
    let firstName, lastName, age: String?
    let phone: Int?
    let channelName: String?
    let avatar, cover: String?
    let likes, dislikes, commentsCount, views: Int?
    let followers: Int?
}

struct SearchVideos: Codable {
    let videoID: Int?
    let title, channelName, description: String?
    let videoLocation: String?
    let thumbnail: String?
    let duration: String?
    let views, isShort, likes, dislikes, commentCount: Int?
    let username: String?
    let userID: Int?
    let avatar: String?
    let time, subscriberCount: Int?
    let allowComments, privacy: Int?
    let currentLocation, videoKey, categoryTitle: String?
    
    enum CodingKeys: String, CodingKey {
        case videoID = "video_id"
        case title, channelName = "channel_name", description, videoLocation = "video_location"
        case thumbnail, duration, views, isShort = "is_short", likes, dislikes, commentCount = "comment_count"
        case username, userID = "user_id", avatar, time, subscriberCount = "subscriber_count"
        case allowComments = "allow_comments", privacy, currentLocation = "current_location", videoKey, categoryTitle
    }
}

struct SectionData: Codable {
    let isMood: Bool
    let profile: [SearchProfile]?
    let listVid: [SearchVideos]?

    enum CodingKeys: String, CodingKey {
        case isMood = "ismood"
        case profile
        case listVid = "listVid"
    }
}
