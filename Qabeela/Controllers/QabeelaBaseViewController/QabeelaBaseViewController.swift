//
//  QabeelaBaseViewController.swift
//  Qabeela
//
//  Created by macbook pro on 05/07/2024.
//

import UIKit
import RealmSwift

class QabeelaBaseViewController: UIViewController {
    
    private var networkChangeTimer: Timer?
    private var lastNetworkStatus: Bool?
    private var hasShownInitialConnectionStatus = false
    private var lastLimitedConnectionToastAt: Date?
    
    // Network alert reference to prevent multiple alerts
    private var noInternetAlert: UIAlertController?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupNetworkMonitoring()
    }
    
    // MARK: - Network Monitoring Setup
    
    private func setupNetworkMonitoring() {
        // Register for notifications
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(networkStatusChanged),
            name: .networkStatusChanged,
            object: nil
        )
        
        // Store initial status without showing toast
        lastNetworkStatus = NetworkMonitor.shared.isConnected
        
        // Setup callbacks for more granular control
        setupNetworkCallbacks()
    }
    
    private func setupNetworkCallbacks() {
        // This provides an alternative to NotificationCenter for immediate feedback
        NetworkMonitor.shared.onStatusChange = { [weak self] status in
            guard let self = self else { return }
            self.handleNetworkStatusUpdate(status)
        }
    }
    
    @objc func networkStatusChanged(_ notification: Notification) {
        // Debounce network changes to avoid rapid fire notifications
        networkChangeTimer?.invalidate()
        networkChangeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            
            let isConnected = NetworkMonitor.shared.isConnected
            
            // Only handle if status actually changed
            if self.lastNetworkStatus != isConnected {
                self.handleNetworkChange(isConnected: isConnected)
                self.lastNetworkStatus = isConnected
            }
        }
    }
    
    private func handleNetworkStatusUpdate(_ status: NetworkMonitor.NetworkStatus) {
        // Additional handling based on connection quality
        if status.isConnected {
            if status.isExpensive || status.isConstrained {
                onLimitedConnection(status: status)
            }
        }
    }
    
    func handleNetworkChange(isConnected: Bool) {
        // Don't show toast on initial load
        guard hasShownInitialConnectionStatus else {
            hasShownInitialConnectionStatus = true
            if !isConnected {
                showToast(message: "No Internet Connection")
            }
            return
        }
        
        if isConnected {
            handleNetworkReconnected()
        } else {
            handleNetworkDisconnected()
        }
    }
    
    private func handleNetworkReconnected() {
        let connectionType = NetworkMonitor.shared.connectionType
        print("✅ Connected to \(connectionType.description)")
        
        // Dismiss any existing no internet alert
        dismissNoInternetAlert()
        
        // Show connection restored toast
        showToast(message: "Connected to \(connectionType.description)")
        
        // Trigger haptic feedback for successful reconnection
        triggerHapticFeedback(type: .success)
        
        // Verify actual internet connectivity
        verifyInternetConnectivity()
        
        // Call the override-able method
        onNetworkReconnect()
    }
    
    private func handleNetworkDisconnected() {
        print("❌ No Internet Connection")
        
        // Show toast
        showToast(message: "No Internet Connection")
        
        // Trigger haptic feedback
        triggerHapticFeedback(type: .warning)
        
        // Call the override-able method
        onNetworkDisconnected()
    }
    
    private func verifyInternetConnectivity() {
        NetworkMonitor.shared.checkInternetConnectivity { [weak self] hasInternet in
            guard let self = self else { return }
            
            if !hasInternet {
                // Connected to network but no actual internet
                print("⚠️ Connected to network but no internet access")
                self.showToast(message: "Connected but no internet access")
                self.onLimitedConnectivity()
            } else {
                print("✅ Internet connectivity verified")
            }
        }
    }
    
    // MARK: - Override-able Methods
    
    /// Override this method in subclasses to handle network reconnection
    /// This is called when internet connection is restored
    func onNetworkReconnect() {
        // Subclasses can override this method to reload API data or refresh UI
    }
    
    /// Override this method in subclasses to handle network disconnection
    /// This is called when internet connection is lost
    func onNetworkDisconnected() {
        // Subclasses can override this method to pause operations or show offline UI
    }
    
    /// Override this method to handle limited connectivity scenarios
    /// Called when connected to network but no actual internet access
    func onLimitedConnectivity() {
        // Subclasses can override to handle limited connectivity
    }
    
    /// Override this method to handle expensive/constrained connections
    /// Called when on cellular data or low data mode
    func onLimitedConnection(status: NetworkMonitor.NetworkStatus) {
        // Subclasses can override to reduce data usage
        let now = Date()
        if let lastShown = lastLimitedConnectionToastAt, now.timeIntervalSince(lastShown) < 60 {
            return
        }
        if status.isConstrained {
            print("⚠️ Low Data Mode detected - consider reducing quality")
            showToast(message: "Low Data Mode detected. Uploads may be slow.")
            lastLimitedConnectionToastAt = now
        }
        if status.isExpensive {
            print("⚠️ Using cellular data - consider limiting downloads")
            showToast(message: "Using cellular data. Uploads may be slow.")
            lastLimitedConnectionToastAt = now
        }
    }
    
    // MARK: - Helper Methods
    
    func isTopMostViewController() -> Bool {
        return self == UIApplication.shared.keyWindow?.rootViewController?.topMostViewController()
    }
    
    func showAlertForNoInternet() {
        // Don't show multiple alerts
        guard noInternetAlert == nil else { return }
        
        // Only show alert if this is the top-most view controller
        guard isTopMostViewController() else { return }
        
        let alert = UIAlertController(
            title: "No Internet Connection",
            message: "Please check your internet connection and try again.",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
            self?.noInternetAlert = nil
        })
        
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
            self?.noInternetAlert = nil
            self?.retryConnection()
        })
        
        noInternetAlert = alert
        present(alert, animated: true)
    }
    
    private func dismissNoInternetAlert() {
        guard let alert = noInternetAlert else { return }
        alert.dismiss(animated: true) { [weak self] in
            self?.noInternetAlert = nil
        }
    }
    
    private func retryConnection() {
        if NetworkMonitor.shared.isConnected {
            showToast(message: "Connection restored!")
            triggerHapticFeedback(type: .success)
            onNetworkReconnect()
        } else {
            showToast(message: "Still no connection")
            triggerHapticFeedback(type: .error)
        }
    }
    
    // MARK: - Network-Aware API Methods
    
    /// Check if it's safe to perform network operations
    func canPerformNetworkOperation() -> Bool {
        return NetworkMonitor.shared.isConnected
    }
    
    /// Check if we should limit data usage (cellular, expensive, or constrained)
    func shouldLimitDataUsage() -> Bool {
        return NetworkMonitor.shared.shouldLimitDataUsage()
    }
    
    /// Get current connection quality
    func getConnectionQuality() -> NetworkMonitor.ConnectionQuality {
        return NetworkMonitor.shared.getConnectionQuality()
    }
    
    deinit {
        print("DEINIT: \(self)")
        networkChangeTimer?.invalidate()
        NotificationCenter.default.removeObserver(self, name: .networkStatusChanged, object: nil)
    }
    
    //MARK: - Api response parsing functions
    func parseJSON(data: Data) -> [Video] {
        let decoder = JSONDecoder()
        do {
            let videos = try decoder.decode([Video].self, from: data)
            return videos
        } catch {
            handleDecodingError(error)
            return []
        }
    }
    
    func parseReelsJSON(data: Data) -> PaginatedReels? {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode(PaginatedReels.self, from: data)
            return reels
        } catch {
            handleDecodingError(error)
            return nil
        }
    }
    
    //MARK: - Formatting data functions
    
    //will format the number of views etc
    func formatNumbers(_ num: Int) -> String {
        switch num {
        case 1_000_000_000...:
            return String(format: "%.1fB", Double(num) / 1_000_000_000)
        case 1_000_000...:
            return String(format: "%.1fM", Double(num) / 1_000_000)
        case 1_000...:
            return String(format: "%.1fK", Double(num) / 1_000)
        default:
            return "\(num)"
        }
    }
    
    //Will format video duration
    func formatTime(seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainingSeconds = seconds % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, remainingSeconds)
        } else {
            return String(format: "%02d:%02d", minutes, remainingSeconds)
        }
    }
    
    func formatDurationToTime(_ withDoubleValue: Double) -> String {
        let hours = Int(withDoubleValue) / 3600
        let minutes = (Int(withDoubleValue) % 3600) / 60
        let seconds = Int(withDoubleValue) % 60
        
        if hours > 0 {
            // Include hours if duration is 1 hour or more
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            // Exclude hours for durations less than 1 hour
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    func formatDuration(_ duration: String) -> String {
        // If the duration contains a colon, return it directly as it's already in "minutes:seconds" format
        if duration.contains(":") {
            return duration
        } else if let totalSeconds = Double(duration) {
            // If the duration is numeric (in seconds), format accordingly
            let hours = Int(totalSeconds) / 3600
            let minutes = (Int(totalSeconds) % 3600) / 60
            let seconds = Int(totalSeconds) % 60
            
            if hours > 0 {
                // If the duration is greater than 1 hour, show it in "hours:minutes:seconds" format
                return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
            } else {
                // If the duration is less than 1 hour, show it in "minutes:seconds" format
                return String(format: "%02d:%02d", minutes, seconds)
            }
        } else {
            // If the format is unrecognized, return a default value
            return "00:00"
        }
    }
    
    func convertToSeconds(_ time: String) -> Double? {
        let components = time.split(separator: ":").map { Int($0) }
        guard components.count == 2,
              let minutes = components[0],
              let seconds = components[1] else {
            return nil
        }
        return Double((minutes * 60) + seconds)
    }
    
    //will format video upload time
    func timeAgo(from timestamp: Int) -> String {
        let currentTime = Date().timeIntervalSince1970
        let timeDifference = currentTime - TimeInterval(timestamp)
        
        let secondsInMinute: Double = 60
        let secondsInHour = secondsInMinute * 60
        let secondsInDay = secondsInHour * 24
        let secondsInMonth = secondsInDay * 30
        let secondsInYear = secondsInDay * 365
        
        switch timeDifference {
        case 0..<secondsInMinute:
            return "now"
        case secondsInMinute..<secondsInHour:
            let minutes = Int(timeDifference / secondsInMinute)
            return "\(minutes) minute\(minutes == 1 ? "" : "s") ago"
        case secondsInHour..<secondsInDay:
            let hours = Int(timeDifference / secondsInHour)
            return "\(hours) hour\(hours == 1 ? "" : "s") ago"
        case secondsInDay..<secondsInMonth:
            let days = Int(timeDifference / secondsInDay)
            return "\(days) day\(days == 1 ? "" : "s") ago"
        case secondsInMonth..<secondsInYear:
            let months = Int(timeDifference / secondsInMonth)
            return "\(months) month\(months == 1 ? "" : "s") ago"
        default:
            let years = Int(timeDifference / secondsInYear)
            return "\(years) year\(years == 1 ? "" : "s") ago"
        }
    }
    
    func extractDateComponents(from timestamp: Int) -> (day: Int, monthShort: String, year: Int) {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let calendar = Calendar.current
        
        // Extract day and year using Calendar
        let day = calendar.component(.day, from: date)
        let year = calendar.component(.year, from: date)
        
        // Extract short month name using DateFormatter
        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "en_US") // Ensure English month names
        dateFormatter.dateFormat = "MMM" // Short month format
        let monthShort = dateFormatter.string(from: date)
        
        return (day, monthShort, year)
    }
    
    //MARK: - This functions will take to the login Screen when session expired
    func logout() {
        // Show confirmation alert
        let alert = UIAlertController(title: "Logout", message: "Are you sure you want to log out?", preferredStyle: .alert)
        
        // Add "Yes" action
        alert.addAction(UIAlertAction(title: "Yes", style: .destructive, handler: { _ in
            // Perform logout
            self.performLogout()
        }))
        
        // Add "No" action
        alert.addAction(UIAlertAction(title: "No", style: .cancel, handler: nil))
        
        // Present the alert
        if let topController = UIApplication.shared.keyWindow?.rootViewController {
            topController.present(alert, animated: true, completion: nil)
        }
    }
    
    func clearSessionData() {
        // Clear view tracking data on logout
        ViewTracker.shared.clearAllViewTracking()
        
        // Clear user-related data from UserDefaults
        UserDefaults.standard.removeObject(forKey: Constants().kUserID)
        UserDefaults.standard.removeObject(forKey: Constants().kUserName)
        UserDefaults.standard.removeObject(forKey: Constants().kEmail)
        UserDefaults.standard.removeObject(forKey: Constants().kGender)
        UserDefaults.standard.removeObject(forKey: Constants().kPassword)
        UserDefaults.standard.removeObject(forKey: Constants().kFirstName)
        UserDefaults.standard.removeObject(forKey: Constants().kLastName)
        UserDefaults.standard.removeObject(forKey: Constants().kAge)
        UserDefaults.standard.removeObject(forKey: Constants().kPhone)
        UserDefaults.standard.removeObject(forKey: Constants().kChannelName)
        UserDefaults.standard.removeObject(forKey: Constants().kAvatar)
        UserDefaults.standard.removeObject(forKey: Constants().kCover)
        UserDefaults.standard.removeObject(forKey: Constants().kLikes)
        UserDefaults.standard.removeObject(forKey: Constants().kDislikes)
        UserDefaults.standard.removeObject(forKey: Constants().kFollowers)
        UserDefaults.standard.removeObject(forKey: Constants().kViews)
        UserDefaults.standard.removeObject(forKey: Constants().kAccessToken)
        UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
        UserDefaults.standard.removeObject(forKey: Constants().kSubscriptionList)
        UserDefaults.standard.removeObject(forKey: Constants().joinedCommunities)
        UserDefaults.standard.synchronize()
        
        clearRealmDatabase()
    }
    
    func performLogout() {
        clearSessionData()
        
        // Load the Main storyboard
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        
        // Check if the initial view controller can be instantiated
        if let initialViewController = storyboard.instantiateInitialViewController() {
            // Set the root view controller and make the window key and visible
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                appDelegate.window?.rootViewController = initialViewController
                appDelegate.window?.makeKeyAndVisible()
                UIView.transition(with: appDelegate.window!, duration: 0.5, options: .transitionCrossDissolve, animations: nil, completion: nil)
            }
        } else {
            print("Could not instantiate initial view controller from Main storyboard")
        }
    }
    
    // Helper function to navigate to main screen
    func navigateToMainScreen() {
        let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
        if let initialViewController = storyboard.instantiateInitialViewController() {
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                appDelegate.window?.rootViewController = initialViewController
                appDelegate.window?.makeKeyAndVisible()
            }
        } else {
            print("Could not instantiate initial view controller from MainTabBar storyboard")
        }
    }
    
    func likeVideo(videoID: Int) {
        LikedVideosManager.shared.addLikedVideo(videoID: videoID)
    }
    
    func unlikeVideo(videoID: Int) {
        LikedVideosManager.shared.removeLikedVideo(videoID: videoID)
    }
    
    /// Persists the subscription list in UserDefaults
    func saveSubscriptionListLocally(_ list: [Int]) {
        UserDefaults.standard.set(list, forKey: Constants().kSubscriptionList)
        print("Subscription list saved locally: \(list)")
    }
    
    func getSavedWatchLaterVideos() -> [Int] {
        return UserDefaults.standard.array(forKey: "WatchLaterList") as? [Int] ?? []
    }
    
    /// Retrieves the subscription list from UserDefaults
    func getSubscriptionList() -> [Int] {
        return UserDefaults.standard.array(forKey: Constants().kSubscriptionList) as? [Int] ?? []
    }
    
    func loadVideosWatchDurations(videos: [Video], completion: @escaping ([Video]) -> Void) {
        do {
            let realm = try Realm()
            
            // Fetch all ContinueWatching objects and map them by videoID
            let continueWatchingObjects = realm.objects(ContinueWatching.self)
            let watchProgressByVideoID = Dictionary(uniqueKeysWithValues: continueWatchingObjects.map { ($0.videoID, $0.watchedDuration) })
            
            var updatedVideos = videos // Create a temporary copy
            
            // Update the temporary videos array with the watched durations
            for i in 0..<updatedVideos.count {
                if let watchedDuration = watchProgressByVideoID[updatedVideos[i].videoID ?? 0] {
                    updatedVideos[i].watchedDuration = watchedDuration
                }
            }
            
            // Return the updated videos via the completion handler
            completion(updatedVideos)
        } catch {
            print("Failed to load Realm: \(error.localizedDescription)")
            completion(videos) // Return the original array in case of error
        }
    }
    
    // Function to animate the follow view
    func animateFollowView(label: UILabel) {
        // Assuming the follow area is in a view (replace `followLbl.superview` with your specific view outlet if needed)
        guard let followView = label.superview else { return }
        
        // Animation block
        UIView.animate(withDuration: 0.1, animations: {
            followView.transform = CGAffineTransform(scaleX: 0.95, y: 0.95) // Shrink
            followView.layer.borderColor = UIColor.lightGray.cgColor // Change border color temporarily
        }, completion: { _ in
            UIView.animate(withDuration: 0.1, animations: {
                followView.transform = CGAffineTransform.identity // Return to original size
                followView.layer.borderColor = UIColor.white.cgColor // Reset border color
            })
        })
    }
    
    func clearRealmDatabase() {
        let realm = try! Realm()
        try! realm.write {
            realm.deleteAll()
        }
        print("All records removed from Realm database.")
    }
    
    //MARK: - Haptic Feedback
    enum HapticFeedbackType {
        case success
        case warning
        case error
        case light
        case medium
        case heavy
        case soft
        case rigid
    }
    
    func triggerHapticFeedback(type: HapticFeedbackType) {
        switch type {
        case .success:
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        case .warning:
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.warning)
        case .error:
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
        case .light:
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        case .medium:
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
        case .heavy:
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
        case .soft:
            let generator = UIImpactFeedbackGenerator(style: .soft)
            generator.impactOccurred()
        case .rigid:
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.impactOccurred()
        }
    }
    
    //MARK: - Handle Decoding error
    func handleDecodingError(_ error: Error) {
        if let decodingError = error as? DecodingError {
            switch decodingError {
            case .typeMismatch(let type, let context):
                print("Decoding error: Type mismatch for \(type), context: \(context.debugDescription), at \(context.codingPath)")
            case .valueNotFound(let type, let context):
                print("Decoding error: Value not found for \(type), context: \(context.debugDescription)")
            case .keyNotFound(let key, let context):
                print("Decoding error: Key '\(key)' not found, context: \(context.debugDescription)")
            case .dataCorrupted(let context):
                print("Decoding error: Data corrupted, context: \(context.debugDescription)")
            @unknown default:
                print("Unknown Decoding Error: \(decodingError.localizedDescription)")
            }
        } else if let nsError = error as NSError? {
            print("Error occurred: \(nsError.localizedDescription), Code: \(nsError.code), Domain: \(nsError.domain)")
        } else {
            print("Unexpected error: \(error.localizedDescription)")
        }
    }
}


