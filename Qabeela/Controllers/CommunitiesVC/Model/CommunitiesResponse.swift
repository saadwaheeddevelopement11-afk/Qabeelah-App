//
//  CommunitiesModel.swift
//  Qabeela
//
//  Created by macbook pro on 30/07/2025.
//

struct Community: Codable {
    let id: Int
    let name: String
    let iconCircle: String
    let iconSquare: String
    let joinCount: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case iconCircle = "icon_circle"
        case iconSquare = "icon_square"
        case joinCount = "join_count"
    }
}

struct CommunitiesResponse: Codable {
    let communities: [Community]
}
