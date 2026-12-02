//
//  VideoStats.swift
//  Qabeela
//
//  Created by macbook pro on 19/07/2024.
//

import Foundation

struct VideoStats: Decodable {
    let status: Bool
    let viewCounted: Bool
    let views: Int
    let videoID: Int

    enum CodingKeys: String, CodingKey {
        case status, views
        case viewCounted = "view_counted"
        case videoID = "video_id"
    }
}
