//
//  HomeModel.swift
//  Qabeela
//
//  Created by macbook pro on 07/07/2024.
//

import Foundation

struct Video: Codable {
    var id: Int?
    var videoID: Int?
    var userID: Int?
    var videoKey: String?
    var username: String?
    var shortID: String?
    var phone: Int?
    var title: String?
    var likes: Int?
    var islike: Int?
    var dislikes: Int?
    var isdislike: Int?
    var subscribersCount: Int?
    var avatar: String?
    var commentsCount: Int?
    var allowedComments: Int?
    var description: String?
    var thumbnail: String?
    var videoLocation: String?
    var youtube: String?
    var vimeo: String?
    var daily: String?
    var facebook: String?
    var instagram: String?
    var ok: String?
    var twitch: String?
    var twitchType: String?
    var embed: Int?
    var time: Int?
    var timeDate: String?
    var active: Int?
    var tags: String?
    var duration: String?
    var size: Int?
    var converted: Int?
    var categoryId: Int?
    var views: Int?
    var featured: Int?
    var registered: String?
    var privacy: Int?
    var ageRestriction: Int?
    var type: String?
    var approved: Int?
    var resolution240p: Int?
    var resolution360p: Int?
    var resolution480p: Int?
    var resolution720p: Int?
    var resolution1080p: Int?
    var resolution2048p: Int?
    var resolution4096p: Int?
    var sellVideo: Double?
    var subCategory: String?
    var geoBlocking: String?
    var demo: String?
    var gif: String?
    var isMovie: Int?
    var stars: String?
    var producer: String?
    var country: String?
    var movieRelease: String?
    var quality: String?
    var rating: String?
    var monetization: Int?
    var rentPrice: Int?
    var streamName: String?
    var liveTime: Int?
    var liveEnded: Int?
    var agoraResourceID: String?
    var agoraSID: String?
    var agoraToken: String?
    var license: String?
    var isStock: Int?
    var trailer: String?
    var embedding: Int?
    var liveChating: String?
    var publicationDate: Int?
    var isShort: Int?
    var featuredMovie: Int?
    var watchedDuration: Double?
    
//    var isLiked: Bool = false // New property
//    var isDisliked: Bool = false // New property
    
    var daysAgo: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy/MM"
        
        guard let registeredDate = dateFormatter.date(from: registered ?? "") else {
            return ""
        }
        
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.day], from: registeredDate, to: now)
        
        if let days = components.day {
            return "\(days) days ago"
        } else {
            return ""
        }
    }
    
    var formattedViews: String? {
        
        guard let views = views else {return "0 views"}
        switch views {
        case 0..<1000:
            return "\(views) views"
        case 1000..<1000000:
            return String(format: "%.1fK views", Double(views) / 1000.0)
        case 1000000..<1000000000:
            return String(format: "%.1fM views", Double(views) / 1000000.0)
        case 1000000000..<1000000000000:
            return String(format: "%.1fB views", Double(views) / 1000000000.0)
        default:
            return String(format: "%.1fT views", Double(views) / 1000000000000.0)
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case videoID = "video_id"
        case userID = "user_id"
        case shortID = "short_id"
        case videoKey = "video_key"
        case phone
        case title
        case likes
        case islike
        case dislikes
        case isdislike
        case subscribersCount = "subscriber_count"
        case commentsCount = "comment_count"
        case allowedComments = "allow_comments"
        case description
        case thumbnail
        case avatar
        case videoLocation = "video_location"
        case youtube
        case vimeo
        case daily
        case facebook
        case instagram
        case ok
        case twitch
        case twitchType
        case embed
        case time = "time"
        case timeDate
        case active
        case tags
        case duration
        case size
        case converted
        case categoryId = "category_id"
        case views
        case featured
        case registered
        case privacy
        case ageRestriction
        case type
        case approved
        case resolution240p = "240p"
        case resolution360p = "360p`"
        case resolution480p = "480p`"
        case resolution720p = "720p`"
        case resolution1080p = "1080p`"
        case resolution2048p = "2048p`"
        case resolution4096p = "4096p`"
        case sellVideo
        case subCategory
        case geoBlocking
        case demo
        case gif
        case isMovie
        case stars
        case producer
        case country
        case movieRelease
        case quality
        case rating
        case monetization
        case rentPrice
        case streamName
        case liveTime
        case liveEnded
        case agoraResourceID
        case agoraSID
        case agoraToken
        case license
        case isStock
        case trailer
        case embedding
        case liveChating
        case publicationDate
        case isShort = "is_short"
        case featuredMovie
        case watchedDuration
    }
}

// Array of Videos
class Videos: Codable {
    var videos: [Video]?
}
