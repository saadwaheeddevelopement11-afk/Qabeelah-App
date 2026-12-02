//
//  HomeViewController.swift
//  Qabeela
//
//  Created by macbook pro on 02/07/2024.
//

import UIKit
import RealmSwift

class HomeViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var videosTblView: UITableView!
    @IBOutlet weak var notificationsBtn: UIButton!
    
    var videos = [Video]()
    var reels = [Reel]()
    var paginatedReels: PaginatedReels?
    var userProfile = [UserProfile]()
    
    var continueWatchingItems: [ContinueWatchingItem] = []
    let continueWatchingPreferredRow = 4
    
    var isLoadingVideos = true
    var isLoadingReels = true
    
    let refreshControl = UIRefreshControl()
    
    var currentPage = 1
    var totalPages = 1
    var isFetchingMore = false
    var isFetching = false
    var isLastPage = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(updateViewCount(_:)),
                                               name: ViewTracker.countDidUpdate, object: nil)
        
        //setup tableViews and gestures
        setup()
        
        fetchContinueWatchingVideos()
        
        self.loadData()
        
        // Check if user is logged in before calling profile API
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Delayed API call with weak self
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
                self?.getProfileInApp()
            }
        } else {
            print("⛔️ User not logged in. Skipping profile API call.")
        }
        
        self.checkForInterruptedUploads()
        
        let unread = NotificationManager.shared.getUnreadCount()
        notificationsBtn.showBadge(count: unread)
        
        // Update joined communities list in background
        updateJoinedCommunitiesList()
    }
    
    // MARK: - Home tab reselect handling
    /// Called when user taps the Home tab while already on Home.
    /// Scrolls to top and reloads first page.
    func handleHomeReselected() {
        guard isViewLoaded else { return }
        
        // Scroll to top first
        let topOffsetY = -videosTblView.adjustedContentInset.top
        videosTblView.setContentOffset(CGPoint(x: 0, y: max(0, topOffsetY)), animated: true)
        
        // Reset pagination state
        currentPage = 1
        isFetchingMore = false
        isFetching = false
        isLastPage = false
        isLoadingVideos = true
        
        // Clear and reload with page=1
        videos.removeAll()
        videosTblView.reloadData()
        loadVideos(page: currentPage)
    }
    
    override func onNetworkReconnect() {
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        
        //load videos and reels
        self.loadData()
        
        // Check if user is logged in before calling profile API
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {
            print("⛔️ User not logged in. Skipping profile API call.")
            return
        }
        
        // Delayed API call with weak self
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.getProfileInApp()
        }
    }
    
    private func checkForInterruptedUploads() {
        let realm = try! Realm()
        let interruptedUploads = realm.objects(MediaRecord.self)
            .filter("uploadStatus == %@", UploadStatuses.pendingUpload.rawValue)
        
        for record in interruptedUploads {
            // Mark as failed if last attempt was more than 1 hour ago
            if record.createdAt.timeIntervalSinceNow < -10800 {
                try! realm.write {
                    record.uploadStatus = UploadStatuses.failToUpload.rawValue
                }
            }
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.tabBarController?.tabBar.isHidden = false
        
        fetchContinueWatchingVideos()
        
        // Update joined communities list when returning to home screen
        updateJoinedCommunitiesList()
        
        loadVideosWatchDurations(videos: videos) { [weak self] updatedVideos in
            DispatchQueue.main.async {
                self?.videos = updatedVideos
                self?.videosTblView.reloadData()
            }
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        self.tabBarController?.tabBar.isHidden = false
    }
    
    func fetchContinueWatchingVideos() {
        // Fetch from server instead of Realm
        VideoHistoryService.shared.fetchVideoTimeList(pageNumber: 1, perPage: 20) { [weak self] items, error in
            guard let self = self else { return }
            
            if let error = error {
                print("⚠️ Failed to fetch video history: \(error.localizedDescription)")
                self.continueWatchingItems = []
                DispatchQueue.main.async {
                    self.videosTblView.reloadData()
                }
                return
            }
            
            guard let items = items else {
                self.continueWatchingItems = []
                DispatchQueue.main.async {
                    self.videosTblView.reloadData()
                }
                return
            }
            
            // Only keep regular videos (is_short == 0)
            let videoItems = items.filter { $0.isShort == 0 }
            let videoIds = videoItems.map { $0.videoId }
            
            // Filter out blocked / deleted videos before showing the list
            VideoHistoryService.shared.fetchDisabledVideoIds(videoIds) { [weak self] blockedIds in
                guard let self = self else { return }
                
                self.continueWatchingItems = videoItems.compactMap { item in
                    guard !blockedIds.contains(item.videoId) else {
                        print("🚫 Removed blocked/deleted video \(item.videoId) from continue watching")
                        return nil
                    }
                    
                    let playedSeconds = VideoHistoryService.durationStringToSeconds(item.durationPlayed)
                    let totalSeconds  = VideoHistoryService.durationStringToSeconds(item.duration)
                    
                    let progress: Float = totalSeconds > 0
                    ? Float(min(Double(playedSeconds) / Double(totalSeconds), 1.0))
                    : 0
                    
                    return ContinueWatchingItem(
                        videoID: item.videoId,
                        userID: nil,
                        title: item.title,
                        thumbnailURL: item.thumbnail,
                        videoLocation: nil,
                        duration: item.duration,
                        watchedDuration: Double(playedSeconds),
                        username: nil,
                        avatarURL: nil,
                        resumeFromText: "Continue watching from \(item.durationPlayed)",
                        progress: progress
                    )
                }
                
                self.videosTblView.reloadData()
            }
        }
    }
    
    private func continueWatchingHideIDsValue() -> String? {
        let ids = Set(continueWatchingItems.map { $0.videoID }.filter { $0 > 0 })
        guard !ids.isEmpty else { return nil }
        let sortedIds = ids.sorted()
        return sortedIds.map { String($0) }.joined(separator: ", ")
    }
    
    func buildHomeVideosURL(page: Int, limit: Int) -> String? {
        guard var components = URLComponents(string: Constants().kBaseURL + "/home_videos") else {
            return nil
        }
        
        var queryItems: [URLQueryItem] = [
            URLQueryItem(name: "page", value: "\(page)"),
            URLQueryItem(name: "limit", value: "\(limit)")
        ]
        
        if let hideIDsValue = continueWatchingHideIDsValue() {
            queryItems.append(URLQueryItem(name: "hide_ids", value: hideIDsValue))
        }
        
        components.queryItems = queryItems
        return components.url?.absoluteString
    }
    
    private func totalSecondsFromDuration(_ duration: String?) -> Double? {
        guard let duration = duration, !duration.isEmpty else { return nil }
        
        let components = duration.split(separator: ":").map { Double($0) ?? 0 }
        switch components.count {
        case 3:
            let hours = components[0]
            let minutes = components[1]
            let seconds = components[2]
            return (hours * 3600) + (minutes * 60) + seconds
        case 2:
            let minutes = components[0]
            let seconds = components[1]
            return (minutes * 60) + seconds
        case 1:
            return components.first
        default:
            if let numeric = Double(duration) {
                return numeric
            }
            return nil
        }
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let offsetY = scrollView.contentOffset.y
        let contentHeight = scrollView.contentSize.height
        let frameHeight = scrollView.frame.size.height
        
        if offsetY > contentHeight - frameHeight * 1.5 {
            if !isFetchingMore {
                currentPage += 1
                loadVideos(page: currentPage)
            }
        }
    }
    
    @objc func refresh(_ sender: AnyObject) {
        // Code to refresh table view
        self.currentPage = 1
        self.videos.removeAll()
        self.videosTblView.reloadData()
        self.loadVideos(page: currentPage)
    }
    
    @objc func goToProfileBtnTapped(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
            vc.otherUserID = self.videos[sender.tag].userID ?? 0
            vc.isOtherProfile = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func notificationsBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "NotificationsViewController") as? NotificationsViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func goToSearchBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SearchViewController") as? SearchViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    //MARK: - Network Management
    //    override func onNetworkReconnect() {
    //        super.onNetworkReconnect()
    //        // Reload your data here
    //        loadVideos()
    //    }
    
    override func onNetworkDisconnected() {
        super.onNetworkDisconnected()
        // Pause operations
    }
    
    //    private func loadVideos() {
    //        guard canPerformNetworkOperation() else {
    //            return
    //        }
    //
    //        // Use lower quality on cellular
    //        let quality = shouldLimitDataUsage() ? .low : .high
    //        // Your API call here
    //    }
    
    // MARK: - Update Joined Communities List
    /// Updates the joined communities list in UserDefaults by calling the API with community_id=0
    /// This runs in the background and doesn't affect UI performance
    func updateJoinedCommunitiesList() {
        // Run on background queue to avoid blocking UI
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let urlString = Constants().kBaseURL + "/community_toggle_join?community_id=0"
            
            self?.getApiResponseWithString(
                api: urlString,
                querUrl: nil,
                parameter: nil,
                urlEncoding: nil,
                jsonEncoding: .default,
                method: .post,
                header: self?.getHeaderContent()
            ) { response in
                do {
                    let decoder = JSONDecoder()
                    let communityResponse = try decoder.decode(CommunityResponse.self, from: response)
                    
                    // Update UserDefaults with the latest joined communities list
                    DispatchQueue.main.async {
                        UserDefaults.standard.set(communityResponse.communities, forKey: Constants().joinedCommunities)
                        print("✅ Updated joined communities list: \(communityResponse.communities)")
                    }
                } catch {
                    print("⚠️ Error decoding joined communities response: \(error.localizedDescription)")
                }
            }
        }
    }
}

