//
//  NotificationsViewController.swift
//  Qabeela
//
//  Created by macbook pro on 09/01/2025.
//

import UIKit
import RealmSwift

class NotificationsViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var notificationsTableV: UITableView!
    @IBOutlet weak var noNotificationsLbl: UILabel!
//    @IBOutlet weak var loadingIndicator: UIActivityIndicatorView!
    
    var videos = [Video]()
    var reels = [Reel]()
    var paginatedReels: PaginatedReels?
    var notifications: [NotificationData] = []
    
    // Pagination properties
    private var currentPage = 1
    private var totalPages = 1
    private var isLoading = false
    private var hasMoreData = true
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupTableView()
        setupUI()
        
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            fetchNotificationsFromAPI()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        NotificationManager.shared.resetUnreadCount()
        UIApplication.shared.applicationIconBadgeNumber = 0
    }
    
    private func setupTableView() {
        notificationsTableV.delegate = self
        notificationsTableV.dataSource = self
        notificationsTableV.register(UINib(nibName: "NotificationsTableViewCell", bundle: .main), forCellReuseIdentifier: "NotificationsTableViewCell")
        notificationsTableV.refreshControl = UIRefreshControl()
        notificationsTableV.refreshControl?.addTarget(self, action: #selector(refreshNotifications), for: .valueChanged)
    }
    
    private func setupUI() {
        noNotificationsLbl.isHidden = true
        Loader.shared.hideLoader()
    }
    
    @objc private func refreshNotifications() {
        currentPage = 1
        hasMoreData = true
        notifications.removeAll()
        fetchNotificationsFromAPI()
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            refreshNotifications()
        }
    }
    
    func fetchNotificationsFromAPI() {
        guard !isLoading && hasMoreData else { return }
        
        isLoading = true
        let apiUrl = Constants().kBaseURL + "/notification_list?page=\(currentPage)"
        
        if currentPage == 1 {
            Loader.shared.showLoader(on: self.view)
        }
        
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = false
                self.notificationsTableV.refreshControl?.endRefreshing()
                Loader.shared.hideLoader()
//                self.loadingIndicator.stopAnimating()
            }
            
            do {
                let decoder = JSONDecoder()
                let notificationResponse = try decoder.decode(NotificationResponse.self, from: response)
                
                DispatchQueue.main.async {
                    if self.currentPage == 1 {
                        self.notifications = notificationResponse.data
                    } else {
                        self.notifications.append(contentsOf: notificationResponse.data)
                    }
                    
                    // Update pagination info
                    if let pagination = notificationResponse.pagination {
                        self.currentPage = pagination.currentPage ?? 1
                        self.totalPages = pagination.totalPages ?? 1
                        self.hasMoreData = (self.currentPage ?? 1) < (self.totalPages ?? 1)
                    }
                    
                    self.updateUI()
                }
            } catch {
                print("Error decoding notification data: \(error)")
                DispatchQueue.main.async {
                    self.showErrorAlert(message: "Failed to load notifications")
                }
            }
        }
    }
    
    private func updateUI() {
        if notifications.isEmpty {
            self.notificationsTableV.isHidden = true
            self.noNotificationsLbl.isHidden = false
            self.noNotificationsLbl.text = "No notifications yet"
        } else {
            self.notificationsTableV.isHidden = false
            self.noNotificationsLbl.isHidden = true
            self.notificationsTableV.reloadData()
        }
    }
    
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        self.present(alert, animated: true)
    }
    
    private func loadNextPage() {
        guard !isLoading && hasMoreData else { return }
        currentPage += 1
//        loadingIndicator.startAnimating()
        
        fetchNotificationsFromAPI()
    }
    
    func getVideoByVideoId(videoId: Int) {
        Loader.shared.showLoader(on: self.view)
        let apiUrl = Constants().kBaseURL + "/videos?video_id=\(videoId)"
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print(response as Any)
            self.videos = self.parseJSON(data: response)
            if self.videos.first?.isShort == 1 {
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                    self.reels = self.parseReels(data: response) ?? []
                    vc.paginatedReels?.data = self.reels
                    vc.reels = self.reels
                    vc.currentPlayingIndex = IndexPath(index: 0)
                    vc.playReelID = self.reels.first?.videoID
                    vc.currentPage = 1
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            } else {
                if let videoPlayerVC = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                    videoPlayerVC.selectedVideo = self.videos.first
                    self.navigationController?.pushViewController(videoPlayerVC, animated: true)
                    guard let storedVC = storedPlayerVC else {
                        return
                    }

                    // Stop PiP before restoring
                    if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                        pipController.stopPictureInPicture()
                    }
                }
            }
        }
    }
    
    func parseReels(data: Data) -> [Reel]? {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode([Reel].self, from: data)
            return reels
        } catch {
            print(error)
            handleDecodingError(error)
            return nil
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension NotificationsViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return notifications.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "NotificationsTableViewCell", for: indexPath) as? NotificationsTableViewCell else {
            return UITableViewCell()
        }
        
        let notification = notifications[indexPath.row]
        
        // Configure cell with new data
        cell.titleLbl?.text = notification.title ?? notification.username ?? "Notification"
        cell.descriptionLbl?.text = notification.text
        cell.dateLbl.text = timeAgo(from: Int(notification.time ?? "") ?? 0)
        
        // Use avatar image if available, otherwise use thumbnail
        if let avatarUrl = notification.avatar, let url = URL(string: avatarUrl), avatarUrl != "https://reels.ideationtec.live/None" {
            cell.profileImg.sd_setImage(with: url, placeholderImage: UIImage(named: "placeholder_avatar"))
            cell.profileImg.isHidden = false
        } else {
            cell.profileImg.isHidden = true
        }
        
        
        if let thumbnailUrl = notification.thumbnail, let url = URL(string: thumbnailUrl), thumbnailUrl != "https://reels.ideationtec.live/None" {
            cell.notificationImg.sd_setImage(with: url, placeholderImage: UIImage(named: "placeholder_avatar"))
            cell.notificationImg.isHidden = false
        } else {
            cell.notificationImg.isHidden = true
        }
                
        // Set notification type icon based on type
        cell.setNotificationType(notification.type)
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let notification = notifications[indexPath.row]
        tableView.deselectRow(at: indexPath, animated: true)
        
        handleNotificationTap(notification)
    }
    
    private func handleNotificationTap(_ notification: NotificationData) {
        guard let type = notification.type else { return }
        
        switch type {
        case "subscribed_u", "unsubscribed_u":
            navigateToProfile(notification)
            
        case "liked_ur_video", "commented_ur_video", "replied_2ur_comment":
            if let videoId = notification.videoId, videoId != 0 {
                getVideoByVideoId(videoId: videoId)
            }
            
        case "liked_ur_comment", "disliked_ur_comment":
            // For comment-related notifications, navigate to video with comments section focused
            if let videoId = notification.videoId, videoId != 0 {
                navigateToVideoWithComments(videoId: videoId)
            }
            
        default:
            print("Unhandled notification type: \(type)")
            // Fallback: if there's a videoId, try to play the video
            if let videoId = notification.videoId, videoId != 0 {
                getVideoByVideoId(videoId: videoId)
            }
        }
    }
    
    private func navigateToProfile(_ notification: NotificationData) {
        if let profileVC = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
            profileVC.otherUserID = notification.notifierId ?? 0
            profileVC.isOtherProfile = true
            self.navigationController?.pushViewController(profileVC, animated: true)
        }
    }
    
    private func navigateToVideoWithComments(videoId: Int) {
        // Implement navigation to video player with comments section focused
        getVideoByVideoId(videoId: videoId)
        // You might want to add a delegate or notification to focus on comments
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 100
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Load more data when reaching the end
        if indexPath.row == notifications.count - 2 && hasMoreData {
            loadNextPage()
        }
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] (_, _, completion) in
            self?.deleteNotification(at: indexPath)
            completion(true)
        }
        
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
    
    private func deleteNotification(at indexPath: IndexPath) {
        // Implement delete functionality if your API supports it
        // For now, just remove from local array
        notifications.remove(at: indexPath.row)
        notificationsTableV.deleteRows(at: [indexPath], with: .automatic)
        
        if notifications.isEmpty {
            updateUI()
        }
    }
}
