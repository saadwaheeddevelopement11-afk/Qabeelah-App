//
//  UserProfile.swift
//  Qabeela
//
//  Created by macbook pro on 19/11/2024.
//

// MARK: - ProfileInfoModel
struct UserProfile: Codable {
    let id: Int?
    let views: Int?
    let followers: Int?
    let phone: Int?
    let age: String?
    let likes: Int?
    let channelName: String?
    let avatar: String?
    let isPassword: Int?
    let firstName: String?
    let cover: String?
    let username: String?
    let lastName: String?
    let email: String?
    let gender: String?
    let dislikes: Int?
    let commentsCount: Int?
    let joinedCommunitiesCount: Int?
    
    enum CodingKeys: String, CodingKey {
        case id
        case views
        case followers
        case phone
        case age
        case likes
        case channelName = "channel_name"
        case avatar
        case isPassword = "is_password"
        case firstName = "first_name"
        case cover
        case username
        case lastName = "last_name"
        case email
        case gender
        case dislikes
        case commentsCount = "comments_count"
        case joinedCommunitiesCount = "joined_communities_count"
    }
}

struct editProfileModel: Codable {
    let message: String?
}
