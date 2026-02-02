//
//  DiscoverVCExtension.swift
//  Qabeela
//
//  Created by macbook pro on 16/01/2025.
//

import UIKit
import SDWebImage

extension SearchViewController {
    
    func initialization() {
        // Initial setup
        horizontalScrollColv.delegate = self
        horizontalScrollColv.dataSource = self
        searchTblView.delegate = self
        searchTblView.dataSource = self
        
        searchTextField.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
        searchTextField.addTarget(self, action: #selector(textFieldBeginEditing(_:)), for: .editingDidBegin)
        
        horizontalScrollColv.register(UINib(nibName: "SearchHorizontalScrollCell", bundle: .main), forCellWithReuseIdentifier: "SearchHorizontalScrollCell")
        searchTblView.register(UINib(nibName: "HomeVideosCell", bundle: .main), forCellReuseIdentifier: "HomeVideosCell")
        searchTblView.register(UINib(nibName: "ProfileTableViewCell", bundle: .main), forCellReuseIdentifier: "ProfileTableViewCell")
        searchTblView.register(UINib(nibName: "CustomTableViewCellForReels", bundle: .main), forCellReuseIdentifier: "CustomTableViewCellForReels")
        
        // Add swipe gestures
        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeLeft.direction = .left
        searchTblView.addGestureRecognizer(swipeLeft)
        
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        swipeRight.direction = .right
        searchTblView.addGestureRecognizer(swipeRight)
    }
    
    @objc func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        guard areCategoriesLoaded else { return }
        guard !isSearching else {return}
        
        let currentIndex = selectedIndex
        
        if gesture.direction == .left {
            // Check if we are already at the last index
            guard selectedIndex < allCategories.count - 1 else { return }
            selectedIndex += 1
        } else if gesture.direction == .right {
            // Check if we are already at the first index
            guard selectedIndex > 0 else { return }
            selectedIndex -= 1
        }
        
        if currentIndex != selectedIndex {
            // Reload the collection view to update the selected category's appearance
            horizontalScrollColv.reloadData()
            
            // Perform animation for the table view
            let animationDirection: CATransitionSubtype = gesture.direction == .left ? .fromRight : .fromLeft
            animateTableViewTransition(direction: animationDirection)
            
            // Call the API for the selected category
            let selectedCategoryId = Int(allCategories[selectedIndex].lang_key) ?? 0
            loadCategoryVideos(categoryId: selectedCategoryId)
        }
        
        // Scroll the collection view to make the selected item visible
        horizontalScrollColv.scrollToItem(at: IndexPath(item: selectedIndex, section: 0), at: .centeredHorizontally, animated: true)
    }
    
    func animateTableViewTransition(direction: CATransitionSubtype) {
        let transition = CATransition()
        transition.type = .push
        transition.subtype = direction
        transition.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        transition.duration = 0.3 // Adjust duration as needed
        searchTblView.layer.add(transition, forKey: kCATransition)
        
        // Reload data for the table view to reflect the new category's videos
        searchTblView.reloadData()
    }
    
    func loadCategories() {
        getAPIResponse(api: .getCategories, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            let categoriesResponse = self.parseAPIResponse(data: response)
            
            // Combine categories and mood categories into a single array
            self.allCategories = categoriesResponse.categories + categoriesResponse.categories_mood
            
            self.areCategoriesLoaded = true
            self.horizontalScrollColv.reloadData()
            
            // Load videos for the first category
            if let firstCategory = self.allCategories.first {
                self.loadCategoryVideos(categoryId: Int(firstCategory.lang_key) ?? 0)
            }
        }
    }
    
    func parseAPIResponse(data: Data) -> CategoriesResponse {
        let decoder = JSONDecoder()
        do {
            let response = try decoder.decode(CategoriesResponse.self, from: data)
            return response
        } catch {
            handleDecodingError(error)
            return CategoriesResponse(categories: [], categories_mood: [])
        }
    }
    
    func loadCategoryVideos(categoryId: Int) {
        Loader.shared.showLoader(on: self.view)
        let urlstring = Constants().kBaseURL + "/videos_home_thumbnails?category_id=\(categoryId)"
        
        getApiResponseWithString(api: urlstring, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            
            do {
                let sectionData = try JSONDecoder().decode([SectionData].self, from: response)
                
                // Clear previous data
                self.profileData = nil
                self.reelsData.removeAll()
                self.videosData.removeAll()
                
                // Process the section data
                for section in sectionData {
                    if section.isMood {
                        self.reelsData.append(contentsOf: section.listVid ?? [])
                    } else {
                        self.videosData.append(contentsOf: section.listVid ?? [])
                    }
                }
                
                DispatchQueue.main.async {
                    if self.videosData.isEmpty && self.reelsData.isEmpty {
                        self.noVideosLbl.isHidden = false
                        self.noVideosLbl.text = "No videos found"
                    } else {
                        self.noVideosLbl.isHidden = true
                    }
                    self.searchTblView.reloadData()
                }
            } catch {
                self.handleDecodingError(error)
                DispatchQueue.main.async {
                    self.noVideosLbl.isHidden = false
                    self.noVideosLbl.text = "Error loading videos"
                }
            }
        }
    }
    
//    func loadCategoryVideos(categoryId: Int) {
//        Loader.shared.showLoader(on: self.view)
//        let urlstring = "\(Constants().kBaseURL1)/api/videos?category_id=\(categoryId)"
//        getApiResponseWithString(api: urlstring, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
//            Loader.shared.hideLoader()
//            self.categoryVideos = self.parseJSON(data: response)
//            self.noVideosLbl.isHidden = !self.categoryVideos.isEmpty
//            self.noVideosLbl.text = "No videos found"
//            self.searchTblView.reloadData()
//        }
//    }
    
