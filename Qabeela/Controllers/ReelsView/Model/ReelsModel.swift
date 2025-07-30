//
//  ReelsModel.swift
//  Qabeela
//
//  Created by macbook pro on 08/07/2024.
//

import Foundation


struct PaginatedReels: Codable {
    var currentPageNo: Int
    var perPageRecord: Int
    var totalRecord: Int
    var totalPages: Int
    var data: [Reel]
    
    enum CodingKeys: String, CodingKey {
        case currentPageNo = "current_page_no"
        case perPageRecord = "per_page_record"
        case totalRecord = "total_record"
        case totalPages = "total_pages"
        case data
    }
}

struct Reel: Codable {
    var videoID: Int?
    var title: String?
    var description: String?
    var videoLocation: String?
    var thumbnail: String?
    var duration: String?
    var views: Int?
    var likes: Int
    var dislikes: Int
    var commentsCount: Int?
    var allowedComments: Int?
    var username: String?
    var userID: Int?
    var avatar: String?
    var time: Int?
    var subscriberCount: Int?
    var allowComments: Int?
    var privacy: Int?
    var currentLocation: String?
    var videoKey: String?
    var isLiked: Bool = false // New property for local usage
    var isDisLiked: Bool = false // New property for local usage

    var formattedViews: String {
        guard let views = views else { return "0 views" }
        switch views {
        case 0..<1000:
            return "\(views) views"
        case 1000..<1000000:
            return String(format: "%.1fK views", Double(views) / 1000.0)
        case 1000000..<1000000000:
            return String(format: "%.1fM views", Double(views) / 1000000.0)
        default:
            return String(format: "%.1fB views", Double(views) / 1000000000.0)
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case videoID = "video_id"
        case title
        case description
        case videoLocation = "video_location"
        case thumbnail
        case duration
        case views
        case likes
        case dislikes
        case commentsCount = "comment_count"
        case allowedComments = "allow_comments"
        case username
        case userID = "user_id"
        case avatar
        case time
        case subscriberCount = "subscriber_count"
        case privacy
        case currentLocation = "current_location"
        case videoKey = "video_key"
    }
}

//Array of Videos
class Reels: Codable {
    var videos: [Video]?
}

