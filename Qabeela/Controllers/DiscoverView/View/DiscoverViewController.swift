//
//  DiscoverViewController.swift
//  Qabeela
//
//  Created by macbook pro on 02/07/2024.
//

import UIKit

class DiscoverViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var horizontalScrollColv: UICollectionView!
    @IBOutlet weak var horizontalColvHeight: NSLayoutConstraint!
    @IBOutlet weak var searchTblView: UITableView!
    @IBOutlet weak var noVideosLbl: UILabel!
    @IBOutlet weak var searchTextField: UITextField!
    @IBOutlet weak var dismissSearchContView: UIView!
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var joinAndUnjoinCommunityBtn: UIButton!
    
    var allCategories: [Categories] = []
    var categoryVideos = [Video]() // Videos for the selected category
    var searchedVideos = [Video]() // Videos matching the search query
    
    var profileData: SearchProfile?
    var reelsData: [SearchVideos] = []
    var videosData: [SearchVideos] = []
    var searchUsers: [SearchProfile] = [] // For storing multiple users from search
    
    var areCategoriesLoaded = false // Flag to indicate if categories are loaded
    var selectedIndex = 0 // Currently selected category index
    
    var searchWorkItem: DispatchWorkItem?
    
    // Pagination properties for search
    var searchCurrentPage = 1
    var searchTotalPages = 1
    var isFetchingSearch = false
    var searchPageLimit = 10
    var lastSearchQuery = ""
    
    var topTitle = ""
    var communityId = 0
    
    var isSearching = false {
        didSet {
            horizontalScrollColv.isHidden = isSearching
            horizontalColvHeight.constant = isSearching ? 0 : 50
            dismissSearchContView.isHidden = isSearching ? false : true
            searchTblView.isHidden = false
            searchTblView.reloadData()
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initialization()
//        loadCategories()
        getCategoriesByCommunity(communityID: communityId) { categories in
            self.handleCategoriesResponse(categories: categories)
        }
        noVideosLbl.isHidden = true
        updateJoinButtonState()
        
        //set a title as per selection
        self.titleLbl.text = topTitle
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
//        loadCategories()
        getCategoriesByCommunity(communityID: communityId) { categories in
            self.handleCategoriesResponse(categories: categories)
        }
    }
    
    //MARK: - Join Community
    func joinCommunity() {
        let urlString = Constants().kBaseURL + "/community_toggle_join?community_id=\(communityId)"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil,
                               urlEncoding: nil, jsonEncoding: .default,
                               method: .post, header: getHeaderContent()) { [weak self] response in
            
            guard let self = self else { return }
            
            do {
                let decoder = JSONDecoder()
                let apiResponse = try decoder.decode(CommunityResponse.self, from: response)
                
                DispatchQueue.main.async {
                    self.handleCommunityResponse(apiResponse)
                }
            } catch {
                print("Error decoding response: \(error)")
                DispatchQueue.main.async {
                    // Show error to user
                    self.showToast(message: "Failed to process request")
                }
            }
        }
    }
    
    private func handleCommunityResponse(_ response: CommunityResponse) {
        // Update button image
        let buttonImage = response.user_status == "joined" ?
            UIImage(named: "UnJoinIcon") : UIImage(named: "JoinIcon")
        joinAndUnjoinCommunityBtn.setImage(buttonImage, for: .normal)
        
        // Update joined communities list
        UserDefaults.standard.set(response.communities, forKey: Constants().joinedCommunities)
        
        // Show success message
        self.showToast(message: response.message)
    }
    
    func updateJoinButtonState() {
        let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
        let isJoined = joinedCommunities.contains(communityId)
        
        let buttonImage = isJoined ?
            UIImage(named: "UnJoinIcon") : UIImage(named: "JoinIcon")
        joinAndUnjoinCommunityBtn.setImage(buttonImage, for: .normal)
    }
    
    @objc func textFieldDidChange(_ textField: UITextField) {

        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        searchUsers.removeAll()
        
        searchWorkItem?.cancel() // Cancel any ongoing task

        let query = textField.text ?? ""
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        lastSearchQuery = trimmedQuery
        searchCurrentPage = 1
        searchTotalPages = 1

        let workItem = DispatchWorkItem { [weak self] in
            self?.search(query: trimmedQuery, page: 1, isLoadMore: false)
        }

        searchWorkItem = workItem

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: workItem)
    }
    
    @objc func textFieldBeginEditing(_ textField: UITextField) {
        isSearching = true
        horizontalColvHeight.constant = 0
        
    }
    
    @IBAction func joinAndUnjoinCommunityBtn(_ sender: UIButton) {
        self.joinCommunity()
    }
    
    @IBAction func dismissSearch(_ sender: UIButton) {
        searchTextField.resignFirstResponder()
        isSearching = false
        noVideosLbl.isHidden = true
        horizontalColvHeight.constant = 50
        searchTextField.text = ""
        
        // Clear search data
        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        searchUsers.removeAll()
        lastSearchQuery = ""
        searchCurrentPage = 1
        searchTotalPages = 1
        isFetchingSearch = false
        
        // Reload the currently selected category
        if !allCategories.isEmpty {
            let selectedCategoryId = Int(allCategories[selectedIndex].lang_key) ?? 0
            loadCategoryVideos(categoryId: selectedCategoryId)
        }
        
        searchTblView.reloadData()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension DiscoverViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        // Dismiss keyboard when user starts scrolling
        if isSearching {
            searchTextField.resignFirstResponder()
        }
    }
}

struct CommunityResponse: Codable {
    let status: Bool
    let message: String
    let user_status: String
    let communities: [Int]
}
