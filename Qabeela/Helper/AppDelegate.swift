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
import FirebasePerformance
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
        
        //Enable Firebase Performance
        Performance.sharedInstance().isDataCollectionEnabled = true
        
        // Check if it's enabled
        if Performance.sharedInstance().isDataCollectionEnabled {
            print("Performance monitoring is enabled")
        }
        
        // Initialize OneSignal using OneSignalManager
        OneSignalManager.shared.initialize(launchOptions: launchOptions)
        
        // Observe upload completion to show global toast
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUploadCompleted(_:)),
            name: .uploadCompleted,
            object: nil
        )
        // When user logs in, send stored Firebase token to server (in case FCM token arrived before login)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidLoginSendFirebaseToken),
            name: NSNotification.Name("UserDidLogin"),
            object: nil
        )
        
        // Clean up expired video files on app launch
        VideoFileManager.shared.cleanupExpiredVideos()
        
        // Check if the app was opened via notification
        if let notificationData = launchOptions?[.remoteNotification] as? [String: AnyObject] {
            NotificationNavigationHelper.shared.handleNotificationTap(userInfo: notificationData)
        }
        
        // Keep Firebase Messaging delegate for backward compatibility if needed
        // But OneSignal will handle the notifications
        UNUserNotificationCenter.current().delegate = self
        Messaging.messaging().delegate = self
        registerForPushNotifications()
        
        // Enable IQKeyboardManager (moves view so focused field is above keyboard)
        IQKeyboardManager.shared.isEnabled = true
        // Show toolbar above keyboard with Previous / Next / Done (Done dismisses keyboard)
        IQKeyboardManager.shared.enableAutoToolbar = true
        // Extra space between keyboard and focused text field so content below stays visible
        IQKeyboardManager.shared.keyboardDistance = 20
        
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
        
        URLSession.shared.dataTask(with: url) { data, response, error in
            // Better error handling
            guard let data = data,
                  error == nil,
                  let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("Failed to check version: \(error?.localizedDescription ?? "Unknown error")")
                return
            }
            
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let firstResult = results.first,
                   let appStoreVersion = firstResult["version"] as? String,
                   let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                   
                    // Get App Store ID from the response
                   let appStoreId = firstResult["trackId"] as? Int {
                    
                    print("Current: \(currentVersion), App Store: \(appStoreVersion)")
                    
                    if appStoreVersion.compare(currentVersion, options: .numeric) == .orderedDescending {
                        DispatchQueue.main.async {
                            // Pass both version and App Store ID
                            self.promptToUpdate(appStoreVersion: appStoreVersion,
                                                appStoreId: String(appStoreId))
                        }
                    }
                } else {
                    print("App not found on App Store or missing data")
                }
            } catch {
                print("JSON parsing error: \(error)")
            }
        }.resume()
    }
    
    func promptToUpdate(appStoreVersion: String, appStoreId: String) {
        let alert = UIAlertController(
            title: "Update Available",
            message: "Version \(appStoreVersion) is now available. Please update to get the latest features and improvements.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Update Now", style: .default, handler: { _ in
            // CORRECTED: Using the actual App Store ID from API response
            //if let url = URL(string: "https://apps.apple.com/app/id\(appStoreId)") {
            if let url = URL(string: "itms-apps://apps.apple.com/app/id\(appStoreId)") {
                
                UIApplication.shared.open(url, options: [:]) { success in
                    if !success {
                        print("Failed to open App Store")
                    }
                }
            }
        }))
        
        // Better to have "Later" instead of "Cancel" for better UX
        alert.addAction(UIAlertAction(title: "Later", style: .cancel, handler: { _ in
            // You can track when user dismissed to show again after some time
            UserDefaults.standard.set(Date(), forKey: "lastUpdatePrompt")
        }))
        
        // For critical updates, consider forcing update (remove cancel option)
        // alert.addAction(UIAlertAction(title: "Exit App", style: .destructive, handler: { _ in
        //     exit(0)
        // }))
        
        // Safer way to get root view controller
        DispatchQueue.main.async {
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
                
                // Check if another alert is already showing
                if rootVC.presentedViewController is UIAlertController {
                    return
                }
                
                rootVC.present(alert, animated: true)
            }
        }
    }
    
    private func configureRealmMigration() {
        let config = Realm.Configuration(
            schemaVersion: 6, // Increment to handle MediaRecord fileSizeBytes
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
                
                // Migration for MediaRecord fileSizeBytes (version 6)
                if oldSchemaVersion < 6 {
                    migration.enumerateObjects(ofType: MediaRecord.className()) { _, newObject in
                        newObject?["fileSizeBytes"] = 0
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
        print("🔗 Deep link received in AppDelegate: \(url.absoluteString)")
        
        // Check if URL is from qabeelah.com (with or without www)
        let host = url.host?.lowercased() ?? ""
        guard host == "qabeelah.com" || host == "www.qabeelah.com" else {
            print("⚠️ URL host not recognized: \(host)")
            return false
        }
        
        // Handle the deep link immediately (iOS expects quick handling)
        // Use a shorter delay to ensure app is ready
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            DeepLinkHandler.shared.handleDeepLink(url: url)
        }
        return true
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
        // Pass device token to OneSignal (SDK 6.x handles this automatically, but keeping for compatibility)
        OneSignalManager.shared.setDeviceToken(deviceToken)
        
        // Keep Firebase for backward compatibility if needed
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
        NotificationNavigationHelper.shared.handleNotificationTap(userInfo: userInfo)
        completionHandler(.newData)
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
                VideoPlayerViewController.silenceStoredPlaybackIfNeeded()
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
        
        // Clear badge when app becomes active
        OneSignalManager.shared.clearBadge()
    }
    
    @objc private func handleUploadCompleted(_ notification: Notification) {
        let message = notification.userInfo?["message"] as? String ?? "Video uploaded successfully"
        DispatchQueue.main.async {
            if let topVC = UIApplication.shared.topViewController() {
                topVC.showToast(message: message)
                return
            }
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController {
                rootVC.showToast(message: message)
            }
        }
    }
    
    // MARK: - OneSignal Helper Methods (Wrapper for backward compatibility)
    
    /// Sets OneSignal user data (email, SMS, tags) - wrapper for OneSignalManager
    /// This should be called after login and whenever profile data is updated
    @objc func setOneSignalUserData() {
        OneSignalManager.shared.setUserData()
    }
    
    /// Sends stored Firebase FCM token to server when user logs in (in case token was received before login).
    @objc private func userDidLoginSendFirebaseToken() {
        if let token = UserDefaults.standard.string(forKey: Constants().kFCMToken), !token.isEmpty {
            sendFirebaseTokenToServer(fcmToken: token)
        }
    }
}

extension AppDelegate: MessagingDelegate {
    
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        print("Firebase registration token: \(String(describing: fcmToken))")
        
        if let token = fcmToken, !token.isEmpty {
            UserDefaults.standard.set(token, forKey: Constants().kFCMToken)
        }
        let dataDict: [String: String] = ["token": fcmToken ?? ""]
        NotificationCenter.default.post(
            name: Notification.Name("FCMToken"),
            object: nil,
            userInfo: dataDict
        )
        
        // Send Firebase FCM token to server so backend can send notifications via Firebase
        if let token = fcmToken, !token.isEmpty, UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            sendFirebaseTokenToServer(fcmToken: token)
        }
        
        // OneSignal player ID is sent separately via OneSignalManager (onesignal_player_api)
    }
    
    /// Sends Firebase FCM token to backend so it can deliver notifications via Firebase Cloud Messaging.
    func sendFirebaseTokenToServer(fcmToken: String) {
        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        let platform = "ios"
        guard let encodedToken = fcmToken.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedDeviceId = deviceId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedPlatform = platform.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            print("⚠️ Failed to encode parameters for Firebase token API")
            return
        }
        let urlString = Constants().kBaseURL + Constants().kFirebaseTokenApi + "?firebase_token=\(encodedToken)&device_id=\(encodedDeviceId)&platform=\(encodedPlatform)"
        
        let jsonEncoding: JSONEncoding = .default
        
        getApiResponseWithString(
            api: urlString,
            querUrl: nil as String?,
            parameter: nil as [String: Any]?,
            urlEncoding: nil as URLEncoding?,
            jsonEncoding: jsonEncoding,
            method: .get,
            header: getHeaderContent(),
            showloading: false
        ) { _ in
            print("Firebase token sent to server successfully")
        }
    }
    
    func getHeaderContent() -> HTTPHeaders {
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [.authorization(bearerToken: token), .contentType("application/json"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    func getApiResponseWithString(api: String, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: Alamofire.HTTPMethod, header: HTTPHeaders?, showloading:Bool = true, completion:@escaping (((Data) -> Void))) {
        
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
                    if httpURLResponse.statusCode == 403 {
                        if let topVC = UIApplication.shared.topViewController() {
                            topVC.handleSessionExpired()
                        }
                        return
                    } else if httpURLResponse.statusCode == 401 {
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
                                    case 403:
                                        if let topVC = UIApplication.shared.topViewController() {
                                            topVC.handleSessionExpired()
                                        }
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
        // Extract userInfo from the notification response
        let userInfo = response.notification.request.content.userInfo
        // Handle user's response to the notification
        NotificationNavigationHelper.shared.handleNotificationTap(userInfo: userInfo)
        completionHandler()
    }
}
