//
//  SceneDelegate.swift
//  Qabeela
//
//  Created on 2025.
//

import UIKit
import GoogleSignIn

@available(iOS 13.0, *)
class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
        // If using a storyboard, the `window` property will automatically be set and attached to the scene.
        // This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
        guard let _ = (scene as? UIWindowScene) else { return }

        // Login and logout still use the app delegate to access the scene's window.
        (UIApplication.shared.delegate as? AppDelegate)?.window = window
        
        // Handle deep link if app was opened via URL (custom URL scheme)
        if let urlContext = connectionOptions.urlContexts.first {
            print("🔗 App opened via URL scheme: \(urlContext.url.absoluteString)")
            // Use longer delay when app is launching
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.handleOpenedURL(urlContext.url)
            }
        }
        
        // Handle Universal Links (when app is launched from a link)
        if let userActivity = connectionOptions.userActivities.first,
           userActivity.activityType == NSUserActivityTypeBrowsingWeb,
           let url = userActivity.webpageURL {
            print("🔗 App opened via Universal Link: \(url.absoluteString)")
            // Use longer delay when app is launching to ensure UI is ready
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.handleDeepLink(url: url)
            }
        }
    }
    
    // MARK: - Deep Linking
    
    /// Handles URL when scene opens with URL
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url else { return }
        handleOpenedURL(url)
    }

    private func handleOpenedURL(_ url: URL) {
        if !GIDSignIn.sharedInstance.handle(url) {
            handleDeepLink(url: url)
        }
    }
    
    /// Handles Universal Links continuation
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              let url = userActivity.webpageURL else {
            print("⚠️ Invalid user activity or missing URL")
            return
        }
        
        print("🔗 Universal link received in SceneDelegate: \(url.absoluteString)")
        
        // Check if URL is from qabeelah.com (with or without www)
        let host = url.host?.lowercased() ?? ""
        guard host == "qabeelah.com" || host == "www.qabeelah.com" else {
            print("⚠️ URL host not recognized: \(host)")
            return
        }
        
        // Handle the deep link immediately (iOS expects quick handling)
        handleDeepLink(url: url)
    }
    
    /// Handles deep link URL
    private func handleDeepLink(url: URL) {
        print("🔗 Handling deep link in SceneDelegate: \(url.absoluteString)")
        
        // Check if URL is from qabeelah.com (with or without www)
        let host = url.host?.lowercased() ?? ""
        guard host == "qabeelah.com" || host == "www.qabeelah.com" else {
            print("⚠️ URL host not recognized: \(host)")
            return
        }
        
        // Handle the deep link - use minimal delay when app is already running
        // For app launch, we use longer delay in willConnectTo
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            DeepLinkHandler.shared.handleDeepLink(url: url)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        let systemBadge = UIApplication.shared.applicationIconBadgeNumber
        UserDefaults.standard.set(systemBadge, forKey: "unreadNotificationsCount")
        OneSignalManager.shared.clearBadge()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (for example, an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Called as the scene transitions from the background to the foreground.
        // Use this method to undo the changes made on entering the background.
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
        
        // Clean up memory when entering background
        if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
            appDelegate.applicationDidEnterBackground(UIApplication.shared)
        }
    }
}