    func search(query: String, page: Int, isLoadMore: Bool) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedQuery.isEmpty else {
            DispatchQueue.main.async {
                Loader.shared.hideLoader()
                self.noVideosLbl.isHidden = true
                self.searchTblView.reloadData()
            }
            return
        }
        
        lastSearchQuery = trimmedQuery
        
        // Cancel any previous search request
        if let previousTask = currentSearchTask {
            previousTask.cancel()
        }
        
        guard !isFetchingSearch else { 
            print("⚠️ Search already in progress, skipping duplicate request")
            return 
        }
        isFetchingSearch = true
        
        if !isLoadMore {
            Loader.shared.showLoader(on: self.view)
            // Aggressively clear previous data to free memory
            profileData = nil
            reelsData.removeAll()
            videosData.removeAll()
            searchUsers.removeAll()
            // Clear image cache when starting new search
            SDImageCache.shared.clearMemory()
        }
        
        guard var components = URLComponents(string: Constants().kBaseURL + "/search_new_2") else {
            Loader.shared.hideLoader()
            isFetchingSearch = false
            return
        }
        
        components.queryItems = [
            URLQueryItem(name: "my_query", value: trimmedQuery),
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "limit", value: "\(searchPageLimit)")
        ]
        
        guard let requestUrl = components.url?.absoluteString else {
            Loader.shared.hideLoader()
            isFetchingSearch = false
            return
        }
        
        // Check if this search query is still valid (user might have typed more)
        let currentQuery = self.lastSearchQuery
        guard currentQuery == trimmedQuery else {
            print("⚠️ Search query changed, cancelling request for: \(trimmedQuery)")
            self.isFetchingSearch = false
            return
        }
        
        getApiResponseWithString(api: requestUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            guard let self = self else { return }
            
            // Check again if query is still valid
            guard self.lastSearchQuery == trimmedQuery else {
                print("⚠️ Search query changed during request, ignoring response")
                self.isFetchingSearch = false
                return
            }
            
            defer {
                self.isFetchingSearch = false
            }
            
            if !isLoadMore {
                Loader.shared.hideLoader()
            }
            
            do {
                let decoder = JSONDecoder()
                // Don't use convertFromSnakeCase since we have explicit CodingKeys in all structs
                // decoder.keyDecodingStrategy = .convertFromSnakeCase
                let apiResponse = try decoder.decode(SearchAPIResponse.self, from: response)
                
                if !isLoadMore {
                    self.profileData = nil
                    self.reelsData.removeAll()
                    self.videosData.removeAll()
                    self.searchUsers.removeAll()
                }
                
                if let users = apiResponse.users, !users.isEmpty {
                    let mappedUsers = users.map { SearchProfile(user: $0) }
                    if !isLoadMore {
                        self.searchUsers = mappedUsers
                    } else {
                        for profile in mappedUsers {
                            guard let profileId = profile.id else {
                                if !self.searchUsers.contains(where: { $0.username == profile.username }) {
                                    self.searchUsers.append(profile)
                                }
                                continue
                            }
                            if !self.searchUsers.contains(where: { $0.id == profileId }) {
                                self.searchUsers.append(profile)
                            }
                        }
                    }
                    // Memory optimization: Trim if exceeds limit
                    if self.searchUsers.count > 50 {
                        self.searchUsers.removeFirst(self.searchUsers.count - 50)
                    }
                } else if !isLoadMore {
                    self.searchUsers.removeAll()
                }
                
                if let profileFromResponse = apiResponse.profile, !isLoadMore {
                    if !self.searchUsers.contains(where: { $0.id == profileFromResponse.id }) {
                        self.searchUsers.insert(profileFromResponse, at: 0)
                    }
                }
                
                if self.profileData == nil || !isLoadMore {
                    self.profileData = self.searchUsers.first
                }
                
                if let results = apiResponse.results {
                    for section in results {
                        if section.isMood {
                            let reels = section.listVid ?? []
                            // Removed debug prints to reduce memory overhead
                            self.reelsData.append(contentsOf: reels)
                            // Memory optimization: Trim if exceeds limit
                            if self.reelsData.count > 100 {
                                self.reelsData.removeFirst(self.reelsData.count - 100)
                            }
                        } else {
                            self.videosData.append(contentsOf: section.listVid ?? [])
                            // Memory optimization: Trim if exceeds limit
                            if self.videosData.count > 200 {
                                self.videosData.removeFirst(self.videosData.count - 200)
                            }
                        }
                    }
                }
                
                let currentPage = apiResponse.pagination?.page ?? page
                let userPages = apiResponse.pagination?.userPages ?? currentPage
                let videoPages = apiResponse.pagination?.videoPages ?? currentPage
                self.searchCurrentPage = currentPage
                let calculatedTotalPages = max(userPages, videoPages)
                self.searchTotalPages = max(calculatedTotalPages, 1)
                
                DispatchQueue.main.async {
                    let hasResults = !self.videosData.isEmpty || !self.reelsData.isEmpty || !self.searchUsers.isEmpty || self.profileData != nil
                    self.noVideosLbl.isHidden = hasResults
                    self.noVideosLbl.text = hasResults ? "" : "No search results found for \"\(trimmedQuery)\""
                    self.searchTblView.reloadData()
                }
            } catch {
                self.handleDecodingError(error)
                DispatchQueue.main.async {
                    if self.videosData.isEmpty && self.reelsData.isEmpty && self.profileData == nil {
                        self.noVideosLbl.isHidden = false
                        self.noVideosLbl.text = "No search results found for \"\(trimmedQuery)\""
                    }
                    self.searchTblView.reloadData()
                }
            }
        }
    }
    
    func loadNextSearchPageIfNeeded() {
        guard isSearching,
              !lastSearchQuery.isEmpty,
              !isFetchingSearch,
              searchCurrentPage < searchTotalPages,
              searchCurrentPage < maxSearchPages else { return } // Memory optimization: Limit pages
        
        let nextPage = searchCurrentPage + 1
        search(query: lastSearchQuery, page: nextPage, isLoadMore: true)
    }
    
    //Button to go to the Profile
    @objc func goToProfileBtnTapped(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
            if !isSearching {
                vc.otherUserID = self.categoryVideos[sender.tag].userID ?? 0
            } else {
                vc.otherUserID = self.videosData[sender.tag].userID ?? 0                
            }
            vc.isOtherProfile = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}

