//
//  OneSignalManager.swift
//  Qabeela
//
//  Created on 23/01/2026.
//

import Foundation
import UIKit
import OneSignalFramework

class OneSignalManager: NSObject, OSNotificationClickListener, OSNotificationLifecycleListener {
    
    static let shared = OneSignalManager()
    
    // MARK: - OneSignal App ID
    private let oneSignalAppId: String
    
    private override init() {
        // Get App ID from Constants
        self.oneSignalAppId = Constants().kOneSignalAppID
        super.init()
    }
    
    // MARK: - Initialization
    func initialize(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        // OneSignal initialization with your app ID (OneSignal SDK 6.x)
        // Note: SDK 6.x handles launch options automatically, but we pass them for compatibility
        OneSignal.initialize(oneSignalAppId)
        
        // Request permission for push notifications
        OneSignal.User.pushSubscription.optIn()
        
        // Set notification click handler (when user taps notification)
        OneSignal.Notifications.addClickListener(self)
        
        // Set notification received handler (foreground notifications)
        OneSignal.Notifications.addForegroundLifecycleListener(self)
        
        // Observe for player ID updates
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(playerIdUpdated),
            name: NSNotification.Name("OneSignal.playerIdUpdated"),
            object: nil
        )
        
        // Set up for logged in user if already logged in
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            setupForLoggedInUser()
        }
        
        // Observe for user login
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidLogin),
            name: NSNotification.Name("UserDidLogin"),
            object: nil
        )
    }
    
    // MARK: - OSNotificationClickListener Protocol
    func onClick(event: OSNotificationClickEvent) {
        print("OneSignal notification clicked: \(event.notification.notificationId)")
        
        // Extract userInfo from notification
        var userInfo: [AnyHashable: Any] = [:]
        
        // Get title and body
        if let title = event.notification.title {
            userInfo["title"] = title
        }
        if let body = event.notification.body {
            userInfo["body"] = body
        }
        
        // Get additional data
        if let additionalData = event.notification.additionalData {
            for (key, value) in additionalData {
                userInfo[key] = value
            }
        }
        
        // Handle notification tap
        NotificationNavigationHelper.shared.handleNotificationTap(userInfo: userInfo)
    }
    
    // MARK: - OSNotificationLifecycleListener Protocol
    func onWillDisplay(event: OSNotificationWillDisplayEvent) {
        // Show notification even when app is in foreground
        print("OneSignal notification received in foreground: \(event.notification.notificationId)")
        
        // Extract userInfo from notification
        var userInfo: [AnyHashable: Any] = [:]
        
        // Get title and body
        if let title = event.notification.title {
            userInfo["title"] = title
        }
        if let body = event.notification.body {
            userInfo["body"] = body
        }
        
        // Get additional data
        if let additionalData = event.notification.additionalData {
            for (key, value) in additionalData {
                userInfo[key] = value
            }
        }
        
        // Save notification to Realm if user is logged in
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            NotificationNavigationHelper.shared.saveNotificationToRealm(userInfo: userInfo)
        }
        
        // Display the notification (default behavior - notification will be shown)
        // To prevent showing, call: event.preventDefault()
    }
    
    // MARK: - User Management
    func setUserId(_ userId: String) {
        // Set external user ID for targeting
        OneSignal.login(userId)
    }
    
    func removeUserId() {
        // Remove external user ID (logout)
        OneSignal.logout()
    }
    
    func setUserEmail(_ email: String) {
        // Set user email for targeting
        OneSignal.User.addEmail(email)
    }
    
    func setUserPhoneNumber(_ phoneNumber: String) {
        // Set user phone number for targeting
        OneSignal.User.addSms(phoneNumber)
    }
    
    // MARK: - Tags Management
    func sendTag(key: String, value: String) {
        // Send tag to OneSignal
        OneSignal.User.addTag(key: key, value: value)
    }
    
    func sendTags(_ tags: [String: String]) {
        // Send multiple tags at once
        OneSignal.User.addTags(tags)
    }
    
    func deleteTag(_ key: String) {
        // Delete a tag
        OneSignal.User.removeTag(key)
    }
    
    func deleteTags(_ keys: [String]) {
        // Delete multiple tags
        OneSignal.User.removeTags(keys)
    }
    
    // MARK: - Setup for Logged In User
    @objc private func setupForLoggedInUser() {
        // Set external user ID
        if let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int {
            setUserId("\(userId)")
        } else if let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? String {
            setUserId(userId)
        }
        
        // Set user data (email, phone, tags)
        setUserData()
        
        // Get OneSignal player ID and send to server
//        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
//            if let playerId = self.getPlayerId() {
////                self.sendPlayerIdToServer(playerId: playerId)
//            } else {
//                // Try again after a longer delay
//                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
//                    if let playerId = self.getPlayerId() {
////                        self.sendPlayerIdToServer(playerId: playerId)
//                    }
//                }
//            }
//        }
    }
    
    // MARK: - Set User Data (Email, Phone, Tags)
    func setUserData() {
        // Get email from UserDefaults
        if let email = UserDefaults.standard.string(forKey: Constants().kEmail), !email.isEmpty {
            setUserEmail(email)
            sendTag(key: "email", value: email)
            print("OneSignal: Added email - \(email)")
        }
        
        // Get phone from UserDefaults (stored as Int, need to convert to String)
        let phoneValue = UserDefaults.standard.value(forKey: Constants().kPhone)
        if let phoneInt = phoneValue as? Int, phoneInt > 0 {
            let phoneString = "+\(phoneInt)"
            setUserPhoneNumber(phoneString)
            sendTag(key: "phone", value: "\(phoneInt)")
            print("OneSignal: Added SMS - \(phoneString)")
        } else if let phoneString = phoneValue as? String, !phoneString.isEmpty {
            let formattedPhone = phoneString.hasPrefix("+") ? phoneString : "+\(phoneString)"
            setUserPhoneNumber(formattedPhone)
            sendTag(key: "phone", value: phoneString)
            print("OneSignal: Added SMS - \(formattedPhone)")
        }
        
        // Get followers, views, and likes
        let followers = UserDefaults.standard.integer(forKey: Constants().kFollowers)
        let views = UserDefaults.standard.integer(forKey: Constants().kViews)
        let likes = UserDefaults.standard.integer(forKey: Constants().kLikes)
        
        // Add combined tag if followers > 0 (matching Android logic)
        if followers > 0 {
            let combinedTag = "F=\(followers) | V=\(views) | L=\(likes)"
            sendTag(key: "followers", value: combinedTag)
            print("OneSignal: Added followers tag - \(combinedTag)")
        }
    }
    
    // MARK: - Called when OneSignal player ID is updated
    @objc private func playerIdUpdated() {
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            if let playerId = getPlayerId() {
//                sendPlayerIdToServer(playerId: playerId)
            }
        }
    }
    
    // MARK: - Called when user logs in
    @objc private func userDidLogin() {
        setupForLoggedInUser()
    }
    
    // MARK: - Send OneSignal Player ID to Server
    /// Sends OneSignal player ID to backend so it can target this device via OneSignal (Firebase token is sent separately via AppDelegate).
