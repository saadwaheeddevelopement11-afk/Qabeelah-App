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
    
    // MARK: - Handle Deep Link
    
    /// Handles deep link by fetching video and navigating to player
    /// - Parameter videoKey: The video key from the URL
    func handleVideoDeepLink(videoKey: String) {
        print("🔗 Handling deep link for video key: \(videoKey)")
        
        // Check if user is logged in
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {
            print("⚠️ User not logged in. Cannot handle deep link.")
            // Optionally, save the deep link to handle after login
            UserDefaults.standard.set(videoKey, forKey: "pendingDeepLinkVideoKey")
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
        
        // Fetch video by video key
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
        
        // Try fetching by video_key parameter
        let apiUrl = Constants().kBaseURL + "/video_by_key?video_key=\(videoKey)"
        
        // Get headers
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: URL(string: apiUrl)!)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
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
    
    /// Shows error alert
    private func showErrorAlert(on viewController: UIViewController, message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        viewController.present(alert, animated: true)
    }
}

