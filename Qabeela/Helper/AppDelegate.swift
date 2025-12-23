//
//  AppDelegate.swift
//  Qabeela
//
//  Created by macbook pro on 05/06/2024.
//

import UIKit
import IQKeyboardManagerSwift
import Firebase
import FirebaseMessaging
import FirebaseCrashlytics
import FirebaseAnalytics
import Alamofire
import RealmSwift
import GoogleSignIn
import SDWebImage

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    var window: UIWindow?
    let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    
    // Default to portrait orientation
    var restrictRotation: UIInterfaceOrientationMask = .portrait
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
//        for family in UIFont.familyNames {
//            print("Family: \(family)")
//            for fontName in UIFont.fontNames(forFamilyName: family) {
//                print("   Font: \(fontName)")
//            }
//        }
//        
        configureRealmMigration()
        FirebaseApp.configure()
        configureAnalytics()
        configureCrashlytics()
        
        // Clean up expired video files on app launch
        VideoFileManager.shared.cleanupExpiredVideos()
        
        // Check if the app was opened via notification
        if let notificationData = launchOptions?[.remoteNotification] as? [String: AnyObject] {
            handleNotificationTap(userInfo: notificationData)
        }
        
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            
            Messaging.messaging().delegate = self
            registerForPushNotifications()
            
            UNUserNotificationCenter.current().delegate = self
            
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                if settings.authorizationStatus != .authorized {
                    print("Notifications are not authorized.")
                } else {
                    print("Notifications are authorized.")
                }
            }
            
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
                if let error = error {
                    print("Authorization error: \(error.localizedDescription)")
                }
                print("Notification permissions granted: \(granted)")
            }
            
            application.registerForRemoteNotifications()
        }
        // Enable IQKeyboardManager
        IQKeyboardManager.shared.isEnabled = true
        
        //It will monitor the internet status
        NetworkMonitor.shared.startMonitoring()
        
        // Check if the user is logged in
        //        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
        //            // Load the MainTabbar storyboard
        //            let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
        //
        //            // Check if the initial view controller can be instantiated
        //            if let initialViewController = storyboard.instantiateInitialViewController() {
        //                // Set the root view controller and make the window key and visible
        //                window?.rootViewController = initialViewController
        //                window?.makeKeyAndVisible()
        //                print("Window rootViewController set and window made key and visible")
        //            } else {
        //                print("Could not instantiate initial view controller from MainTabBar storyboard")
        //            }
        //        }
        
        self.checkAppVersion()
        return true
    }
    
    func checkAppVersion() {
        guard let bundleId = Bundle.main.bundleIdentifier,
              let url = URL(string: "https://itunes.apple.com/lookup?bundleId=\(bundleId)") else { return }
        
        URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data = data, error == nil else { return }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let results = json["results"] as? [[String: Any]],
               let appStoreVersion = results.first?["version"] as? String,
               let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                
                if appStoreVersion.compare(currentVersion, options: .numeric) == .orderedDescending {
                    DispatchQueue.main.async {
                        self.promptToUpdate()
                    }
                }
            }
        }.resume()
    }
    
    func promptToUpdate() {
        let alert = UIAlertController(title: "Update Available",
                                      message: "A newer version of this app is available. Please update to continue.",
                                      preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Update", style: .default, handler: { _ in
            if let url = URL(string: "https://apps.apple.com/app/idYOUR_APP_ID") {
                UIApplication.shared.open(url)
            }
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            rootVC.present(alert, animated: true)
        }
    }
    
    
    private func configureRealmMigration() {
        let config = Realm.Configuration(
            schemaVersion: 5, // Increment to handle MediaRecord persistentFilePath and expirationDate
            migrationBlock: { migration, oldSchemaVersion in
                // Migration for NotificationRecord (version 4)
                if oldSchemaVersion < 4 {
                    migration.enumerateObjects(ofType: NotificationRecord.className()) { _, newObject in
                        newObject?["thumbnailImg"] = "" // Set default value for the new property
                    }
                }
                
                // Migration for MediaRecord persistentFilePath and expirationDate (version 5)
                if oldSchemaVersion < 5 {
                    migration.enumerateObjects(ofType: MediaRecord.className()) { oldObject, newObject in
                        // Set default empty string for persistentFilePath
                        newObject?["persistentFilePath"] = ""
                        
                        // Set expiration date - 1 week from creation date if createdAt exists, otherwise 1 week from now
                        if let createdAt = oldObject?["createdAt"] as? Date {
                            newObject?["expirationDate"] = createdAt.addingTimeInterval(7 * 24 * 60 * 60)
                        } else {
                            newObject?["expirationDate"] = Date().addingTimeInterval(7 * 24 * 60 * 60)
                        }
                    }
                }
            }
        )
        Realm.Configuration.defaultConfiguration = config
    }
    
    // MARK: - Configure Crashlytics
    private func configureCrashlytics() {
        // Enable Firebase Crashlytics collection
        Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(true)
        
        // Attach user context if available
        if let userIdInt = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int {
            Crashlytics.crashlytics().setUserID("\(userIdInt)")
        } else if let userIdString = UserDefaults.standard.value(forKey: Constants().kUserID) as? String {
            Crashlytics.crashlytics().setUserID(userIdString)
        }
        
        // App version info
        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
            Crashlytics.crashlytics().setCustomValue(version, forKey: "app_version")
        }
        if let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
            Crashlytics.crashlytics().setCustomValue(build, forKey: "build_number")
        }
    }

    // MARK: - Configure Analytics
    private func configureAnalytics() {
        Analytics.setAnalyticsCollectionEnabled(true)
    }
    
    // MARK: - Memory Management
    
    func applicationDidEnterBackground(_ application: UIApplication) {
        // Clean up resources when app enters background
        cleanupMemory()
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        // Final cleanup before app terminates
        cleanupMemory()
    }
    
    func applicationDidReceiveMemoryWarning(_ application: UIApplication) {
        // Handle memory warnings
        cleanupMemory()
        
        // Clear image caches
        SDImageCache.shared.clearMemory()
        SDImageCache.shared.clearDisk()
        
        // Clean up expired videos
        VideoFileManager.shared.cleanupExpiredVideos()
    }
    
    // MARK: - Deep Linking
    
    /// Handles URL schemes and Universal Links
    /// Also handles Google Sign-In URLs
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        // Check if it's a Google Sign-In URL
        if GIDSignIn.sharedInstance.handle(url) {
            return true
        }
        
        // Handle deep links
        return handleDeepLink(url: url)
    }
    
    /// Handles Universal Links continuation
    func application(_ application: UIApplication, continue userActivity: NSUserActivity, restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              let url = userActivity.webpageURL else {
            return false
        }
        return handleDeepLink(url: url)
    }
    
    /// Handles deep link URL
    private func handleDeepLink(url: URL) -> Bool {
        print("🔗 Deep link received: \(url.absoluteString)")
        
        // Check if URL is from qabeelah.com
        guard url.host == "qabeelah.com" || url.host == "www.qabeelah.com" else {
            print("⚠️ URL host not recognized: \(url.host ?? "nil")")
            return false
        }
        
        // Parse video key from URL
        if let videoKey = DeepLinkHandler.shared.parseVideoKey(from: url) {
            // Delay handling to ensure app is fully loaded
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                DeepLinkHandler.shared.handleVideoDeepLink(videoKey: videoKey)
            }
            return true
        }
        
        print("⚠️ Could not parse video key from URL: \(url.absoluteString)")
        return false
    }
    
    private func cleanupMemory() {
        // Cancel all ongoing uploads to free URLSession resources
        UploadService.shared.cancelAllUploads()
        
        // Clean up expired videos
        VideoFileManager.shared.cleanupExpiredVideos()
        
        // Clear image cache
        SDImageCache.shared.clearMemory()
    }
    
    func registerForPushNotifications() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            print("Permission granted: \(granted)")
            guard granted else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }
    
    // Handle Google Sign-In URL
