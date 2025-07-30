//
//  CategoriesModel.swift
//  Qabeela
//
//  Created by macbook pro on 23/07/2024.
//

import Foundation

// MARK: - Categories Model
struct CategoriesResponse: Decodable {
    let categories: [Category]
    let categories_mood: [Category]
}

struct Category: Decodable {
    let lang_key: String
    let english: String
}

//MARK: - Model for categories videos
struct CategoryVideo: Codable {
    var id: Int?
    var videoID: Int?
    var userID: Int?
    var shortID: String?
    var title: String?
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
    
    var formattedViews: String {
        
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
        case videoID = "video_id"
        case userID = "user_id"
        case shortID = "short_id"
        case title
        case description
        case thumbnail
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
        case isShort
        case featuredMovie
    }
}

// Array of Videos
class CategoryVideos: Codable {
    var categoryVideos: [CategoryVideo]?
}


//MARK: - Model for searched videos
struct SearchedVideo: Codable {
    var id: Int?
    var videoID: Int?
    var userID: Int?
    var shortID: String?
    var title: String?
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
    
    var formattedViews: String {
        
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
        case videoID = "video_id"
        case userID = "user_id"
        case shortID = "short_id"
        case title
        case description
        case thumbnail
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
        case isShort
        case featuredMovie
    }
}

// Array of Videos
class SearchedVideos: Codable {
    var searchedVideos: [SearchedVideo]?
}

//MARK: - Search API Resposne
struct SearchResponse: Codable {
    let profile: [Profile]?
    let listVid: [SearchVideo]?
    let ismood: Bool?

    enum CodingKeys: String, CodingKey {
        case profile
        case listVid = "listVid" // Ensure the key exactly matches API response
        case ismood
    }
}

struct Profile: Codable {
    let id: Int?
    let username: String?
    let first_name: String?
    let last_name: String?
    let avatar: String?
    let followers: Int?
}

struct SearchVideo: Codable {
    let username: String?
    let thumbnail: String?
    let time: Int?
    let title: String?
    let likes: Int?
    let duration: String?
    let userID: Int?
    let videoID: Int?
    let views: Int?
    let channelName: String?
    let subscriberCount: Int?
    let categoryTitle: String?
    let videoLocation: String?
    let dislikes: Int?
    let currentLocation: String?
    let videoKey: String?
    let isShort: Int?
    let avatar: String?
    let privacy: Int?
    let commentCount: Int?
    let allowComments: Int?
    let description: String?
    
    enum CodingKeys: String, CodingKey {
        case username, thumbnail, time, title, likes, duration
        case userID = "user_id"
        case videoID = "video_id"
        case views, channelName = "channel_name", subscriberCount = "subscriber_count"
        case categoryTitle = "category_title"
        case videoLocation = "video_location"
        case dislikes, currentLocation = "current_location"
        case videoKey = "video_key"
        case isShort = "is_short"
        case avatar, privacy, commentCount = "comment_count"
        case allowComments = "allow_comments"
        case description
    }
}

