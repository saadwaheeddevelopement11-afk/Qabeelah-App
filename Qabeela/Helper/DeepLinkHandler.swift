//
//  DeepLinkHandler.swift
//  Qabeela
//
//  Created for handling deep links
//

import UIKit

class DeepLinkHandler {
    
    static let shared = DeepLinkHandler()
    
    private init() {}
    
    // MARK: - Parse Video Key from URL
    
    /// Extracts video key from deep link URL
    /// - Parameter url: The deep link URL (e.g., https://qabeelah.com/v/njAYNVirBGttvXm)
    /// - Returns: Video key if found, nil otherwise
    func parseVideoKey(from url: URL) -> String? {
        // Expected format: https://qabeelah.com/v/{videoKey}
        let pathComponents = url.pathComponents
        
        // Check if path matches /v/{videoKey}
        if pathComponents.count >= 2 && pathComponents[1] == "v" {
            if pathComponents.count >= 3 {
                return pathComponents[2]
            }
        }
        
        return nil
    }
    
    // MARK: - Parse Profile User ID from URL
    
    /// Extracts user ID from profile deep link URL
    /// - Parameter url: The deep link URL (e.g., https://qabeelah.com/channel/4510)
    /// - Returns: User ID if found, nil otherwise
    func parseProfileUserID(from url: URL) -> Int? {
        // Expected format: https://qabeelah.com/channel/{userID}
        let pathComponents = url.pathComponents
        
        // Check if path matches /channel/{userID}
        if pathComponents.count >= 2 && pathComponents[1] == "channel" {
            if pathComponents.count >= 3 {
                return Int(pathComponents[2])
            }
        }
        
        return nil
    }
    
    // MARK: - Handle Deep Link
    
    /// Main method to handle any deep link URL
    /// - Parameter url: The deep link URL
    func handleDeepLink(url: URL) {
        print("🔗 Handling deep link: \(url.absoluteString)")
        
        // Check if it's a video link
        if let videoKey = parseVideoKey(from: url) {
            handleVideoDeepLink(videoKey: videoKey)
            return
        }
        
        // Check if it's a profile link
        if let userID = parseProfileUserID(from: url) {
            handleProfileDeepLink(userID: userID)
            return
        }
        
        print("⚠️ Unknown deep link format: \(url.absoluteString)")
    }
    
    /// Handles deep link by fetching video and navigating to player
    /// - Parameter videoKey: The video key from the URL
    func handleVideoDeepLink(videoKey: String) {
        print("🔗 Handling deep link for video key: \(videoKey)")
        
        // Get the root view controller - try multiple ways to ensure we get it
        var rootViewController: UIViewController?
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first(where: { $0.isKeyWindow }) {
            rootViewController = window.rootViewController
        } else if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = windowScene.windows.first {
            rootViewController = window.rootViewController
        } else if let appDelegate = UIApplication.shared.delegate as? AppDelegate,
                  let window = appDelegate.window {
            rootViewController = window.rootViewController
        }
        
        guard let rootVC = rootViewController else {
            print("⚠️ Could not get root view controller. Will retry after delay.")
            // Retry after a short delay to allow app to fully load
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.handleVideoDeepLink(videoKey: videoKey)
            }
            return
        }
        
        // Find the topmost view controller
        let topViewController = getTopViewController(from: rootVC)
        
