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
        
        //setup tableViews and gestures
        setup()
        
        //load videos and reels
        self.loadData()
        
        // Delayed API call with weak self
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.getProfileInApp()
        }
        
        self.checkForInterruptedUploads()
        
        let unread = NotificationManager.shared.getUnreadCount()
        notificationsBtn.showBadge(count: unread)
    }
    
    override func onNetworkReconnect() {
        
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        
        //load videos and reels
        self.loadData()
        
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
