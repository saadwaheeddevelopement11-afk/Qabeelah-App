//
//  NotificationNavigationHelper.swift
//  Qabeela
//
//  Created on 23/01/2026.
//

import UIKit
import RealmSwift

class NotificationNavigationHelper {
    
    static let shared = NotificationNavigationHelper()
    
    private init() {}
    
    // MARK: - Handle Notification Tap
    func handleNotificationTap(userInfo: [AnyHashable: Any]) {
        print("User Info for tapped notification \(userInfo)")
        
        // Get video_id from userInfo - it could be String or Int
        var videoID: Int?
        if let videoIdString = userInfo["video_id"] as? String, !videoIdString.isEmpty {
            videoID = Int(videoIdString)
        } else if let videoIdInt = userInfo["video_id"] as? Int {
            videoID = videoIdInt
        }
        
        // Get type if available (optional)
        let type = userInfo["type"] as? String
        
        // If we have a video_id, treat it as a video-related notification and navigate
        if let videoId = videoID {
            // Check if type exists and is video-related, or if type doesn't exist but video_id does
            if type == nil || type == "like" || type == "comment" || type == "liked_ur_video" || type == "commented_ur_video" || type == "replied_2ur_comment" {
                getVideoAndNavigate(videoId: videoId)
            } else {
                print("Notification type '\(type ?? "nil")' is not a video-related type, but video_id exists. Navigating anyway.")
                getVideoAndNavigate(videoId: videoId)
            }
        } else if let type = type, (type == "follow" || type == "unfollow" || type == "subscribed_u" || type == "unsubscribed_u") {
            // Handle profile navigation if needed (only if type is explicitly follow/unfollow and no video_id)
            let userID = userInfo["user_id"] as? Int ?? (userInfo["user_id"] as? String).flatMap { Int($0) }
            // Profile navigation can be implemented here if needed
            print("Follow/unfollow notification - user_id: \(userID?.description ?? "nil")")
        } else {
            print("No video_id found in notification and type is not handled: \(type ?? "nil")")
        }
    }
    
    // MARK: - Get Video and Navigate
    private func getVideoAndNavigate(videoId: Int) {
        let apiUrl = Constants().kBaseURL + "/videos?video_id=\(videoId)"
        
        // Get AppDelegate instance to use its network method
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            print("⚠️ Could not get AppDelegate instance")
            return
        }
        
