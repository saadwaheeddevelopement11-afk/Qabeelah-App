//
//  VideoPlayerNetwork.swift
//  Qabeela
//
//  Created by macbook pro on 20/02/2025.
//

import UIKit

extension VideoPlayerViewController {
    
    //MARK: - API Calls
    func videosLikedByUser() {
        let phoneNo = UserDefaults.standard.integer(forKey: Constants().kPhone)
        let urlString = Constants().kBaseURL1 + "/api/videos_liked_by_user?phone=\(phoneNo)"
        
        self.getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            do {
                // Decode the response as an array of integers
                let likedVideos = try JSONDecoder().decode([Int].self, from: response)
                
                // Update the global manager and persist the data
                LikedVideosManager.shared.updateLikedVideos(with: likedVideos)

                // Check if the selected video is liked
                if let selectedVideoID = self.selectedVideo?.videoID, LikedVideosManager.shared.isVideoLiked(videoID: selectedVideoID) {
                    print("Video with ID \(selectedVideoID) is liked by you.")
                    self.likeImg.image = UIImage(named: "likedIcon")
                } else {
                    if let selectedVideoID = self.selectedVideo?.videoID {
                        print("Video with ID \(selectedVideoID) is not liked by you.")
                        self.likeImg.image = UIImage(named: "Unliked")
                    } else {
                        print("No selected video.")
                    }
                }
            } catch {
                self.handleDecodingError(error)
            }
        }
    }
    
    func getRelatedVideos(videoId: Int) {
        
        // Guard against duplicate requests
        guard !isFetchingRelatedVideos, currentVideoID != videoId else {
            return
        }
        
        isFetchingRelatedVideos = true
        currentVideoID = videoId
        
        print("Selected Video ID: \(videoId)")
        let urlString = Constants().kBaseURL1 + "/api/related_videos/\(videoId)"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            
            defer {
                self.isFetchingRelatedVideos = false
            }
            
            print(response as Any)
            
            // Parse the response data
            let allRelatedVideos = self.parseJSON(data: response)
            
            // Filter out the video with the same videoID and shuffle the result
            self.relatedVideos = allRelatedVideos
                .filter { $0.videoID != videoId }
                .shuffled()
            
            self.loadVideosWatchDurations(videos: self.relatedVideos) { [weak self] updatedVideos in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.relatedVideos = updatedVideos
                    self.videosTblView.reloadData()
                    
                    // **Scroll to the top after data is loaded**
                    self.scrollToTop()
                }
            }
            
            // Reload the table view on the main thread
            DispatchQueue.main.async {
                self.videosTblView.reloadData()
                self.scrollToTop() // Ensure scrolling after reload
            }
        }
    }
    
    func scrollToTop() {
        DispatchQueue.main.async {
            if self.videosTblView.numberOfSections > 0,
               self.videosTblView.numberOfRows(inSection: 0) > 0 {
                let indexPath = IndexPath(row: 0, section: 0)
                self.videosTblView.scrollToRow(at: indexPath, at: .top, animated: false)
            } else {
                self.videosTblView.setContentOffset(CGPoint(x: 0, y: 0), animated: false)
            }
        }
    }
    
    /// Optimized function to track video views silently in the background
    /// This runs on a background queue and doesn't block or disturb the UI
    /// Only tracks view if the video hasn't been viewed by this user before
    func setView(videoId: Int) {
        // Validate video ID
        guard videoId > 0 else {
            print("⚠️ Invalid video ID for view tracking: \(videoId)")
            return
        }
        
        // Check if video has already been viewed by this user
        if ViewTracker.shared.hasVideoBeenViewed(videoId: videoId) {
            print("ℹ️ Video ID \(videoId) already viewed by this user. Skipping view tracking.")
            return
        }
        
        // Run on background queue with low priority to not disturb UI
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            
            // Construct URL using the base URL constant
            let urlString = Constants().kBaseURL1 + "/api/set_views?video_id=\(videoId)"
            
            // Get headers on background thread
            let headers = self.getHeaderContent()
            
            // Make the API call silently - no UI updates, no error messages
            self.getApiResponseWithString(
                api: urlString,
                querUrl: nil,
                parameter: nil,
                urlEncoding: nil,
                jsonEncoding: .default,
                method: .post,
                header: headers
            ) { response in
                // Silently handle response - no UI updates needed
                // Just log for debugging purposes
                do {
                    let videoStats = try JSONDecoder().decode(VideoStats.self, from: response)
                    print("✅ View tracked successfully for video ID: \(videoId), new views: \(videoStats.new_views ?? 0)")
                    
                    // Mark video as viewed after successful API call
                    ViewTracker.shared.markVideoAsViewed(videoId: videoId)
                } catch {
                    // Silent error handling - don't disturb user with errors
                    print("⚠️ Failed to decode view tracking response for video ID: \(videoId) - \(error.localizedDescription)")
                }
            }
        }
    }
    
    func FollowAPI(sender: UIButton) {
        // Construct API URL
        guard let userID = selectedVideo?.userID else { return }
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
                        self.updateFollowButton(labelText: "Following")
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        self.updateFollowButton(labelText: "Follow")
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
    private func updateFollowButton(labelText: String) {
        followLbl.text = labelText
        
        if labelText == "Follow" {
            followLbl.textColor = .white
            followContView.backgroundColor = .clear
        } else {
            followLbl.textColor = .black
            followContView.backgroundColor = .white
        }
    }
    
    func sendLikeStatusToServer(reelID: Int, isLiked: Bool) {
        
        let params = [
            "user_id": UserDefaults.standard.integer(forKey: Constants().kUserID),
            "video_id": reelID,
            "type": isLiked ? 1 : 2 // 1 for like, 2 for dislike
        ] as [String: Any]
        
        getAPIResponse(api: .setLikeDislike, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { data in
            
            // Attempt to convert the response data to JSON
            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                   let status = json["status"] as? Bool,
                   let isLike = json["islike"] as? Int,
                   let dislike = json["dislike"] as? Int,
                   let likesCount = json["like_count"] as? Int,
                   let disLikeCount = json["dislike_count"] as? Int,
                   let message = json["message"] as? String {
                    
                    if status {
                        // Successfully updated like/dislike status
                        if isLiked {
                            if isLike == 1 {
                                print("Successfully liked the video")
                            } else {
                                print("Like removed")
                            }
                        } else {
                            if dislike == 1 {
                                print("Successfully disliked the video")
                            } else {
                                print("Dislike removed")
                            }
                        }
                        
                        // Notify UI of success (update like/dislike states)
                        DispatchQueue.main.async {
                            self.updateLikeDislikeState(isLiked: isLiked, isLike: isLike, dislike: dislike)
                            let likeImageName = isLike == 1 ? "likedIcon" : "Unliked"
                            let disLikeImageName = dislike == 1 ? "dislikeIcon" : "UnDislikeIcon"
                            self.likeImg.image = UIImage(named: likeImageName)
                            self.disLikeImg.image = UIImage(named: disLikeImageName)
                            self.likesLbl.text = self.formatNumbers(likesCount)
                            self.dislikesLbl.text = self.formatNumbers(disLikeCount)
                        }
                    } else {
                        // Server returned failure
                        print("Failed with message: \(message)")
                        DispatchQueue.main.async {
                            self.revertLikeState()
                        }
                    }
                } else {
                    // Handle unexpected response format
                    print("Unexpected response format")
                    DispatchQueue.main.async {
                        self.revertLikeState()
                    }
                }
            } catch let error {
                // Handle error in converting data to JSON
                print("Error parsing response: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self.revertLikeState()
                }
            }
        }
    }
    
    //MARK: - Set Watch Later
    func setWatchLaterVideo(videoId: Int, action: String) {
        let urlString = Constants().kBaseURL1 + "/api/watch_later?video_id=\(videoId)&add_remove=\(action)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            print(response as Any)
            self.handleWatchLaterResponse(data: response)
        }
    }
    
    func handleWatchLaterResponse(data: Data) {
        do {
            if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                let videoId = self.selectedVideo?.videoID ?? 0
                var watchLaterList = getSavedWatchLaterVideos()
                
                // Handle 'detail' key responses
                if let detail = json["detail"] as? String {
                    switch detail {
                    case "Video already in watch later list":
                        print("Action: Video is already in the watch later list.")
                        showToast(message: detail)
                        if !watchLaterList.contains(videoId) {
                            watchLaterList.append(videoId)
                        }
                        
                    case "Video not found in watch later list":
                        print("Action: Video is not in the watch later list.")
                        showToast(message: detail)
                        watchLaterList.removeAll { $0 == videoId }
                        
                    default:
                        print("Unhandled detail response: \(detail)")
                        showToast(message: "Unexpected response.")
                    }
                }
                // Handle 'message' and 'status' responses
                else if let message = json["message"] as? String, let status = json["status"] as? Bool {
                    if status {
                        switch message {
                        case "Video added to watch later successfully":
                            print("Action: Video added to watch later.")
                            showToast(message: message)
                            if !watchLaterList.contains(videoId) {
                                watchLaterList.append(videoId)
                            }

                        case "Video removed from watch later successfully":
                            print("Action: Video removed from watch later.")
                            showToast(message: message)
                            watchLaterList.removeAll { $0 == videoId }

                        default:
                            print("Unhandled message response: \(message)")
                            showToast(message: "Unexpected response.")
                        }
                    } else {
                        print("Status is false. Unhandled message: \(message)")
                        showToast(message: "Unexpected error occurred.")
                    }
                } else {
                    print("Unexpected response structure.")
                    showToast(message: "Unexpected response from the server.")
                }
                
                // Save the updated list in UserDefaults
                UserDefaults.standard.set(watchLaterList, forKey: "WatchLaterList")
                UserDefaults.standard.synchronize()
                
                // Update UI
                updateWatchLaterUI()
                
            } else {
                print("Unexpected response structure.")
                showToast(message: "Unexpected response from the server.")
            }
        } catch {
            handleDecodingError(error)
            showToast(message: "Error decoding server response.")
        }
    }
}
