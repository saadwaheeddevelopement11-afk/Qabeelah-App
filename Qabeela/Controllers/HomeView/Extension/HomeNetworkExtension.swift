//
//  HomeNetwoekExtension.swift
//  Qabeela
//
//  Created by macbook pro on 18/02/2025.
//

import UIKit

extension HomeViewController {
    
    func loadData() {
        let dispatchGroup = DispatchGroup()
        dispatchGroup.enter()
        
        guard let urlString = buildHomeVideosURL(page: currentPage, limit: 10) else {
            dispatchGroup.leave()
            return
        }
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response)
            self.isLoadingVideos = false
            self.videos = self.parseJSON(data: response)
            self.videos = self.videos.shuffled()
            self.loadVideosWatchDurations(videos: self.videos) { [weak self] updatedVideos in
                // Don't reload table view here
                self?.videos = updatedVideos
            }
            print(self.videos)
            dispatchGroup.leave()
        }
        
        dispatchGroup.enter()
        
        let urlStringForReels = Constants().kBaseURL + "/shorts_mood?page=1&page_size=10"
        getApiResponseWithString(api: urlStringForReels, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            self.isLoadingReels = false
            self.paginatedReels = self.parseReelsJSON(data: response)
            self.reels = self.paginatedReels?.data ?? []
            self.reels = self.reels.shuffled() // This should now work
            print("Final reels from paginated and shuffled response: \(self.reels)")
            print(self.reels)
            dispatchGroup.leave()
        }
        
        dispatchGroup.notify(queue: .main) {
            // Reload the table view once both API calls are completed
            self.refreshControl.endRefreshing()
            self.videosTblView.reloadData()
        }
    }
    
    //    func loadData() {
    //        let dispatchGroup = DispatchGroup()
    //        dispatchGroup.enter()
    //
    //        let urlString = Constants().kBaseURL + "/home_videos?page=\(currentPage)&limit=10"
    //        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
    //            print(response)
    //            self.isLoadingVideos = false
    //            self.videos = self.parseJSON(data: response)
    //            self.videos = self.videos.shuffled()
    //            self.loadVideosWatchDurations(videos: self.videos) { [weak self] updatedVideos in
    //                DispatchQueue.main.async {
    //                    self?.videos = updatedVideos
    //                    self?.videosTblView.reloadData()
    //                }
    //            }
    //            print(self.videos)
    //            dispatchGroup.leave()
    //        }
    //
    //        dispatchGroup.enter()
    //
    //        let urlStringForReels = Constants().kBaseURL + "/shorts_mood?page=1&page_size=10"
    //        getApiResponseWithString(api: urlStringForReels, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
    //            self.isLoadingReels = false
    //            self.paginatedReels = self.parseReelsJSON(data: response)
    //            self.reels = self.paginatedReels?.data ?? []
    //            self.reels = self.reels.shuffled()
    //            print("Final reels from pagoinated and shuffled response: \(self.reels)")
    //            print(self.reels)
    //            dispatchGroup.leave()
    //        }
    //
    //        dispatchGroup.notify(queue: .main) {
    //            // Reload the table view once both API calls are completed
    //            DispatchQueue.main.async {
    //                self.refreshControl.endRefreshing()
    //                self.videosTblView.reloadData()
    //            }
    //        }
    //    }
    
    // Paginated videos
    func loadVideos(page: Int) {
        guard !isFetchingMore, !isLastPage else { return }
        
        isFetchingMore = true
        print("Fetching page: \(page)") // Debugging log
        
        guard let urlString = buildHomeVideosURL(page: page, limit: 10) else {
            self.isFetchingMore = false
            self.isLoadingVideos = false
            return
        }
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            DispatchQueue.main.async {
                self.isFetchingMore = false
                self.isLoadingVideos = false
                
                if self.refreshControl.isRefreshing {
                    self.refreshControl.endRefreshing()
                }
                
                let fetchedVideos = self.parseJSON(data: response)
                
                if fetchedVideos.isEmpty {
                    self.isLastPage = true // Stop pagination when no more data
                    return
                }
                
                if page == 1 {
                    self.videos = fetchedVideos.shuffled()
                } else {
                    self.videos.append(contentsOf: fetchedVideos.shuffled())
                }
                
                self.videosTblView.reloadData()
            }
        }
    }
    
    //Get the latest user Profile
    func getProfileInApp() {
        getAPIResponse(api: .profileInApp, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print("Profile Response: \(response as Any)")
            self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
            self.saveUserProfile(json: self.userProfile)
            DispatchQueue.main.async {
                print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
            }
        }
    }
    
    // Function to parse JSON data
    func parseProfileInfo(jsonData: Data) -> [UserProfile]? {
        do {
            let decoder = JSONDecoder()
            let newsItems = try decoder.decode([UserProfile].self, from: jsonData)
            return newsItems
        } catch {
            handleDecodingError(error)
            return nil
        }
    }
    
    // Helper function to save user profile
    private func saveUserProfile(json: [UserProfile]?) {
        UserDefaults.standard.set(json?.first?.id as? Int ?? 0, forKey: Constants().kUserID)
        UserDefaults.standard.set(json?.first?.username as? String ?? "", forKey: Constants().kUserName)
        UserDefaults.standard.set(json?.first?.email as? String ?? "", forKey: Constants().kEmail)
        UserDefaults.standard.set(json?.first?.gender as? String ?? "", forKey: Constants().kGender)
        UserDefaults.standard.set(json?.first?.isPassword as? String ?? "", forKey: Constants().kPassword)
        UserDefaults.standard.set(json?.first?.firstName as? String ?? "", forKey: Constants().kFirstName)
        UserDefaults.standard.set(json?.first?.lastName as? String ?? "", forKey: Constants().kLastName)
        UserDefaults.standard.set(json?.first?.age as? Int ?? 0, forKey: Constants().kAge)
        UserDefaults.standard.set(json?.first?.phone as? Int ?? 0, forKey: Constants().kPhone)
        UserDefaults.standard.set(json?.first?.channelName as? String ?? "", forKey: Constants().kChannelName)
        UserDefaults.standard.set(json?.first?.avatar as? String ?? "", forKey: Constants().kAvatar)
        UserDefaults.standard.set(json?.first?.cover as? String ?? "", forKey: Constants().kCover)
        UserDefaults.standard.set(json?.first?.likes as? Int ?? 0, forKey: Constants().kLikes)
        UserDefaults.standard.set(json?.first?.dislikes as? Int ?? 0, forKey: Constants().kDislikes)
        UserDefaults.standard.set(json?.first?.followers as? Int ?? 0, forKey: Constants().kFollowers)
        UserDefaults.standard.set(json?.first?.views as? Int ?? 0, forKey: Constants().kViews)
        UserDefaults.standard.synchronize()
    }
}
