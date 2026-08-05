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
        
        // Reset loading state at the beginning of a fresh home load.
        isLoadingVideos = true
        isLoadingReels = true
        videosTblView.reloadData()
        
        dispatchGroup.enter()
        if let urlString = buildHomeVideosURL(page: currentPage, limit: 10) {
            getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent(), invokeCompletionOnFailure: true) { [weak self] response in
                guard let self = self else {
                    dispatchGroup.leave()
                    return
                }
                DispatchQueue.main.async {
                    self.isLoadingVideos = false
                    self.videos = self.parseJSON(data: response).shuffled()
                    self.loadVideosWatchDurations(videos: self.videos) { [weak self] updatedVideos in
                        DispatchQueue.main.async {
                            self?.videos = updatedVideos
                            self?.videosTblView.reloadData()
                        }
                    }
                    // Render videos immediately even if reels API is still pending.
                    self.videosTblView.reloadData()
                    dispatchGroup.leave()
                }
            }
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.isLoadingVideos = false
                self?.videosTblView.reloadData()
                dispatchGroup.leave()
            }
        }
        
        dispatchGroup.enter()
        let urlStringForReels = Constants().kBaseURL + "/shorts_mood?page=1&page_size=10"
        getApiResponseWithString(api: urlStringForReels, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent(), invokeCompletionOnFailure: true) { [weak self] response in
            guard let self = self else {
                dispatchGroup.leave()
                return
            }
            DispatchQueue.main.async {
                self.isLoadingReels = false
                self.paginatedReels = self.parseReelsJSON(data: response)
                self.reels = (self.paginatedReels?.data ?? []).shuffled()
                // Render reels immediately without waiting for videos refresh chain.
                self.videosTblView.reloadData()
                dispatchGroup.leave()
            }
        }
        
        dispatchGroup.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            self.refreshControl.endRefreshing()
            self.videosTblView.reloadData()
        }
    }
    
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
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent(), invokeCompletionOnFailure: true) { response in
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
            
            // Update OneSignal user data after profile is saved
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                appDelegate.setOneSignalUserData()
            }
            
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