//    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
//        return GIDSignIn.sharedInstance.handle(url)
//    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        return restrictRotation
    }
    
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: any Error) {
        print("Error in notification: \(error)")
    }
    
    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        print("Received notification: \(userInfo)")
        handleNotificationTap(userInfo: userInfo)
        completionHandler(.newData)
    }
    
    // Function to handle navigation based on notification data
    func handleNotificationTap(userInfo: [AnyHashable: Any]) {
        print("User Info for tapped notification \(userInfo)")
        guard let type = userInfo["type"] as? String else { return }
        let videoID = userInfo["video_id"] as? String
        let userID = userInfo["user_id"] as? String
        
        DispatchQueue.main.async {
            
            //            if let rootVC = self.window?.rootViewController as? UINavigationController {
            //                if type == "like" || type == "comment" {
            //                    let reelsVC = ReelsPlayerViewController()
            //                    reelsVC.selectedVideoID = videoID // Pass the video ID
            //                    rootVC.pushViewController(reelsVC, animated: true)
            //                } else if type == "follow" || type == "unfollow" {
            //                    let profileVC = UserProfileViewController()
            //                    profileVC.userID = userID // Pass the user ID
            //                    rootVC.pushViewController(profileVC, animated: true)
            //                }
            //            }
        }
    }
    
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              let url = userActivity.webpageURL else { return }
        
        handleUniversalLink(url: url)
    }
    
    private func handleUniversalLink(url: URL) {
        // Same logic as AppDelegate
        let pathComponents = url.pathComponents
        
        if pathComponents.count >= 3 && pathComponents[1] == "v" {
            let videoId = pathComponents[2]
            navigateToVideo(videoId: videoId)
        }
    }
    
    private func navigateToVideo(videoId: String) {
        // Get your main view controller
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first,
              let rootVC = window.rootViewController else { return }
        
        // Example: Present video player
        if let navController = rootVC as? UINavigationController {
            let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
            if let videoVC = storyboard.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                videoVC.currentVideoID = Int(videoId)
                navController.pushViewController(videoVC, animated: true)
            }
        }
        
        // Or if using tab bar controller, switch to appropriate tab first
        // if let tabBarController = rootVC as? UITabBarController {
        //     tabBarController.selectedIndex = 0 // Your video tab index
        //     // Then navigate to video
        // }
    }
    
    func applicationDidBecomeActive(_ application: UIApplication) {
        let systemBadge = UIApplication.shared.applicationIconBadgeNumber
        UserDefaults.standard.set(systemBadge, forKey: "unreadNotificationsCount")
    }
}

