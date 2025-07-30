//
//  Comment.swift
//  Qabeela
//
//  Created by macbook pro on 19/07/2024.
//

import Foundation

enum CommentType {
    case comment
    case reply
}

struct CommentItem {
    let type: CommentType
    var comment: Comment
    var reply: Reply?
}

//MARK: - Model for get comments
struct Comment: Codable, Identifiable {
    var localId: Int?
    let id: Int?
    let userId: Int?
    let videoId: Int?
    let postId: Int?
    let activityId: Int?
    let text: String?
    let time: Int?
//    let pinned: String?
    var likes: Int?
    let dislikes: Int?
    let fileLink: String?
    let username: String?
    let avatar: String?
    var isLiked: Int?
    let isDisliked: Int?
    var replies: [Reply]?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case videoId = "video_id"
        case postId = "post_id"
        case activityId = "activity_id"
        case text
        case time
//        case pinned
        case likes
        case dislikes = "dis_likes"
        case fileLink = "file_link"
        case username
        case avatar
        case isLiked = "is_liked"
        case isDisliked = "is_disliked"
        case replies
    }
}

struct Reply: Codable, Identifiable {
    var localId: Int?
    let id: Int?
    let userId: Int?
    let videoId: Int?
    let postId: Int?
    let text: String?
    let time: String?
    let commentId: Int?
    let fileLink: String?
    let username: String?
    let avatar: String?
    var isLiked: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case videoId = "video_id"
        case postId = "post_id"
        case text
        case time
        case commentId = "comment_id"
        case fileLink = "file_link"
        case username
        case avatar
        case isLiked = "is_liked"
    }
}

struct PresignApiResponse: Codable {
    let presigned_url: String
    let url_for_db: String
}

//MARK: - Model for adding a comment
// Main response model
struct AddedCommentResponse: Codable {
    let message: String
    let addedCommentsList: [AddedComment]
    
    enum CodingKeys: String, CodingKey {
        case message
        case addedCommentsList = "comments_list"
    }
}

// Comment model
struct AddedComment: Codable, Identifiable {
    let id, userID, videoID, postID, activityID: Int?
    let text: String?
    let time: Double?
    let pinned: String?
    let likes, disLikes: Int?
    let avatar, username: String?
    let replies: [AddedReply]?

    enum CodingKeys: String, CodingKey {
        case id
        case userID = "user_id"
        case videoID = "video_id"
        case postID = "post_id"
        case activityID = "activity_id"
        case text, time, pinned, likes
        case disLikes = "dis_likes"
        case avatar, username, replies
    }
}

// Reply model
struct AddedReply: Codable, Identifiable {
    let id, commentID, postID, videoID, userID: Int?
    let text, username, avatar: String?
    let time: Double?

    enum CodingKeys: String, CodingKey {
        case id
        case commentID = "comment_id"
        case postID = "post_id"
        case videoID = "video_id"
        case userID = "user_id"
        case text, username, avatar, time
    }
}


import Foundation

// MARK: - Main Response Model
struct CommentsResponse: Codable {
    let message: String
    let commentsList: [Comments]
    
    // Map the JSON keys to Swift property names
    enum CodingKeys: String, CodingKey {
        case message
        case commentsList = "comments_list"
    }
}

// MARK: - Comment Model
struct Comments: Codable {
    let id: Int
    let videoID: Int
    let time: Int
    let userID: Int
    let likes: Int
    let activityID: Int
    let avatar: String
    let postID: Int
    let replies: [Replies]
    let text: String
//    let pinned: String
    let fileLink: String?
    let username: String
    let dislikes: Int
    
    // Map the JSON keys to Swift property names
    enum CodingKeys: String, CodingKey {
        case id
        case videoID = "video_id"
        case time
        case userID = "user_id"
        case likes
        case activityID = "activity_id"
        case avatar
        case postID = "post_id"
        case replies
        case text
//        case pinned
        case fileLink = "file_link"
        case username
        case dislikes = "dis_likes"
    }
}

// MARK: - Reply Model
struct Replies: Codable {
    let avatar: String
    let commentID: Int
    let postID: Int
    let id: Int
    let time: String
    let fileLink: String?
    let videoID: Int
    let userID: Int
    let text: String
    let username: String
    
    // Map the JSON keys to Swift property names
    enum CodingKeys: String, CodingKey {
        case avatar
        case commentID = "comment_id"
        case postID = "post_id"
        case id
        case time
        case fileLink = "file_link"
        case videoID = "video_id"
        case userID = "user_id"
        case text
        case username
    }
}

