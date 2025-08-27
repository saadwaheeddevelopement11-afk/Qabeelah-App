//
//  NetworkManager.swift
//  Qabeela
//
//  Created by macbook pro on 04/07/2024.
//

import Foundation

enum API_Helper: String {
    case baseUrl = "https://apis.qabeelah.com/api"
    case baseUrlWithoutSlashApi = "https://apis.qabeelah.com"
    case playBaseUrl = "http://124.109.61.121:150/qabeela/"
    case getHomeVideos = "/home_videos"
    case getVideos = "/videos"
    case getshortMoods = "/shorts_mood"
    case getShorts = "/shorts"
    case getCategories = "/categories"
    case setLikeDislike = "/set_like_dislike"
    case setView = "/set_views"
    case getlikesViews = "/get_like_views"
    case comments = "/comments"
    case login = "/login"
    case verifyOtp = "/verify_otp"
    case userImageUpload = "/user_image_upload"
    case videoLikesByUser = "/videos_liked_by_user"
    case getUserVideos = "/user_videos"
    case verifyEmail = "/email_verification"
    case verifyEmailCode = "/verify_email_code"
    case profileInApp = "/profile_in_app"
    case relatedVideos = "/related_videos"
    case watchLater = "/watch_later"
    case deactivateAccount = "/deactivate_account"
    case videoByArrayIds = "/videos_by_array"
    case generatePresignURL = "/generate-presigned-url"
    case commentsBucket = "/comments_bucket"
    case commentLikes = "/comments_likes"
    case uploadBucket = "/upload_bucket"
    case avatarCoverBucket = "/avatar_cover_bucket_upload"
    case loginWithPassword = "/login_with_password"
    case resetPassword = "/reset_password"
    case getFollowers = "/followers"
    case getFollowing = "/following"
    case getSound = "/get_sounds"
    case signInWithGoogle = "/signin_via_google"
    case signInViaApple =  "/signin_via_apple"
    case blockUser = "/block_user"
    case deleteVideo = "/delete_video"
    case communities = "/communities"
    case communitiesJoinedByUsers = "/communities_joined_by_users"
    case communityToggleJoin = "/community_toggle_join"
    case communityCategory = "/communities_categories"
}