extension UIButton {
    private struct AssociatedKeys {
        static var badgeLabel = "badgeLabel"
    }
    
    private var badgeLabel: UILabel? {
        get { return objc_getAssociatedObject(self, &AssociatedKeys.badgeLabel) as? UILabel }
        set { objc_setAssociatedObject(self, &AssociatedKeys.badgeLabel, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }
    
    func showBadge(count: Int) {
        if badgeLabel == nil {
            // Create badge label
            let badge = UILabel()
            badge.textColor = .white
            badge.backgroundColor = .red
            badge.font = UIFont.systemFont(ofSize: 12, weight: .bold)
            badge.textAlignment = .center
            badge.layer.cornerRadius = 10
            badge.layer.masksToBounds = true
            badge.translatesAutoresizingMaskIntoConstraints = false
            addSubview(badge)
            
            // Constraints to position at top-right
            NSLayoutConstraint.activate([
                badge.topAnchor.constraint(equalTo: self.topAnchor, constant: 0),
                badge.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: 0),
                badge.heightAnchor.constraint(equalToConstant: 20),
                badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 20)
            ])
            
            badgeLabel = badge
        }
        
        badgeLabel?.isHidden = count == 0
        badgeLabel?.text = count > 99 ? "99+" : "\(count)"
    }
    
    func hideBadge() {
        badgeLabel?.isHidden = true
    }
}

struct ContinueWatchingItem {
    let videoID: Int
    let userID: Int?
    let title: String
    let thumbnailURL: String?
    let videoLocation: String?
    let duration: String?
    let watchedDuration: Double
    let username: String?
    let avatarURL: String?
    let resumeFromText: String
    let progress: Float
}
