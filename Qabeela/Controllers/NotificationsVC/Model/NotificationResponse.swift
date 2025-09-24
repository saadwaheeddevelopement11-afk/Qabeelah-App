//
//  Untitled.swift
//  Qabeela
//
//  Created by macbook pro on 23/09/2025.
//

struct NotificationResponse: Codable {
    let status: Bool
    let data: [NotificationData]
    let pagination: PaginationData?
}

struct NotificationData: Codable {
    let id: Int?
    let notifierId: Int?
    let recipientId: Int?
    let videoId: Int?
    let type: String?
    let videoLocation: String?
    let thumbnail: String?
    let text: String?
    let time: String?
    let avatar: String?
    let title: String?
    let username: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case notifierId = "notifier_id"
        case recipientId = "recipient_id"
        case videoId = "video_id"
        case type
        case videoLocation = "video_location"
        case thumbnail
        case text
        case time
        case avatar
        case title
        case username
    }
}

struct PaginationData: Codable {
    let currentPage: Int?
    let totalPages: Int?
    let perPage: Int?
    let totalRecords: Int?
    
    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case totalPages = "total_pages"
        case perPage = "per_page"
        case totalRecords = "total_records"
    }
}
