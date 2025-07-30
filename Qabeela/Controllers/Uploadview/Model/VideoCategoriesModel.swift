//
//  CategoriesModel.swift
//  Qabeela
//
//  Created by macbook pro on 05/12/2024.
//

import Foundation

struct VideoCategories: Decodable {
    let categories: [Categories]
    let categories_mood: [Categories]
}

struct Categories: Decodable {
    let lang_key: String
    let english: String
}

