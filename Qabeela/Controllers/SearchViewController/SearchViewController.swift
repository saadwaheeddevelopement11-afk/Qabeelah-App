//
//  SearchViewController.swift
//  Qabeela
//
//  Created by macbook pro on 25/08/2025.
//

import UIKit
import SDWebImage

class SearchViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var horizontalScrollColv: UICollectionView!
    @IBOutlet weak var horizontalColvHeight: NSLayoutConstraint!
    @IBOutlet weak var searchTblView: UITableView!
    @IBOutlet weak var noVideosLbl: UILabel!
    @IBOutlet weak var searchTextField: UITextField!
    @IBOutlet weak var dismissSearchContView: UIView!
    
    var allCategories: [Category] = []
    var categoryVideos = [Video]() // Videos for the selected category
    var searchedVideos = [Video]() // Videos matching the search query
    
    var profileData: SearchProfile?
    var reelsData: [SearchVideos] = []
    var videosData: [SearchVideos] = []
    var searchUsers: [SearchProfile] = []
    
    var searchCurrentPage = 1
    var searchTotalPages = 1
    var isFetchingSearch = false
    let searchPageLimit = 10
    var lastSearchQuery: String = ""
    
    // Memory optimization: Limit maximum pages to prevent excessive data loading
    let maxSearchPages = 10 // Maximum pages to load (prevents unbounded growth)
    
    // Memory optimization: Limit data arrays to prevent unbounded growth
    private let maxReelsDataCount = 100  // Maximum reels to keep in memory
    private let maxVideosDataCount = 200 // Maximum videos to keep in memory
    private let maxSearchUsersCount = 50  // Maximum users to keep in memory
    
    var areCategoriesLoaded = false // Flag to indicate if categories are loaded
    var selectedIndex = 0 // Currently selected category index
    
    var searchWorkItem: DispatchWorkItem?
    var currentSearchTask: URLSessionDataTask? // Track current API request to cancel if needed
    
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
        configureImageCache()
        configureTableViewForSmoothScrolling()
        loadCategories()
        noVideosLbl.isHidden = true
    }
    
    /// Configure table view for smooth scrolling
    private func configureTableViewForSmoothScrolling() {
        // Optimize table view for smooth scrolling
        searchTblView.estimatedRowHeight = 0 // Disable estimated height for better performance
        searchTblView.rowHeight = UITableView.automaticDimension
        
        // SDWebImage handles prefetching automatically with transformers
        // No need for manual prefetching which can cause flickering
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Cancel any ongoing searches
        searchWorkItem?.cancel()
        searchWorkItem = nil
        currentSearchTask?.cancel()
        currentSearchTask = nil
        isFetchingSearch = false
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        
        // Aggressively clear memory when view disappears
        if !isSearching {
            clearSearchData()
            clearImageCache()
        }
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Aggressively clear memory when warning is received
        clearImageCache()
        trimDataArrays()
        
        // Force garbage collection by clearing large data structures
        if isSearching {
            // If memory is critical, clear some search results
            if reelsData.count > 50 {
                reelsData.removeFirst(reelsData.count - 50)
            }
            if videosData.count > 100 {
                videosData.removeFirst(videosData.count - 100)
            }
            if searchUsers.count > 25 {
                searchUsers.removeFirst(searchUsers.count - 25)
            }
            searchTblView.reloadData()
        }
    }
    
    deinit {
        // Clean up when view controller is deallocated
        clearImageCache()
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        loadCategories()
    }
    
    @objc func textFieldDidChange(_ textField: UITextField) {
        // Cancel any ongoing search requests immediately
        searchWorkItem?.cancel()
        searchWorkItem = nil
        currentSearchTask?.cancel()
        currentSearchTask = nil
        isFetchingSearch = false
        
        // Clear data immediately to free memory
        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        searchUsers.removeAll()
        
        // Clear image cache for visible cells
        clearImageCache()
        
        let query = textField.text ?? ""
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Don't search if query is empty
        guard !trimmedQuery.isEmpty else {
            searchTblView.reloadData()
            return
        }
        
        lastSearchQuery = trimmedQuery
        searchCurrentPage = 1
        searchTotalPages = 1

        let workItem = DispatchWorkItem { [weak self] in
            guard let self = self else { return }
            // Double-check we're still the active search
            guard self.lastSearchQuery == trimmedQuery else { return }
            self.search(query: trimmedQuery, page: 1, isLoadMore: false)
        }

        searchWorkItem = workItem

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: workItem) // Increased debounce to 0.5s
    }
    
    @objc func textFieldBeginEditing(_ textField: UITextField) {
        isSearching = true
        horizontalColvHeight.constant = 0
        
    }
    
    @IBAction func dismissSearch(_ sender: UIButton) {
        searchTextField.resignFirstResponder()
        isSearching = false
        noVideosLbl.isHidden = true
        horizontalColvHeight.constant = 50
        searchTextField.text = ""
        searchCurrentPage = 1
        searchTotalPages = 1
        isFetchingSearch = false
        lastSearchQuery = ""
        
        // Clear search data
        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        searchUsers.removeAll()
        
        // Reload the currently selected category
        if !allCategories.isEmpty {
            let selectedCategoryId = Int(allCategories[selectedIndex].lang_key) ?? 0
            loadCategoryVideos(categoryId: selectedCategoryId)
        }
        
        searchTblView.reloadData()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        // Clear data before leaving
        clearSearchData()
        self.navigationController?.popViewController(animated: true)
    }
    
    // MARK: - Memory Management
    
    /// Configure SDWebImage cache limits to prevent excessive memory usage
    private func configureImageCache() {
        // Configure the default cache config (affects all SDWebImage caches)
        // Note: This should ideally be done in AppDelegate before any caches are created
        // but we'll configure it here as well to ensure limits are set
        let defaultConfig = SDImageCacheConfig.default
        
        // Limit memory cache to 50MB (default is unlimited)
        defaultConfig.maxMemoryCost = 50 * 1024 * 1024 // 50MB
        defaultConfig.maxMemoryCount = 100 // Maximum 100 images in memory
        
        // Limit disk cache to 200MB (default is 0 = unlimited)
        defaultConfig.maxDiskSize = 200 * 1024 * 1024 // 200MB
        
        // Clear expired cache when app enters background
        defaultConfig.shouldRemoveExpiredDataWhenEnterBackground = true
        
        // For the already-initialized shared cache, we need to access its memory and disk caches directly
        // Since config is read-only, we'll rely on clearMemory() calls and the defaultConfig settings
        // The memory cache limits will be enforced when new images are cached
    }
    
    
    /// Clear image cache to free memory
    private func clearImageCache() {
        SDImageCache.shared.clearMemory()
    }
    
    /// Trim data arrays to prevent unbounded growth
    private func trimDataArrays() {
        if reelsData.count > maxReelsDataCount {
            reelsData.removeFirst(reelsData.count - maxReelsDataCount)
        }
        if videosData.count > maxVideosDataCount {
            videosData.removeFirst(videosData.count - maxVideosDataCount)
        }
        if searchUsers.count > maxSearchUsersCount {
            searchUsers.removeFirst(searchUsers.count - maxSearchUsersCount)
        }
    }
    
    /// Clear all search data
    private func clearSearchData() {
        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        searchUsers.removeAll()
        searchTblView.reloadData()
    }
}

extension SearchViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        // Dismiss keyboard when user starts scrolling
        if isSearching {
            searchTextField.resignFirstResponder()
        }
    }
}