extension AppDelegate: MessagingDelegate {
    
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        print("Firebase registration token: \(String(describing: fcmToken))")
        
        let dataDict: [String: String] = ["token": fcmToken ?? ""]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
        // TODO: If necessary send token to application server.
        guard let token = fcmToken else {return}
        let urlString = Constants().kBaseURL + "/firebase_token_api?firebase_token=\(token)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent(), showloading: false) { response in
            print(response as Any)
        }
        // Note: This callback is fired at each app startup and whenever a new token is generated.
    }
    
    func getHeaderContent() -> HTTPHeaders {
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [.authorization(bearerToken: token), .contentType("application/json"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    func getApiResponseWithString(api: String, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: HTTPMethod, header: HTTPHeaders?, showloading:Bool = true, completion:@escaping (((Data) -> Void))) {
        
        if showloading {
            //IdeationProgress.shared.showProgress()
        }
        AF.request(api, method: method, parameters: parameter, encoding: urlEncoding == nil ? jsonEncoding ?? JSONEncoding.default : urlEncoding ?? URLEncoding.default, headers: header).responseJSON(completionHandler: { response in
            switch response.result {
            case .success(let JSON):

                let dic = JSON as? [String: Any] ?? [String: Any]()
                let status = dic["status"] as? String ?? "success"
                let msg = dic["message"] as? String ?? ""
                
                print(api)
                print(dic)
                
                if let httpURLResponse = response.response {
                    if httpURLResponse.statusCode == 401 {
//                        self.showToast(message: "Login session has expired.")
//                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                        return
                    }
                    else if httpURLResponse.statusCode == 500 {
                        print("Error in server communication")
//                        self.showToast(message: "Error in server communication")
                        return
                    }
                }
                
                if status == "success" || status == "1 " || status == "0 " {
                    completion(response.data ?? Data())
                }
                else {
                    print(msg)
//                    self.showToast(message: msg)
                }
            case .failure(let error):
                Loader.shared.hideLoader()
                if let afError = error as? AFError {
                    // Handle Alamofire errors
                    switch afError {
                    case .sessionTaskFailed(let error):
                        if let nsError = error as NSError? {
                            if nsError.domain == NSURLErrorDomain {
                                switch nsError.code {
                                case NSURLErrorNotConnectedToInternet:
                                    print("The Internet connection appears to be offline.")
//                                    self.showToast(message: "The Internet connection appears to be offline.")
                                case NSURLErrorTimedOut:
                                    print("The request timed out. Please try again later.")
//                                    self.showToast(message: "The request timed out. Please try again later.")
                                default:
                                    print("An error occurred: \(error.localizedDescription)")
//                                    self.showToast(message: "Error: \(error.localizedDescription)")
                                }
                            } else {
                                // Handle other types of errors, such as HTTP status codes
                                if let statusCode = response.response?.statusCode {
                                    switch statusCode {
                                    case 401:
                                        print("Your session has expired. Please log in again.")
//                                        self.showToast(message: "Login session has expired")
//                                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                                    case 500:
                                        print("Internal Server Error. Please try again later.")
//                                        self.showToast(message: "Internal Server Error. Please try again later.")
                                    case 400...499:
                                        print("An error occurred: \(error.localizedDescription)")
//                                        self.showToast(message: "Error: \(error.localizedDescription)")
                                    default:
                                        print("An unexpected error occurred. Please try again later.")
//                                        self.showToast(message: "An unexpected error occurred. Please try again later.")
                                    }
                                } else {
                                    print("Unknown")
//                                    self.showToast(message: "Unknown Error")
                                }
                            }
                        }
                    default:
                        // Handle other Alamofire errors
                        if error.localizedDescription == "JSON could not be serialized because of error:\nThe data couldn’t be read because it isn’t in the correct format." {
//                            self.showToast(message: "Something went wrong please try again")
                        } else {
//                            self.showToast(message: "Error: \(error.localizedDescription)")
                        }
                    }
                } else {
                    // Handle other types of errors
                    print("An error occurred: \(error.localizedDescription)")
//                    self.showToast(message: "Error: \(error.localizedDescription)")
                }
                print("Failure \(error)")
            }
        })
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        
        print("willPresent notification: UNNotification")
        print("Notification received in foreground")
        print("Request: \(notification.request)")
        print("Content: \(notification.request.content)")
        print("UserInfo: \(notification.request.content.userInfo)")
        
        // Extract data from userInfo
        let userInfo = notification.request.content.userInfo
        guard let aps = userInfo["aps"] as? [String: Any],
              let alert = aps["alert"] as? [String: String],
              let title = alert["title"],
              let body = alert["body"] else {
            completionHandler([.banner, .badge, .sound]) // Default handling if parsing fails
            return
        }
        
        // Additional custom keys
        let videoId = userInfo["video_id"] as? String ?? ""
        let username = userInfo["username"] as? String ?? ""
        let userImage = userInfo["user_image"] as? String ?? ""
        let thumbnailImg = (userInfo["fcm_options"] as? [String: Any])?["image"] as? String ?? ""
        let userId = userInfo["user_id"] as? String ?? ""
        
        // Save to Realm
        let notificationModel = NotificationRecord()
        notificationModel.id = UUID().uuidString // Generate a unique ID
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
        
        // Show the notification
        completionHandler([.banner, .badge, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        print("didReceive response: UNNotificationResponse: \(response)")
        // Handle user's response to the notification
//        handleNotificationTap(userInfo: response)
        completionHandler()
    }
}
