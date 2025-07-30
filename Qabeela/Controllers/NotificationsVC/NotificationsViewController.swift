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
    
//    var notifications: Results<NotificationRecord>?
//    var notificationToken: NotificationToken? // Token to observe changes
//    let realm = try! Realm()
    
    var videos = [Video]()
    var reels = [Reel]()
    
    var paginatedReels: PaginatedReels?
    
    var notifications: [NotificationData] = []
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Setup table view
        notificationsTableV.delegate = self
        notificationsTableV.dataSource = self
        notificationsTableV.register(UINib(nibName: "NotificationsTableViewCell", bundle: .main), forCellReuseIdentifier: "NotificationsTableViewCell")
        
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            fetchNotificationsFromAPI()
        }
        
        // Fetch notifications and observe changes
//        fetchNotifications()
//        addRealmObserver()
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            fetchNotificationsFromAPI()
        }
    }
    
    func fetchNotificationsFromAPI() {
        let apiUrl = "https://apis.qabeelah.com/api/notification_list"
        
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            guard let self = self else { return }
            
                do {
                    let decoder = JSONDecoder()
                    let notificationResponse = try decoder.decode(NotificationResponse.self, from: response)
                    self.notifications = notificationResponse.data
                    
                    DispatchQueue.main.async {
                        if self.notifications.isEmpty {
                            self.notificationsTableV.isHidden = true
                            self.noNotificationsLbl.isHidden = false
                        } else {
                            self.notificationsTableV.isHidden = false
                            self.noNotificationsLbl.isHidden = true
                            self.notificationsTableV.reloadData()
                        }
                    }
                } catch {
                    print("Error decoding notification data: \(error)")
                }
        }
    }
    
//    func fetchNotifications() {
//        notifications = realm.objects(NotificationRecord.self).sorted(byKeyPath: "receivedAt", ascending: false)
//        if notifications?.count == 0 {
//            notificationsTableV.isHidden = true
//            noNotificationsLbl.isHidden = false
//        } else {
//            notificationsTableV.isHidden = false
//            noNotificationsLbl.isHidden = true
//        }
//    }
    
//    func addRealmObserver() {
//        // Ensure notifications are fetched
//        guard let notifications = notifications else { return }
//        
//        // Observe changes
//        notificationToken = notifications.observe { [weak self] changes in
//            guard let tableView = self?.notificationsTableV else { return }
//            
//            switch changes {
//            case .initial:
//                // Initial data loaded
//                tableView.reloadData()
//                
//            case .update(_, let deletions, let insertions, let modifications):
//                // Handle updates (insertions, deletions, modifications)
//                tableView.performBatchUpdates {
//                    // Handle deletions
//                    let deletionIndexPaths = deletions.map { IndexPath(row: $0, section: 0) }
//                    tableView.deleteRows(at: deletionIndexPaths, with: .automatic)
//                    
//                    // Handle insertions
//                    let insertionIndexPaths = insertions.map { IndexPath(row: $0, section: 0) }
//                    tableView.insertRows(at: insertionIndexPaths, with: .automatic)
//                    
//                    // Handle modifications
//                    let modificationIndexPaths = modifications.map { IndexPath(row: $0, section: 0) }
//                    tableView.reloadRows(at: modificationIndexPaths, with: .automatic)
//                }
//                
//            case .error(let error):
//                // Handle error
//                print("Realm notification error: \(error.localizedDescription)")
//            }
//        }
//    }
    
//    deinit {
//        // Invalidate the token when the view controller is deinitialized
//        notificationToken?.invalidate()
//    }
    
    func getVideoByVideoId(videoId: Int) {
        
        Loader.shared.showLoader(on: self.view)
        let apiUrl = "https://apis.qabeelah.com/api/videos?video_id=\(videoId)"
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
   
    // MARK: - UITableViewDataSource Methods
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return notifications.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "NotificationsTableViewCell", for: indexPath) as? NotificationsTableViewCell else { return UITableViewCell() }
        
        let notification = notifications[indexPath.row]
//        cell.titleLbl?.text = notification.text
        cell.descriptionLbl?.text = notification.text
        print(notification.time ?? "")
        cell.dateLbl.text = timeAgo(from: Int(notification.time ?? "") ?? 0)
//        if let url = URL(string: notification.userImage) {
//            cell.profileImg.sd_setImage(with: url)
//        }
        
        if let url = URL(string: notification.thumbnail ?? "") {
            cell.notificationImg.sd_setImage(with: url)
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let notification = notifications[indexPath.row]
        tableView.deselectRow(at: indexPath, animated: true)
        if notification.text?.contains("subscribed") ?? false || notification.text?.contains("unsubscribed") ?? false {
            // Navigate to Profile Screen
            if let profileVC = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
                profileVC.otherUserID = notification.recipientId ?? 0
                profileVC.isOtherProfile = true
                self.navigationController?.pushViewController(profileVC, animated: true)                
            }
        } else if notification.videoId != 0 {
            getVideoByVideoId(videoId: notification.videoId ?? 0)
        } else {
            print("Unhandled notification type")
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 100
    }
}

struct NotificationResponse: Codable {
    let status: Bool
    let data: [NotificationData]
}

struct NotificationData: Codable {
    let notifierId: Int?
    let recipientId: Int?
    let videoId: Int?
    let type: String?
    let videoLocation: String?
    let thumbnail: String?
    let text: String?
    let time: String?
    
    enum CodingKeys: String, CodingKey {
        case notifierId = "notifier_id"
        case recipientId = "recipient_id"
        case videoId = "video_id"
        case type
        case videoLocation = "video_location"
        case thumbnail
        case text
        case time
    }
}