        // Fetch video by video key (works even if user is not logged in)
        fetchVideoByKey(videoKey: videoKey, presentingViewController: topViewController)
    }
    
    // MARK: - Fetch Video by Key
    
    /// Fetches video data using video key and navigates to player
    /// - Parameters:
    ///   - videoKey: The video key
    ///   - presentingViewController: The view controller to present from
    private func fetchVideoByKey(videoKey: String, presentingViewController: UIViewController?) {
        guard let presentingVC = presentingViewController else {
            print("⚠️ No presenting view controller")
            return
        }
        
        Loader.shared.showLoader(on: presentingVC.view)
        
        // URL encode the video key to handle special characters
        guard let encodedVideoKey = videoKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            print("⚠️ Failed to encode video key: \(videoKey)")
            DispatchQueue.main.async {
                Loader.shared.hideLoader()
                self.showErrorAlert(on: presentingVC, message: "Invalid video link.")
            }
            return
        }
        
        // Try fetching by video_key parameter
        let apiUrl = Constants().kBaseURL + "/video_by_key?video_key=\(encodedVideoKey)"
        print("🔗 Fetching video from: \(apiUrl)")
        
        guard let url = URL(string: apiUrl) else {
            print("⚠️ Invalid API URL: \(apiUrl)")
            DispatchQueue.main.async {
                Loader.shared.hideLoader()
                self.showErrorAlert(on: presentingVC, message: "Invalid video link.")
            }
            return
        }
        
        // Get headers (works even if user is not logged in - token will be empty)
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                Loader.shared.hideLoader()
            }
            
            if let error = error {
                print("⚠️ Error fetching video: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.showErrorAlert(on: presentingVC, message: "Failed to load video. Please try again.")
                }
                return
            }
            
            guard let data = data else {
                print("⚠️ No data received")
                DispatchQueue.main.async {
                    self?.showErrorAlert(on: presentingVC, message: "No video data received.")
                }
                return
            }
            
            // Parse response
            do {
                let decoder = JSONDecoder()
                let videos = try decoder.decode([Video].self, from: data)
                
                guard let video = videos.first else {
                    print("⚠️ No video found for key: \(videoKey)")
                    DispatchQueue.main.async {
                        self?.showErrorAlert(on: presentingVC, message: "Video not found.")
                    }
                    return
                }
                
                DispatchQueue.main.async {
                    self?.navigateToVideoPlayer(video: video, from: presentingVC)
                }
            } catch {
                print("⚠️ Failed to decode video response: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.showErrorAlert(on: presentingVC, message: "Failed to parse video data.")
                }
            }
        }.resume()
    }
    
    // MARK: - Navigate to Video Player
    
    /// Navigates to appropriate video player based on video type
    /// - Parameters:
    ///   - video: The video object
    ///   - from: The presenting view controller
    private func navigateToVideoPlayer(video: Video, from presentingVC: UIViewController) {
        guard let storyboard = presentingVC.storyboard else {
            print("⚠️ No storyboard found")
            return
        }
        
        // Check if it's a reel (isShort == 1) or video (isShort == 0)
        if video.isShort == 1 {
            // Convert Video to Reel and navigate to Reels Player
            let reel = convertVideoToReel(video: video)
            
            if let reelsVC = storyboard.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                // Create a single-item array for the reel
                reelsVC.reels = [reel]
                reelsVC.paginatedReels?.data = [reel]
                reelsVC.currentPlayingIndex = IndexPath(item: 0, section: 0)
                reelsVC.playReelID = reel.videoID
                reelsVC.currentPage = 1
                
                // Get navigation controller
                if let navController = presentingVC.navigationController {
                    navController.pushViewController(reelsVC, animated: true)
                } else {
                    // If no navigation controller, present modally
                    let navController = UINavigationController(rootViewController: reelsVC)
                    presentingVC.present(navController, animated: true)
                }
            }
        } else {
            // Navigate to Video Player
            if let videoPlayerVC = storyboard.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                videoPlayerVC.selectedVideo = video
                VideoPlayerViewController.silenceStoredPlaybackIfNeeded()
                
                // Get navigation controller
                if let navController = presentingVC.navigationController {
                    navController.pushViewController(videoPlayerVC, animated: true)
                } else {
                    // If no navigation controller, present modally
                    let navController = UINavigationController(rootViewController: videoPlayerVC)
                    presentingVC.present(navController, animated: true)
                }
            }
        }
    }
    
    /// Converts a Video object to a Reel object
    /// - Parameter video: The Video object to convert
    /// - Returns: A Reel object
    private func convertVideoToReel(video: Video) -> Reel {
        return Reel(
            videoID: video.videoID,
            title: video.title,
            description: video.description,
            videoLocation: video.videoLocation,
            thumbnail: video.thumbnail,
            duration: video.duration,
            views: video.views,
            likes: video.likes ?? 0,
            dislikes: video.dislikes ?? 0,
            commentsCount: video.commentsCount,
            allowedComments: video.allowedComments,
            username: video.username,
            userID: video.userID,
            avatar: video.avatar,
            time: video.time,
            subscriberCount: video.subscribersCount,
            allowComments: video.allowedComments,
            privacy: video.privacy,
            currentLocation: nil, // Video model doesn't have currentLocation in the same format
            videoKey: video.videoKey,
            isLiked: false,
            isDisLiked: false
        )
    }
    
    // MARK: - Helper Methods
    
    /// Gets the topmost view controller
    private func getTopViewController(from root: UIViewController) -> UIViewController {
        if let presented = root.presentedViewController {
            return getTopViewController(from: presented)
        }
        
        if let nav = root as? UINavigationController {
            return getTopViewController(from: nav.visibleViewController ?? nav)
        }
        
        if let tab = root as? UITabBarController {
            return getTopViewController(from: tab.selectedViewController ?? tab)
        }
        
        return root
    }
    
    // MARK: - Handle Profile Deep Link
    
    /// Handles profile deep link by navigating to ProfileViewController
    /// - Parameter userID: The user ID from the URL
    func handleProfileDeepLink(userID: Int) {
        print("🔗 Handling deep link for profile user ID: \(userID)")
        
        // Check if user is logged in
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {
            print("⚠️ User not logged in. Cannot handle profile deep link.")
            // Optionally, save the deep link to handle after login
            UserDefaults.standard.set(userID, forKey: "pendingDeepLinkProfileUserID")
            return
        }
        
        // Get the root view controller
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootViewController = window.rootViewController else {
            print("⚠️ Could not get root view controller")
            return
        }
        
        // Find the topmost view controller
        let topViewController = getTopViewController(from: rootViewController)
        
        // Navigate to profile
        navigateToProfile(userID: userID, from: topViewController)
    }
    
    // MARK: - Navigate to Profile
    
    /// Navigates to ProfileViewController with the specified user ID
    /// - Parameters:
    ///   - userID: The user ID to display
    ///   - from: The presenting view controller
    private func navigateToProfile(userID: Int, from presentingVC: UIViewController) {
        // Get the storyboard - try MainTabBar first, then Main
        var storyboard: UIStoryboard?
        
        if let tabBarVC = presentingVC.tabBarController {
            storyboard = tabBarVC.storyboard
        } else if let navVC = presentingVC.navigationController {
            storyboard = navVC.storyboard
        } else {
            // Try MainTabBar storyboard first (most common)
            storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
            if storyboard == nil {
                // Fallback to Main storyboard
                storyboard = UIStoryboard(name: "Main", bundle: nil)
            }
        }
        
        guard let storyboard = storyboard else {
            print("⚠️ No storyboard found")
            return
        }
        
        if let profileVC = storyboard.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
            profileVC.isOtherProfile = true
            profileVC.otherUserID = userID
            
            // Get navigation controller
            if let navController = presentingVC.navigationController {
                navController.pushViewController(profileVC, animated: true)
            } else if let tabBarController = presentingVC.tabBarController {
                // If we have a tab bar controller, get its navigation controller
                if let selectedNav = tabBarController.selectedViewController as? UINavigationController {
                    selectedNav.pushViewController(profileVC, animated: true)
                } else {
                    // Create a new navigation controller if needed
                    let navController = UINavigationController(rootViewController: profileVC)
                    tabBarController.present(navController, animated: true)
                }
            } else {
                // If no navigation controller, present modally
                let navController = UINavigationController(rootViewController: profileVC)
                presentingVC.present(navController, animated: true)
            }
        } else {
            print("⚠️ Could not instantiate ProfileViewController")
        }
    }
    
    /// Shows error alert
    private func showErrorAlert(on viewController: UIViewController, message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        viewController.present(alert, animated: true)
    }
}

