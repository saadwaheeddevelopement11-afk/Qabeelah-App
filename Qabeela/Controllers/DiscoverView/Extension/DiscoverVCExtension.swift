//
//  DiscoverVCExtension.swift
//  Qabeela
//
//  Created by macbook pro on 16/01/2025.
//

import UIKit

extension DiscoverViewController {
    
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
    
    func getCategoriesByCommunity(communityID: Int, completion: @escaping ([Categories]) -> Void) {
        let urlString = Constants().kBaseURL + "/communities_categories?community_id=\(communityID)"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            do {
                // Decode the new API response
                let decoder = JSONDecoder()
                let communityResponse = try decoder.decode(CommunityCategoriesResponse.self, from: response)
                
                // Map to the old format
                let categories = self.mapCommunityCategoriesToVideoCategories(communityResponse)
                completion(categories)
            } catch {
                print("Error decoding community categories: \(error)")
                completion([])
            }
        }
    }
    
    func mapCommunityCategoriesToVideoCategories(_ response: CommunityCategoriesResponse) -> [Categories] {
        // Map community categories to the old format
        let mappedCategories = response.communities_categories.map { communityCategory in
            return Categories(
                lang_key: String(communityCategory.category_id),
                english: communityCategory.category_name
            )
        }
        
        return mappedCategories
    }
    
    func handleCategoriesResponse(categories: [Categories]) {
        Loader.shared.hideLoader()
        
        // Assign the fetched categories
        self.allCategories = categories
        
        self.areCategoriesLoaded = true
        self.horizontalScrollColv.reloadData()
        
        // Load videos for the first category
        if let firstCategory = self.allCategories.first {
            self.loadCategoryVideos(categoryId: Int(firstCategory.lang_key) ?? 0)
        }
        
//        // Handle selected category index
//        if let selectedCategory = self.selectedCategory {
//            self.selectedIndex = self.categories.firstIndex(where: { $0.lang_key == selectedCategory.lang_key })
//        } else {
//            self.selectedIndex = nil
//        }
//        self.catTableV.reloadData()
    }
    
//    func loadCategories() {
//        getAPIResponse(api: .getCategories, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
//            let categoriesResponse = self.parseAPIResponse(data: response)
//            
//            // Combine categories and mood categories into a single array
//            self.allCategories = categoriesResponse.categories + categoriesResponse.categories_mood
//            
//            self.areCategoriesLoaded = true
//            self.horizontalScrollColv.reloadData()
//            
//            // Load videos for the first category
//            if let firstCategory = self.allCategories.first {
//                self.loadCategoryVideos(categoryId: Int(firstCategory.lang_key) ?? 0)
//            }
//        }
//    }
    
//    func parseAPIResponse(data: Data) -> CategoriesResponse {
//        let decoder = JSONDecoder()
//        do {
//            let response = try decoder.decode(CategoriesResponse.self, from: data)
//            return response
//        } catch {
//            handleDecodingError(error)
//            return CategoriesResponse(categories: [], categories_mood: [])
//        }
//    }
    
    func loadCategoryVideos(categoryId: Int) {
        Loader.shared.showLoader(on: self.view)
        let urlstring = Constants().kBaseURL + "/videos_home_thumbnails?category_id=\(categoryId)&community_id=\(communityId)"
        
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
        
        guard !isFetchingSearch else { return }
        isFetchingSearch = true
        
        if !isLoadMore {
            Loader.shared.showLoader(on: self.view)
            profileData = nil
            reelsData.removeAll()
            videosData.removeAll()
            searchUsers.removeAll()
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
        
        getApiResponseWithString(api: requestUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            
            defer {
                self.isFetchingSearch = false
            }
            
            if !isLoadMore {
                Loader.shared.hideLoader()
            }
            
            do {
                let decoder = JSONDecoder()
                // Don't use convertFromSnakeCase since we have explicit CodingKeys in all structs
                let apiResponse = try decoder.decode(DiscoverSearchAPIResponse.self, from: response)
                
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
                            self.reelsData.append(contentsOf: section.listVid ?? [])
                        } else {
                            self.videosData.append(contentsOf: section.listVid ?? [])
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
              searchCurrentPage < searchTotalPages,
              !isFetchingSearch else {
            return
        }
        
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

// MARK: - API Response Models
struct DiscoverSearchAPIResponse: Codable {
    let status: Bool?
    let message: String?
    let searchQuery: String?
    let pagination: DiscoverSearchPaginationMetadata?
    let profile: SearchProfile?
    let users: [DiscoverSearchUser]?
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

struct DiscoverSearchPaginationMetadata: Codable {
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

struct DiscoverSearchUser: Codable {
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
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(Int.self, forKey: .id)
        username = try container.decodeIfPresent(String.self, forKey: .username)
        channelName = try container.decodeIfPresent(String.self, forKey: .channelName)
        email = try container.decodeIfPresent(String.self, forKey: .email)
        avatar = try container.decodeIfPresent(String.self, forKey: .avatar)
        followers = try container.decodeIfPresent(Int.self, forKey: .followers)
        
        // Handle phone - can be String or Int
        if let phoneString = try? container.decodeIfPresent(String.self, forKey: .phone) {
            phone = phoneString
        } else if let phoneInt = try? container.decodeIfPresent(Int.self, forKey: .phone) {
            phone = String(phoneInt)
        } else {
            phone = nil
        }
    }
}

extension SearchProfile {
    init(user: DiscoverSearchUser) {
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

