//
//  ViewTracker.swift
//  Qabeela
//
//  Created on 20/02/2025.
//

import Foundation

/// Helper class to track viewed videos and reels to prevent duplicate view API calls
class  ViewTracker {
    static let shared = ViewTracker()
    
    private let viewedVideosKey = "ViewedVideos"
    private let viewedReelsKey = "ViewedReels"
    private let reelWatchTimesKey = "ReelWatchTimes" // Track watch time for reels
    
    private init() {}
    
    // MARK: - Video Tracking
    
    /// Checks if a video has already been viewed by the current user
    /// - Parameter videoId: The video ID to check
    /// - Returns: `true` if the video has been viewed, `false` otherwise
    func hasVideoBeenViewed(videoId: Int) -> Bool {
        guard videoId > 0 else { return false }
        let viewedVideos = getViewedVideos()
        return viewedVideos.contains(videoId)
    }
    
    /// Marks a video as viewed
    /// - Parameter videoId: The video ID to mark as viewed
    func markVideoAsViewed(videoId: Int) {
        guard videoId > 0 else { return }
        var viewedVideos = getViewedVideos()
        if !viewedVideos.contains(videoId) {
            viewedVideos.append(videoId)
            UserDefaults.standard.set(viewedVideos, forKey: viewedVideosKey)
            UserDefaults.standard.synchronize()
        }
    }
    
    /// Gets the list of viewed video IDs
    private func getViewedVideos() -> [Int] {
        return UserDefaults.standard.array(forKey: viewedVideosKey) as? [Int] ?? []
    }
    
    // MARK: - Reel Tracking
    
    /// Checks if a reel has already been viewed by the current user
    /// - Parameter reelId: The reel ID to check
    /// - Returns: `true` if the reel has been viewed, `false` otherwise
    func hasReelBeenViewed(reelId: Int) -> Bool {
        guard reelId > 0 else { return false }
        let viewedReels = getViewedReels()
        return viewedReels.contains(reelId)
    }
    
    /// Marks a reel as viewed
    /// - Parameter reelId: The reel ID to mark as viewed
    func markReelAsViewed(reelId: Int) {
        guard reelId > 0 else { return }
        var viewedReels = getViewedReels()
        if !viewedReels.contains(reelId) {
            viewedReels.append(reelId)
            UserDefaults.standard.set(viewedReels, forKey: viewedReelsKey)
            UserDefaults.standard.synchronize()
        }
    }
    
    /// Gets the list of viewed reel IDs
    private func getViewedReels() -> [Int] {
        return UserDefaults.standard.array(forKey: viewedReelsKey) as? [Int] ?? []
    }
    
    // MARK: - Reel Watch Time Tracking
    
    /// Records watch time for a reel (used to ensure 1 second minimum before tracking view)
    /// - Parameters:
    ///   - reelId: The reel ID
    ///   - watchTime: The current watch time in seconds
    func recordReelWatchTime(reelId: Int, watchTime: Double) {
        guard reelId > 0, watchTime >= 0 else { return }
        var watchTimes = getReelWatchTimes()
        watchTimes[reelId] = watchTime
        // Convert Int keys to String keys for UserDefaults
        var stringKeyDict: [String: Double] = [:]
        for (key, value) in watchTimes {
            stringKeyDict[String(key)] = value
        }
        UserDefaults.standard.set(stringKeyDict, forKey: reelWatchTimesKey)
        UserDefaults.standard.synchronize()
    }
    
    /// Gets the recorded watch time for a reel
    /// - Parameter reelId: The reel ID
    /// - Returns: The watch time in seconds, or 0 if not recorded
    func getReelWatchTime(reelId: Int) -> Double {
        guard reelId > 0 else { return 0 }
        let watchTimes = getReelWatchTimes()
        return watchTimes[reelId] ?? 0
    }
    
    /// Checks if a reel has been watched for at least 1 second
    /// - Parameter reelId: The reel ID
    /// - Returns: `true` if watched for at least 1 second, `false` otherwise
    func hasReelBeenWatchedForMinimumTime(reelId: Int) -> Bool {
        return getReelWatchTime(reelId: reelId) >= 1.0
    }
    
    /// Gets the dictionary of reel watch times
    private func getReelWatchTimes() -> [Int: Double] {
        guard let dictionary = UserDefaults.standard.dictionary(forKey: reelWatchTimesKey) as? [String: Double] else {
            return [:]
        }
        // Convert String keys to Int keys
        var result: [Int: Double] = [:]
        for (key, value) in dictionary {
            if let intKey = Int(key) {
                result[intKey] = value
            }
        }
        return result
    }
    
    /// Clears watch time for a reel (called after view is tracked)
    /// - Parameter reelId: The reel ID
    func clearReelWatchTime(reelId: Int) {
        guard reelId > 0 else { return }
        var watchTimes = getReelWatchTimes()
        watchTimes.removeValue(forKey: reelId)
        // Convert Int keys to String keys for UserDefaults
        var stringKeyDict: [String: Double] = [:]
        for (key, value) in watchTimes {
            stringKeyDict[String(key)] = value
        }
        UserDefaults.standard.set(stringKeyDict, forKey: reelWatchTimesKey)
        UserDefaults.standard.synchronize()
    }
    
    // MARK: - Cleanup (Optional - can be called on logout)
    
    /// Clears all view tracking data (useful when user logs out)
    func clearAllViewTracking() {
        UserDefaults.standard.removeObject(forKey: viewedVideosKey)
        UserDefaults.standard.removeObject(forKey: viewedReelsKey)
        UserDefaults.standard.removeObject(forKey: reelWatchTimesKey)
        UserDefaults.standard.synchronize()
    }
}

