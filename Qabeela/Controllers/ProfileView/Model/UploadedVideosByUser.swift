//
//  UploadedVideosByUser.swift
//  Qabeela
//
//  Created by macbook pro on 01/08/2024.
//

import Foundation

struct UploadedVideosByUser: Codable {
    let description: String?
    let commentCount: Int?
    let allowComments: Int?
    let videoID: Int?
    let currentLocation: String?
    let likes: Int?
    let userID: Int?
    let title: String?
    let videoLocation: String?
    let avatar: String?
    let subscriberCount: Int?
    let username: String?
    let thumbnail: String?
    let duration: String?
    let dislikes: Int?
    let privacy: Int?
    let views: Int?
    
    enum CodingKeys: String, CodingKey {
        case description
        case commentCount = "comment_count"
        case allowComments = "allow_comments"
        case videoID = "video_id"
        case currentLocation = "current_location"
        case likes
        case userID = "user_id"
        case title
        case videoLocation = "video_location"
        case avatar
        case subscriberCount = "subscriber_count"
        case username
        case thumbnail
        case duration
        case dislikes
        case privacy
        case views
    }
}

struct UploadedReelsByUser: Codable {
    let description: String?
    let commentCount: Int?
    let allowComments: Int?
    let videoID: Int?
    let currentLocation: String?
    let likes: Int?
    let userID: Int?
    let title: String?
    let videoLocation: String?
    let avatar: String?
    let subscriberCount: Int?
    let username: String?
    let thumbnail: String?
    let duration: String?
    let dislikes: Int?
    let privacy: Int?
    let views: Int?
    
    enum CodingKeys: String, CodingKey {
        case description
        case commentCount = "comment_count"
        case allowComments = "allow_comments"
        case videoID = "video_id"
        case currentLocation = "current_location"
        case likes
        case userID = "user_id"
        case title
        case videoLocation = "video_location"
        case avatar
        case subscriberCount = "subscriber_count"
        case username
        case thumbnail
        case duration
        case dislikes
        case privacy
        case views
    }
}