//    private func sendPlayerIdToServer(playerId: String) {
//        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
//        let platform = "ios"
//        guard let encodedPlayerId = playerId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
//              let encodedDeviceId = deviceId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
//              let encodedPlatform = platform.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
//            print("⚠️ Failed to encode parameters for OneSignal player ID API")
//            return
//        }
//        let urlString = Constants().kBaseURL + Constants().kOnesignalPlayerApi + "?onesignal_player_id=\(encodedPlayerId)&device_id=\(encodedDeviceId)&platform=\(encodedPlatform)"
//        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
//            print("⚠️ Could not get AppDelegate instance")
//            return
//        }
//        appDelegate.getApiResponseWithString(
//            api: urlString,
//            querUrl: nil,
//            parameter: nil,
//            urlEncoding: nil,
//            jsonEncoding: .default,
//            method: .get,
//            header: appDelegate.getHeaderContent(),
//            showloading: false
//        ) { _ in
//            print("OneSignal player ID sent to server successfully")
//        }
//    }
    
    // MARK: - Subscription Status
    func getSubscriptionStatus() -> Bool {
        return OneSignal.User.pushSubscription.optedIn
    }
    
    func getPlayerId() -> String? {
        return OneSignal.User.onesignalId
    }
    
    // MARK: - Clear Badge
    func clearBadge() {
        // Clear badge count - OneSignal SDK 6.x doesn't have clearBadge on pushSubscription
        // Use UIApplication directly to clear the badge
        UIApplication.shared.applicationIconBadgeNumber = 0
    }
    
    // MARK: - Set Device Token
    func setDeviceToken(_ deviceToken: Data) {
        // OneSignal SDK 6.x handles device token automatically
        // This method is kept for compatibility but may not be needed
    }
    
    // MARK: - Logout
    func logout() {
        // Clear OneSignal data on logout
        removeUserId()
        deleteTags(["user_id", "user_name", "subscription_status", "email", "phone", "followers"])
    }
    
    // MARK: - Login
    func login(userId: String, userName: String? = nil, email: String? = nil, phoneNumber: String? = nil) {
        // Set user ID
        setUserId(userId)
        
        // Set user name if provided
        if let userName = userName {
            sendTag(key: "user_name", value: userName)
        }
        
        // Set email if provided
        if let email = email {
            setUserEmail(email)
        }
        
        // Set phone number if provided
        if let phoneNumber = phoneNumber {
            setUserPhoneNumber(phoneNumber)
        }
        
        // Set login status tag
        sendTag(key: "is_logged_in", value: "true")
    }
}