        appDelegate.getApiResponseWithString(
            api: apiUrl,
            querUrl: nil,
            parameter: nil,
            urlEncoding: nil,
            jsonEncoding: .default,
            method: .get,
            header: appDelegate.getHeaderContent(),
            showloading: false
        ) { [weak self] response in
            guard let self = self else { return }
            
            // Parse the video data
            let videos = self.parseJSON(data: response)
            
            DispatchQueue.main.async {
                guard let video = videos.first else {
                    print("No video found for video_id: \(videoId)")
                    return
                }
                
                // Check if it's a reel (isShort == 1) or regular video
                if video.isShort == 1 {
                    // Navigate to SelectedReelsPlayerViewController for reels
                    self.navigateToReelsPlayer(videoId: videoId, video: video, response: response)
                } else {
                    // Navigate to VideoPlayerViewController for regular videos
                    self.navigateToVideoPlayer(video: video)
                }
            }
        }
    }
    
    // MARK: - Navigate to Reels Player
    private func navigateToReelsPlayer(videoId: Int, video: Video, response: Data) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootVC = window.rootViewController else {
            print("Could not get root view controller")
            return
        }
        
        // Get the navigation controller - could be direct or from tab bar
        var navController: UINavigationController?
        
        if let nav = rootVC as? UINavigationController {
            navController = nav
        } else if let tabBar = rootVC as? UITabBarController,
                  let selectedNav = tabBar.selectedViewController as? UINavigationController {
            navController = selectedNav
        } else if let nav = rootVC.presentedViewController as? UINavigationController {
            navController = nav
        }
        
        guard let nav = navController else {
            print("Could not find navigation controller")
            return
        }
        
        // Parse reels from response
        let reels = parseReels(data: response) ?? []
        
        // Get storyboard
        let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
        if let reelsVC = storyboard.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
            reelsVC.reels = reels
            reelsVC.playReelID = videoId
            reelsVC.currentPlayingIndex = IndexPath(item: 0, section: 0)
            reelsVC.currentPage = 1
            
            // Create paginated reels if we have reels from the response
            if !reels.isEmpty {
                let paginatedReels = PaginatedReels(
                    currentPageNo: 1,
                    perPageRecord: 10,
                    totalRecord: reels.count,
                    totalPages: 1,
                    data: reels
                )
                reelsVC.paginatedReels = paginatedReels
                reelsVC.areReelsLoaded = true
            } else {
                // If no reels in response, the view controller will load them from API
                // and use playReelID to scroll to the correct one
                reelsVC.areReelsLoaded = false
            }
            
            nav.pushViewController(reelsVC, animated: true)
        }
    }
    
    // MARK: - Navigate to Video Player
    private func navigateToVideoPlayer(video: Video) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootVC = window.rootViewController else {
            print("Could not get root view controller")
            return
        }
        
        // Get the navigation controller - could be direct or from tab bar
        var navController: UINavigationController?
        
        if let nav = rootVC as? UINavigationController {
            navController = nav
        } else if let tabBar = rootVC as? UITabBarController,
                  let selectedNav = tabBar.selectedViewController as? UINavigationController {
            navController = selectedNav
        } else if let nav = rootVC.presentedViewController as? UINavigationController {
            navController = nav
        }
        
        guard let nav = navController else {
            print("Could not find navigation controller")
            return
        }
        
        // Get storyboard
        let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
        if let videoPlayerVC = storyboard.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
            videoPlayerVC.selectedVideo = video
            videoPlayerVC.currentVideoID = video.videoID
            
            // Stop PiP if active
            if let storedVC = storedPlayerVC,
               let pipController = storedVC.pipController,
               pipController.isPictureInPictureActive {
                pipController.stopPictureInPicture()
            }
            
            nav.pushViewController(videoPlayerVC, animated: true)
        }
    }
    
    // MARK: - Parse JSON Video Data
    private func parseJSON(data: Data) -> [Video] {
        let decoder = JSONDecoder()
        do {
            let videos = try decoder.decode([Video].self, from: data)
            return videos
        } catch {
            print("Error parsing video JSON: \(error)")
            return []
        }
    }
    
    // MARK: - Parse Reels Data
    private func parseReels(data: Data) -> [Reel]? {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode([Reel].self, from: data)
            return reels
        } catch {
            print("Error parsing reels JSON: \(error)")
            return nil
        }
    }
    
    // MARK: - Save Notification to Realm
    func saveNotificationToRealm(userInfo: [AnyHashable: Any]) {
        var title = ""
        var body = ""
        
        // Try to extract from APS format (Firebase/standard format)
        if let aps = userInfo["aps"] as? [String: Any],
           let alert = aps["alert"] as? [String: String] {
            title = alert["title"] ?? ""
            body = alert["body"] ?? ""
        }
        
        // Try OneSignal format if APS didn't work
        if title.isEmpty {
            if let titleString = userInfo["title"] as? String {
                title = titleString
            } else if let headings = userInfo["headings"] as? [String: Any],
                      let enHeading = headings["en"] as? String {
                title = enHeading
            }
        }
        
        if body.isEmpty {
            if let bodyString = userInfo["body"] as? String {
                body = bodyString
            } else if let contents = userInfo["contents"] as? [String: Any],
                      let enContent = contents["en"] as? String {
                body = enContent
            }
        }
        
        // If still no title/body, skip saving
        guard !title.isEmpty || !body.isEmpty else {
            print("Could not extract title/body from notification")
            return
        }
        
        // Additional custom keys
        let videoId = userInfo["video_id"] as? String ?? ""
        let username = userInfo["username"] as? String ?? ""
        let userImage = userInfo["user_image"] as? String ?? ""
        var thumbnailImg = ""
        if let fcmOptions = userInfo["fcm_options"] as? [String: Any],
           let image = fcmOptions["image"] as? String {
            thumbnailImg = image
        } else if let bigPicture = userInfo["big_picture"] as? String {
            thumbnailImg = bigPicture
        } else if let thumbnail = userInfo["thumbnailImg"] as? String {
            thumbnailImg = thumbnail
        }
        let userId = userInfo["user_id"] as? String ?? ""
        
        // Save to Realm
        let notificationModel = NotificationRecord()
        notificationModel.id = UUID().uuidString
        notificationModel.title = title
        notificationModel.body = body
        notificationModel.videoId = videoId
        notificationModel.username = username
        notificationModel.userImage = userImage
        notificationModel.thumbnailImg = thumbnailImg
        notificationModel.userId = userId
        
        // Write to Realm
        do {
            let realm = try Realm()
            try realm.write {
                realm.add(notificationModel)
            }
            print("Notification saved to Realm successfully!")
        } catch {
            print("Error saving notification to Realm: \(error.localizedDescription)")
        }
    }
}
