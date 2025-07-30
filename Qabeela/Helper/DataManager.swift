//
//  DataManager.swift
//  Qabeela
//
//  Created by macbook pro on 10/07/2024.
//

import Foundation

class DataManager {
    static let shared = DataManager()
    
    var videos = [Video]()
    var reels = [Reel]()
    
    private init() {}
}