struct SearchAPIResponse: Codable {
    let status: Bool?
    let message: String?
    let searchQuery: String?
    let pagination: SearchPaginationMetadata?
    let profile: SearchProfile?
    let users: [SearchUser]?
    let results: [SectionData]?
    
    enum CodingKeys: String, CodingKey {
        case status
        case message
        case searchQuery = "search_query"
        case pagination
        case profile
        case users
        case results
    }
}

struct SearchPaginationMetadata: Codable {
    let page: Int?
    let limit: Int?
    let userTotal: Int?
    let userPages: Int?
    let videoTotal: Int?
    let videoPages: Int?
    
    enum CodingKeys: String, CodingKey {
        case page
        case limit
        case userTotal = "user_total"
        case userPages = "user_pages"
        case videoTotal = "video_total"
        case videoPages = "video_pages"
    }
}

struct SearchUser: Codable {
    let id: Int?
    let username: String?
    let channelName: String?
    let email: String?
    let phone: String?
    let avatar: String?
    let followers: Int?
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case channelName = "channel_name"
        case email
        case phone
        case avatar
        case followers
    }
    
    // Custom decoder to handle phone as String, Int, or null
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id)
        username = try container.decodeIfPresent(String.self, forKey: .username)
        channelName = try container.decodeIfPresent(String.self, forKey: .channelName)
        email = try container.decodeIfPresent(String.self, forKey: .email)
        avatar = try container.decodeIfPresent(String.self, forKey: .avatar)
        followers = try container.decodeIfPresent(Int.self, forKey: .followers)
        
        // Handle phone as String, Int, or null
        if let phoneString = try? container.decodeIfPresent(String.self, forKey: .phone) {
            phone = phoneString
        } else if let phoneInt = try? container.decodeIfPresent(Int.self, forKey: .phone) {
            phone = "\(phoneInt)"
        } else {
            phone = nil
        }
    }
}

extension SearchProfile {
    init(user: SearchUser) {
        let phoneValue: Int?
        if let phone = user.phone, let phoneInt = Int(phone) {
            phoneValue = phoneInt
        } else {
            phoneValue = nil
        }
        
        self.init(
            id: user.id,
            username: user.username,
            email: user.email,
            gender: nil,
            isPassword: nil,
            firstName: nil,
            lastName: nil,
            age: nil,
            phone: phoneValue,
            channelName: user.channelName,
            avatar: user.avatar,
            cover: nil,
            likes: nil,
            dislikes: nil,
            commentsCount: nil,
            views: nil,
            followers: user.followers
        )
    }
}
