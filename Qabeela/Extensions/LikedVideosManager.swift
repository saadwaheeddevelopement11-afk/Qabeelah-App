//
//  LikedManager.swift
//  Qabeela
//
//  Created by macbook pro on 20/11/2024.
//

import UIKit

class LikedVideosManager {
    static let shared = LikedVideosManager() // Singleton instance

    private let likedVideosKey = "likedVideoIDs" // Key for UserDefaults
    private init() {
        loadLikedVideos()
    }

    private(set) var likedVideoIDs: Set<Int> = [] // Use a Set for fast lookup and to avoid duplicates

    // Check if a video is liked
    func isVideoLiked(videoID: Int) -> Bool {
        return likedVideoIDs.contains(videoID)
    }

    // Update the liked videos
    func updateLikedVideos(with ids: [Int]) {
        likedVideoIDs = Set(ids)
        saveLikedVideos()
    }

    // Add a liked video
    func addLikedVideo(videoID: Int) {
        likedVideoIDs.insert(videoID)
        saveLikedVideos()
    }

    // Remove a liked video
    func removeLikedVideo(videoID: Int) {
        likedVideoIDs.remove(videoID)
        saveLikedVideos()
    }

    // Save the liked videos to UserDefaults
    private func saveLikedVideos() {
        let likedArray = Array(likedVideoIDs)
        UserDefaults.standard.set(likedArray, forKey: likedVideosKey)
        UserDefaults.standard.synchronize()
    }

    // Load the liked videos from UserDefaults
    private func loadLikedVideos() {
        if let likedArray = UserDefaults.standard.array(forKey: likedVideosKey) as? [Int] {
            likedVideoIDs = Set(likedArray)
        }
    }
}

//class LikedVideosManager {
//    static let shared = LikedVideosManager() // Singleton instance
//
//    private init() {} // Prevent external initialization
//
//    var likedVideoIDs: Set<Int> = [] // Use a Set for fast lookup and to avoid duplicates
//
//    func isVideoLiked(videoID: Int) -> Bool {
//        return likedVideoIDs.contains(videoID)
//    }
//
//    func updateLikedVideos(with ids: [Int]) {
//        likedVideoIDs = Set(ids) // Convert array to Set
//    }
//
//    func addLikedVideo(videoID: Int) {
//        likedVideoIDs.insert(videoID)
//    }
//
//    func removeLikedVideo(videoID: Int) {
//        likedVideoIDs.remove(videoID)
//    }
//}