//import UIKit
//import RealmSwift
//
//class QabeelaBaseViewController: UIViewController {
//    
//    private var networkChangeTimer: Timer?
//    private var lastNetworkStatus: Bool?
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        NotificationCenter.default.addObserver(self, selector: #selector(networkStatusChanged), name: .networkStatusChanged, object: nil)
//        lastNetworkStatus = NetworkMonitor.shared.isConnected // Just store, don't show toast
//    }
//    
//    @objc func networkStatusChanged(_ notification: Notification) {
//        networkChangeTimer?.invalidate()
//        networkChangeTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
//            guard let self = self else { return }
//            let isConnected = NetworkMonitor.shared.isConnected
//            if self.lastNetworkStatus != isConnected {
//                self.handleNetworkChange(isConnected: isConnected)
//                self.lastNetworkStatus = isConnected
//            }
//        }
//    }
//    
//    func handleNetworkChange(isConnected: Bool) {
//        if isConnected {
//            print("Connected to \(NetworkMonitor.shared.connectionType)")
//            showToast(message: "Connected to \(NetworkMonitor.shared.connectionType)")
//            onNetworkReconnect()
//        } else {
//            print("No Internet Connection")
//            showToast(message: "No Internet Connection")
//            showAlertForNoInternet()
//        }
//    }
//    
//    func onNetworkReconnect() {
//        // Subclasses can override this method to reload API data or refresh UI
//    }
//    
//    func isTopMostViewController() -> Bool {
//        return self == UIApplication.shared.keyWindow?.rootViewController?.topMostViewController()
//    }
//    
//    func showAlertForNoInternet() {
//        self.showToast(message: "Please check your internet connection and try again.")
//    }
//    
//    deinit {
//        print("DEINIT: \(self)")
//        NotificationCenter.default.removeObserver(self, name: .networkStatusChanged, object: nil)
//    }
//    
//    //MARK: - Api response parsing functions
//    func parseJSON(data: Data) -> [Video] {
//        let decoder = JSONDecoder()
//        do {
//            let videos = try decoder.decode([Video].self, from: data)
//            return videos
//        } catch {
//            handleDecodingError(error)
//            return []
//        }
//    }
//    
//    func parseReelsJSON(data: Data) -> PaginatedReels? {
//        let decoder = JSONDecoder()
//        do {
//            let reels = try decoder.decode(PaginatedReels.self, from: data)
//            return reels
//        } catch {
//            handleDecodingError(error)
//            return nil
//        }
//    }
//    
//    //MARK: - Formatting data functions
//    
//    //will format the number of views etc
//    func formatNumbers(_ num: Int) -> String {
//        switch num {
//        case 1_000_000_000...:
//            return String(format: "%.1fB", Double(num) / 1_000_000_000)
//        case 1_000_000...:
//            return String(format: "%.1fM", Double(num) / 1_000_000)
//        case 1_000...:
//            return String(format: "%.1fK", Double(num) / 1_000)
//        default:
//            return "\(num)"
//        }
//    }
//    
//    //Will format video duration
//    func formatTime(seconds: Int) -> String {
//        let hours = seconds / 3600
//        let minutes = (seconds % 3600) / 60
//        let remainingSeconds = seconds % 60
//        
//        if hours > 0 {
//            return String(format: "%02d:%02d:%02d", hours, minutes, remainingSeconds)
//        } else {
//            return String(format: "%02d:%02d", minutes, remainingSeconds)
//        }
//    }
//    
//    func formatDurationToTime(_ withDoubleValue: Double) -> String {
//        let hours = Int(withDoubleValue) / 3600
//        let minutes = (Int(withDoubleValue) % 3600) / 60
//        let seconds = Int(withDoubleValue) % 60
//        
//        if hours > 0 {
//            // Include hours if duration is 1 hour or more
//            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
//        } else {
//            // Exclude hours for durations less than 1 hour
//            return String(format: "%02d:%02d", minutes, seconds)
//        }
//    }
//    
//    func formatDuration(_ duration: String) -> String {
//        // If the duration contains a colon, return it directly as it's already in "minutes:seconds" format
//        if duration.contains(":") {
//            return duration
//        } else if let totalSeconds = Double(duration) {
//            // If the duration is numeric (in seconds), format accordingly
//            let hours = Int(totalSeconds) / 3600
//            let minutes = (Int(totalSeconds) % 3600) / 60
//            let seconds = Int(totalSeconds) % 60
//            
//            if hours > 0 {
//                // If the duration is greater than 1 hour, show it in "hours:minutes:seconds" format
//                return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
//            } else {
//                // If the duration is less than 1 hour, show it in "minutes:seconds" format
//                return String(format: "%02d:%02d", minutes, seconds)
//            }
//        } else {
//            // If the format is unrecognized, return a default value
//            return "00:00"
//        }
//    }
//    
//    func convertToSeconds(_ time: String) -> Double? {
//        let components = time.split(separator: ":").map { Int($0) }
//        guard components.count == 2,
//              let minutes = components[0],
//              let seconds = components[1] else {
//            return nil
//        }
//        return Double((minutes * 60) + seconds)
//    }
//    
//    //will format video upload time
//    func timeAgo(from timestamp: Int) -> String {
//        let currentTime = Date().timeIntervalSince1970
//        let timeDifference = currentTime - TimeInterval(timestamp)
//        
//        let secondsInMinute: Double = 60
//        let secondsInHour = secondsInMinute * 60
//        let secondsInDay = secondsInHour * 24
//        let secondsInMonth = secondsInDay * 30
//        let secondsInYear = secondsInDay * 365
//        
//        switch timeDifference {
//        case 0..<secondsInMinute:
//            return "now"
//        case secondsInMinute..<secondsInHour:
//            let minutes = Int(timeDifference / secondsInMinute)
//            return "\(minutes) minute\(minutes == 1 ? "" : "s") ago"
//        case secondsInHour..<secondsInDay:
//            let hours = Int(timeDifference / secondsInHour)
//            return "\(hours) hour\(hours == 1 ? "" : "s") ago"
//        case secondsInDay..<secondsInMonth:
//            let days = Int(timeDifference / secondsInDay)
//            return "\(days) day\(days == 1 ? "" : "s") ago"
//        case secondsInMonth..<secondsInYear:
//            let months = Int(timeDifference / secondsInMonth)
//            return "\(months) month\(months == 1 ? "" : "s") ago"
//        default:
//            let years = Int(timeDifference / secondsInYear)
//            return "\(years) year\(years == 1 ? "" : "s") ago"
//        }
//    }
//    
//    func extractDateComponents(from timestamp: Int) -> (day: Int, monthShort: String, year: Int) {
//        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
//        let calendar = Calendar.current
//        
//        // Extract day and year using Calendar
//        let day = calendar.component(.day, from: date)
//        let year = calendar.component(.year, from: date)
//        
//        // Extract short month name using DateFormatter
//        let dateFormatter = DateFormatter()
//        dateFormatter.locale = Locale(identifier: "en_US") // Ensure English month names
//        dateFormatter.dateFormat = "MMM" // Short month format
//        let monthShort = dateFormatter.string(from: date)
//        
//        return (day, monthShort, year)
//    }
//    
//    //MARK: - This functions will take to the login Screen when session expired
//    func logout() {
//        // Show confirmation alert
//        let alert = UIAlertController(title: "Logout", message: "Are you sure you want to log out?", preferredStyle: .alert)
//        
//        // Add "Yes" action
//        alert.addAction(UIAlertAction(title: "Yes", style: .destructive, handler: { _ in
//            // Perform logout
//            self.performLogout()
//        }))
//        
//        // Add "No" action
//        alert.addAction(UIAlertAction(title: "No", style: .cancel, handler: nil))
//        
//        // Present the alert
//        if let topController = UIApplication.shared.keyWindow?.rootViewController {
//            topController.present(alert, animated: true, completion: nil)
//        }
//    }
//    
//    func performLogout() {
//        // Clear user-related data from UserDefaults
//        UserDefaults.standard.removeObject(forKey: Constants().kUserID)
//        UserDefaults.standard.removeObject(forKey: Constants().kUserName)
//        UserDefaults.standard.removeObject(forKey: Constants().kEmail)
//        UserDefaults.standard.removeObject(forKey: Constants().kGender)
//        UserDefaults.standard.removeObject(forKey: Constants().kPassword)
//        UserDefaults.standard.removeObject(forKey: Constants().kFirstName)
//        UserDefaults.standard.removeObject(forKey: Constants().kLastName)
//        UserDefaults.standard.removeObject(forKey: Constants().kAge)
//        UserDefaults.standard.removeObject(forKey: Constants().kPhone)
//        UserDefaults.standard.removeObject(forKey: Constants().kChannelName)
//        UserDefaults.standard.removeObject(forKey: Constants().kAvatar)
//        UserDefaults.standard.removeObject(forKey: Constants().kCover)
//        UserDefaults.standard.removeObject(forKey: Constants().kLikes)
//        UserDefaults.standard.removeObject(forKey: Constants().kDislikes)
//        UserDefaults.standard.removeObject(forKey: Constants().kFollowers)
//        UserDefaults.standard.removeObject(forKey: Constants().kViews)
//        UserDefaults.standard.removeObject(forKey: Constants().kAccessToken)
//        UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
//        UserDefaults.standard.removeObject(forKey: Constants().kSubscriptionList)
//        UserDefaults.standard.removeObject(forKey: Constants().joinedCommunities)
//        UserDefaults.standard.synchronize()
//        
//        clearRealmDatabase()
//        
//        // Load the Main storyboard
//        let storyboard = UIStoryboard(name: "Main", bundle: nil)
//        
//        // Check if the initial view controller can be instantiated
//        if let initialViewController = storyboard.instantiateInitialViewController() {
//            // Set the root view controller and make the window key and visible
//            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
//                appDelegate.window?.rootViewController = initialViewController
//                appDelegate.window?.makeKeyAndVisible()
//                UIView.transition(with: appDelegate.window!, duration: 0.5, options: .transitionCrossDissolve, animations: nil, completion: nil)
//            }
//        } else {
//            print("Could not instantiate initial view controller from Main storyboard")
//        }
//    }
//    
//    // Helper function to navigate to main screen
//    func navigateToMainScreen() {
//        let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
//        if let initialViewController = storyboard.instantiateInitialViewController() {
//            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
//                appDelegate.window?.rootViewController = initialViewController
//                appDelegate.window?.makeKeyAndVisible()
//            }
//        } else {
//            print("Could not instantiate initial view controller from MainTabBar storyboard")
//        }
//    }
//    
//    func likeVideo(videoID: Int) {
//        LikedVideosManager.shared.addLikedVideo(videoID: videoID)
//    }
//    
//    func unlikeVideo(videoID: Int) {
//        LikedVideosManager.shared.removeLikedVideo(videoID: videoID)
//    }
//    
//    /// Persists the subscription list in UserDefaults
//    func saveSubscriptionListLocally(_ list: [Int]) {
//        UserDefaults.standard.set(list, forKey: Constants().kSubscriptionList)
//        print("Subscription list saved locally: \(list)")
//    }
//    
//    func getSavedWatchLaterVideos() -> [Int] {
//        return UserDefaults.standard.array(forKey: "WatchLaterList") as? [Int] ?? []
//    }
//    
//    /// Retrieves the subscription list from UserDefaults
//    func getSubscriptionList() -> [Int] {
//        return UserDefaults.standard.array(forKey: Constants().kSubscriptionList) as? [Int] ?? []
//    }
//    
//    func loadVideosWatchDurations(videos: [Video], completion: @escaping ([Video]) -> Void) {
//        do {
//            let realm = try Realm()
//            
//            // Fetch all ContinueWatching objects and map them by videoID
//            let continueWatchingObjects = realm.objects(ContinueWatching.self)
//            let watchProgressByVideoID = Dictionary(uniqueKeysWithValues: continueWatchingObjects.map { ($0.videoID, $0.watchedDuration) })
//            
//            var updatedVideos = videos // Create a temporary copy
//            
//            // Update the temporary videos array with the watched durations
//            for i in 0..<updatedVideos.count {
//                if let watchedDuration = watchProgressByVideoID[updatedVideos[i].videoID ?? 0] {
//                    updatedVideos[i].watchedDuration = watchedDuration
////                    print("Watch list for all videos: \(watchedDuration)")
//                }
//            }
//            
//            // Return the updated videos via the completion handler
//            completion(updatedVideos)
//        } catch {
//            print("Failed to load Realm: \(error.localizedDescription)")
//            completion(videos) // Return the original array in case of error
//        }
//    }
//    
//    // Function to animate the follow view
//    func animateFollowView(label: UILabel) {
//        // Assuming the follow area is in a view (replace `followLbl.superview` with your specific view outlet if needed)
//        guard let followView = label.superview else { return }
//        
//        // Animation block
//        UIView.animate(withDuration: 0.1, animations: {
//            followView.transform = CGAffineTransform(scaleX: 0.95, y: 0.95) // Shrink
//            followView.layer.borderColor = UIColor.lightGray.cgColor // Change border color temporarily
//        }, completion: { _ in
//            UIView.animate(withDuration: 0.1, animations: {
//                followView.transform = CGAffineTransform.identity // Return to original size
//                followView.layer.borderColor = UIColor.white.cgColor // Reset border color
//            })
//        })
//    }
//    
//    func clearRealmDatabase() {
//        let realm = try! Realm()
//        try! realm.write {
//            realm.deleteAll()
//        }
//        print("All records removed from Realm database.")
//    }
//    
//    //MARK: - Haptic Feedback
//    enum HapticFeedbackType {
//        case success
//        case warning
//        case error
//        case light
//        case medium
//        case heavy
//        case soft
//        case rigid
//    }
//    
//    func triggerHapticFeedback(type: HapticFeedbackType) {
//        switch type {
//        case .success:
//            let generator = UINotificationFeedbackGenerator()
//            generator.notificationOccurred(.success)
//        case .warning:
//            let generator = UINotificationFeedbackGenerator()
//            generator.notificationOccurred(.warning)
//        case .error:
//            let generator = UINotificationFeedbackGenerator()
//            generator.notificationOccurred(.error)
//        case .light:
//            let generator = UIImpactFeedbackGenerator(style: .light)
//            generator.impactOccurred()
//        case .medium:
//            let generator = UIImpactFeedbackGenerator(style: .medium)
//            generator.impactOccurred()
//        case .heavy:
//            let generator = UIImpactFeedbackGenerator(style: .heavy)
//            generator.impactOccurred()
//        case .soft:
//            let generator = UIImpactFeedbackGenerator(style: .soft)
//            generator.impactOccurred()
//        case .rigid:
//            let generator = UIImpactFeedbackGenerator(style: .rigid)
//            generator.impactOccurred()
//        }
//    }
//    
//    //MARK: - Handle Decoding error
//    func handleDecodingError(_ error: Error) {
//        if let decodingError = error as? DecodingError {
//            switch decodingError {
//            case .typeMismatch(let type, let context):
//                print("Decoding error: Type mismatch for \(type), context: \(context.debugDescription), at \(context.codingPath)")
//            case .valueNotFound(let type, let context):
//                print("Decoding error: Value not found for \(type), context: \(context.debugDescription)")
//            case .keyNotFound(let key, let context):
//                print("Decoding error: Key '\(key)' not found, context: \(context.debugDescription)")
//            case .dataCorrupted(let context):
//                print("Decoding error: Data corrupted, context: \(context.debugDescription)")
//            @unknown default:
//                print("Unknown Decoding Error: \(decodingError.localizedDescription)")
//            }
//        } else if let nsError = error as NSError? {
//            print("Error occurred: \(nsError.localizedDescription), Code: \(nsError.code), Domain: \(nsError.domain)")
//        } else {
//            print("Unexpected error: \(error.localizedDescription)")
//        }
//    }
//}

// MARK: - View Tracking Extension
extension QabeelaBaseViewController {
    
    /// Optimized function to track reel views silently in the background
    /// This runs on a background queue and doesn't block or disturb the UI
    /// Only tracks view if the reel hasn't been viewed by this user before
    func setViewForReel(reelId: Int) {
        // Validate reel ID
        guard reelId > 0 else {
            print("⚠️ Invalid reel ID for view tracking: \(reelId)")
            return
        }
        
        // Check if reel has already been viewed by this user
        if ViewTracker.shared.hasReelBeenViewed(reelId: reelId) {
            print("ℹ️ Reel ID \(reelId) already viewed by this user. Skipping view tracking.")
            return
        }
        
        // Run on background queue with low priority to not disturb UI
        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self = self else { return }
            
            // Construct URL using the base URL constant (same API endpoint for reels)
            let urlString = Constants().kBaseURL1 + "/api/set_views?video_id=\(reelId)"
            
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
                    print("✅ View tracked successfully for reel ID: \(reelId), new views: \(videoStats.new_views ?? 0)")
                    
                    // Mark reel as viewed after successful API call
                    ViewTracker.shared.markReelAsViewed(reelId: reelId)
                } catch {
                    // Silent error handling - don't disturb user with errors
                    print("⚠️ Failed to decode view tracking response for reel ID: \(reelId) - \(error.localizedDescription)")
                }
            }
        }
    }
}
