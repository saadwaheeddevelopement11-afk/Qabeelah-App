//
//  NotificationManager.swift
//  Qabeela
//
//  Created by macbook pro on 30/09/2025.
//

import UIKit
import UserNotifications

class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    
    static let shared = NotificationManager()
    private let unreadKey = "unreadNotificationsCount"
    
    // Increment unread count
    func incrementUnreadCount() {
        let current = UserDefaults.standard.integer(forKey: unreadKey)
        UserDefaults.standard.set(current + 1, forKey: unreadKey)
        updateAppBadge()
    }
    
    // Reset unread count
    func resetUnreadCount() {
        UserDefaults.standard.set(0, forKey: unreadKey)
        updateAppBadge()
    }
    
    // Get unread count
    func getUnreadCount() -> Int {
        return UserDefaults.standard.integer(forKey: unreadKey)
    }
    
    // Update app badge
    private func updateAppBadge() {
        UIApplication.shared.applicationIconBadgeNumber = getUnreadCount()
    }
    
    // Handle notification delivery (app in foreground)
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        
        incrementUnreadCount()
        completionHandler([.banner, .sound, .badge])
    }
    
    // Handle notification tap
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        
        incrementUnreadCount()
        completionHandler()
    }
}
