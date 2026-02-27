//
//  ReelsPlayerViewController.swift
//  Qabeela
//
//  Created by macbook pro on 04/09/2024.
//

import UIKit
import AVKit

class ReelsPlayerViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var collectionView: UICollectionView!
    @IBOutlet weak var backButton: UIButton!
    
    var videoURLs: [URL] = []
    var paginatedReels: PaginatedReels?
    var reels: [Reel] = []
    var currentPlayingIndex: IndexPath?
    var areReelsLoaded = false
    var playReelID: Int?
    
    let pageLimit = 10
    var currentPage = 1
    var isLoadingMore = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(UINib(nibName: "ReelsPlayerCollectionViewCell", bundle: .main), forCellWithReuseIdentifier: "ReelsPlayerCollectionViewCell")
        
        //Set collection view to have paging enabled and no scroll indicators
        collectionView.isPagingEnabled = true
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.showsVerticalScrollIndicator = false
        collectionView.contentInsetAdjustmentBehavior = .never
        
        setupAudioSession()
        
        // Load your video URLs
        loadReelsFromAPI()
    }
    
    func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to set up audio session: \(error)")
        }
    }
    
    override func onNetworkReconnect() {
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        // Load your video URLs
        loadReelsFromAPI()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Resume or prepare to resume video playback
        //resumeVideoPlaybackIfNeeded()
        
        self.tabBarController?.tabBar.isHidden = false
    }
    
    @IBAction func backButtonTapped(_ sender: UIButton) {
        if let tabBarController = self.tabBarController {
            tabBarController.selectedIndex = 0
        } else {
            self.navigationController?.popViewController(animated: true)
        }
    }
    
    private func loadReelsFromAPI() {
        
        let urlString = Constants().kBaseURL + "/shorts_mood"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            self.paginatedReels = self.parseReelsJSON(data: response)
            self.reels = self.paginatedReels?.data ?? []
            DispatchQueue.main.async {
                if !self.reels.isEmpty {
                    self.areReelsLoaded = true
                    self.currentPage += 1
                }
                self.collectionView.reloadData()
            }
        }
    }
    
    func fetchReels(page: Int, completion: @escaping (PaginatedReels?, Error?) -> Void) {
        let url = Constants().kBaseURL + "/shorts_mood?page=\(page)&page_size=\(pageLimit)"
        // Use your preferred networking library (Alamofire, URLSession, etc.)
        URLSession.shared.dataTask(with: URL(string: url)!) { data, response, error in
            if let error = error {
                completion(nil, error)
                return
            }
            guard let data = data else {
                completion(nil, nil)
                return
            }
            do {
                let reels = try JSONDecoder().decode(PaginatedReels.self, from: data)
                completion(reels, nil)
            } catch {
                completion(nil, error)
            }
        }.resume()
    }
    
    func loadMoreReels() {
        guard areReelsLoaded, !isLoadingMore else { return }
        isLoadingMore = true
        areReelsLoaded = false
        
        fetchReels(page: currentPage) { [weak self] newReels, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isLoadingMore = false
                if let newReels = newReels, !newReels.data.isEmpty {
                    let startIndex = self.reels.count
                    let endIndex = startIndex + newReels.data.count - 1
                    let indexPaths = (startIndex...endIndex).map { IndexPath(item: $0, section: 0) }
                    
                    self.areReelsLoaded = true
                    self.reels.append(contentsOf: newReels.data)
                    self.currentPage += 1
                    
                    self.collectionView.performBatchUpdates({
                        self.collectionView.insertItems(at: indexPaths)
                    }, completion: nil)
                } else if let error = error {
                    print("Failed to load more reels: \(error)")
                }
            }
        }
    }
    
    @objc func commentsBtnTapped(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .ReelsPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "CommentsVC") as? CommentsVC {
            vc.currentVideoId = reels[sender.tag].videoID ?? 0
            vc.commentsDelegate = self
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    /// Updates the follow label text
    private func updateFollowButton(index: Int, labelText: String) {
        
        // Update the cell directly
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            if labelText == "Follow" {
                cell.followLbl.text = labelText
                cell.followLbl.textColor = .white
                cell.followContView.backgroundColor = .clear
            } else {
                cell.followLbl.text = labelText
                cell.followLbl.textColor = .black
                cell.followContView.backgroundColor = .white
            }
        }
    }
}

extension ReelsPlayerViewController {
    
    @objc func openOtherProfileBtnTapped(_ sender: UIButton) {
        let index = sender.tag
        guard index < reels.count else { return }
        // Get the reel
        let reel = reels[index]
        // Update the cell directly
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            cell.mediaPlayer.isPaused = true
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
                vc.isOtherProfile = true
                vc.otherUserID = reel.userID ?? 0
                vc.followDelegate = self
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
    
    @objc func likeBtnTapped(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .ReelsPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        let index = sender.tag
        guard index < reels.count else { return }
        
        // Get the reel
        let reel = reels[index]
        let isLiked = !reel.isLiked // Toggle the like status
        let updatedLikeCount = isLiked ? reel.likes + 1 : reel.likes - 1
        
        // Update the model
        reels[index].isLiked = isLiked
        reels[index].likes = updatedLikeCount
        
        // Update the cell directly
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            let likeImageName = isLiked ? "likedReel" : "unLikedReel"
            cell.likeHeartImg.image = UIImage(named: likeImageName)
            cell.likesCountLbl.text = "\(updatedLikeCount)"
        }
        
        // Optionally, send the like/dislike update to the server
        sendLikeStatusToServer(reelID: reel.videoID ?? 0, isLiked: isLiked, at: index, likedBtnTaped: true)
    }
    
    @objc func disLikeBtnTapped(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .ReelsPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        let index = sender.tag
        guard index < reels.count else { return }
        
        // Get the reel
        let reel = reels[index]
        let isDisLiked = !reel.isDisLiked // Toggle the like status
        let updatedDisLikeCount = isDisLiked ? reel.dislikes + 1 : reel.dislikes - 1
        
        // Update the model
        reels[index].isDisLiked = isDisLiked
        reels[index].dislikes = updatedDisLikeCount
        
        // Update the cell directly
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            let dislikeImageName = isDisLiked ? "disLikedReel" : "unDisLikedReel"
            cell.disLikeImg.image = UIImage(named: dislikeImageName)
            cell.disLikesCountLbl.text = "\(updatedDisLikeCount)"
        }
        
        // Optionally, send the like/dislike update to the server
        sendLikeStatusToServer(reelID: reel.videoID ?? 0, isLiked: isDisLiked, at: index, likedBtnTaped: false)
    }
    
    func sendLikeStatusToServer(reelID: Int, isLiked: Bool, at index: Int, likedBtnTaped: Bool) {
        
        let params = [
            "user_id": UserDefaults.standard.integer(forKey: Constants().kUserID),
            "video_id": reelID,
            "type": likedBtnTaped ? 1 : 2 // 1 for like, 2 for dislike
        ] as [String: Any]
        
        getAPIResponse(api: .setLikeDislike, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { data in
            
            // Attempt to convert the response data to JSON
            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                   let status = json["status"] as? Bool,
                   //let message = json["message"] as? String,
                   let isLike = json["islike"] as? Int,
                   let dislike = json["dislike"] as? Int,
                   let likesCount = json["like_count"] as? Int,
                   let disLikeCount = json["dislike_count"] as? Int,
                   let message = json["message"] as? String {
                    
                    if status {
                        // Successfully updated like/dislike status
                        if isLiked {
                            if isLike == 1 {
                                print("Successfully liked the video")
                            } else {
                                print("Like removed")
                            }
                        } else {
                            if dislike == 1 {
                                print("Successfully disliked the video")
                            } else {
                                print("Dislike removed")
                            }
                        }
                        
                        // Notify UI of success (update like/dislike states)
                        DispatchQueue.main.async {
                            self.updateLikeDislikeState(at: index, isLiked: isLiked, isLike: isLike, dislike: dislike)
                            if let cell = self.collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
                                
                                let likeImageName = isLike == 1 ? "likedReel" : "unLikedReel"
                                let disLikeImageName = dislike == 1 ? "disLikedReel" : "unDisLikedReel"
                                cell.likeHeartImg.image = UIImage(named: likeImageName)
                                cell.disLikeImg.image = UIImage(named: disLikeImageName)
                                cell.likesCountLbl.text = self.formatNumbers(likesCount)
                                cell.disLikesCountLbl.text = self.formatNumbers(disLikeCount)
                            }
                        }
                    } else {
                        // Server returned failure
                        print("Failed with message: \(message)")
                        DispatchQueue.main.async {
                            if likedBtnTaped{
                                self.revertLikeState(at: index)
                            } else {
                                self.revertDisLikeState(at: index)
                            }
                        }
                    }
                } else {
                    // Handle unexpected response format
                    print("Unexpected response format")
                    DispatchQueue.main.async {
                        if likedBtnTaped{
                            self.revertLikeState(at: index)
                        } else {
                            self.revertDisLikeState(at: index)
                        }
                    }
                }
            } catch let error {
                // Handle error in converting data to JSON
                print("Error parsing response: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    if likedBtnTaped{
                        self.revertLikeState(at: index)
                    } else {
                        self.revertDisLikeState(at: index)
                    }
                }
            }
        }
    }
    
    func updateLikeDislikeState(at index: Int, isLiked: Bool, isLike: Int, dislike: Int) {
        // Update your UI based on the new like/dislike state
        // Example: update a model or reload a specific table/collection view cell
        print("Updated at index \(index): isLike = \(isLike), dislike = \(dislike)")
    }
    
    func revertLikeState(at index: Int) {
        guard index < reels.count else { return }
        
        // Revert like status in the data model
        reels[index].isLiked.toggle()
        reels[index].likes += reels[index].isLiked ? 1 : -1
        
        // Update the UI
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            let likeImageName = reels[index].isLiked ? "likedReel" : "unLikedReel"
            cell.likeHeartImg.image = UIImage(named: likeImageName)
            cell.likesCountLbl.text = "\(reels[index].likes)"
        }
    }
    
    func revertDisLikeState(at index: Int) {
        guard index < reels.count else { return }
        
        // Revert like status in the data model
        reels[index].isDisLiked.toggle()
        reels[index].dislikes += reels[index].isDisLiked ? 1 : -1
        
        // Update the UI
        if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsPlayerCollectionViewCell {
            let disLikeImageName = reels[index].isDisLiked ? "disLikedReel" : "unDisLikedReel"
            cell.disLikeImg.image = UIImage(named: disLikeImageName)
            cell.disLikesCountLbl.text = "\(reels[index].dislikes)"
        }
    }
    
    @objc func shareBtnTapped(_ sender: UIButton) {
        let index = sender.tag
        guard index < reels.count else { return }
        let reel = reels[index]
        
        // Ensure the video URL is valid
        let urlString = "https://qabeelah.com/v/\(reel.videoKey ?? "")"
        guard let videoURL = URL(string: urlString) else { return }
        let activityViewController = UIActivityViewController(activityItems: [videoURL], applicationActivities: nil)
        activityViewController.popoverPresentationController?.sourceView = self.view // for iPad support
        self.present(activityViewController, animated: true, completion: nil)
    }
    
    @objc func threeDotsBtnTapped(_ sender: UIButton) {
        
        let reelId = reels[sender.tag].videoID ?? 0
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ReportVC") as? ReportVC {
            vc.videoID = reelId
            vc.commentID = 0
            vc.replyId = 0
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    @objc func followBtnTapped(_ sender: UIButton) {
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            
            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .ReelsPlayerVC
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        print("Follow Button tapped at \(sender.tag)")
        
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        // Update the cell directly
        if let cell = collectionView.cellForItem(at: IndexPath(item: sender.tag, section: 0)) as? ReelsPlayerCollectionViewCell {
            
            self.animateFollowView(label: cell.followLbl)
            if cell.followLbl.text == "Follow" {
                cell.followLbl.text = "Following"
                cell.followLbl.textColor = .black
                cell.followContView.backgroundColor = .white
            } else {
                cell.followLbl.text = "Follow"
                cell.followLbl.textColor = .white
                cell.followContView.backgroundColor = .clear
            }
        }
        
        // Construct API URL
        guard let userID = reels[sender.tag].userID else { return }
        let urlString = Constants().kBaseURL1 + Constants().subscribeProfile + "?user_id=\(userID)"
        
        // Call API
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            
            // Re-enable the button after API call
            DispatchQueue.main.async {
                sender.isUserInteractionEnabled = true
            }
            
            // Parse the response
            if let jsonResponse = try? JSONSerialization.jsonObject(with: response, options: []) as? [String: Any] {
                
                let message = jsonResponse["message"] as? String
                let action = jsonResponse["action"] as? String
                let subscriptionList = jsonResponse["subscription_list"] as? [Int] // Get the subscription list
                
                print("API Response: \(message ?? "")")
                
                DispatchQueue.main.async {
                    if action == "subscribed" {
                        // User subscribed successfully
                        self.updateFollowButton(index: sender.tag, labelText: "Following")
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        self.updateFollowButton(index: sender.tag, labelText: "Follow")
                    } else {
                        print("Unexpected response")
                    }
                    
                    // Persist subscription list locally
                    if let subscriptionList = subscriptionList {
                        self.saveSubscriptionListLocally(subscriptionList)
                    }
                    
                    // Notify delegate about the updated subscription list
                }
            } else {
                DispatchQueue.main.async {
                    print("Failed to parse response")
                    sender.isEnabled = true
                }
            }
        }
    }
}

extension ReelsPlayerViewController: LoginSignUpControllerDelegate {
    
    func didPopFromLoginVC() {
        print("Came back from profile VC")
        self.tabBarController?.tabBar.isHidden = false
    }
}

extension ReelsPlayerViewController: ProfileFollowDelegate {
    
    func didUpdateFollowStatus(for userID: Int, isFollowing: Bool) {
        // Find the index of the reel with the given userID
        if let index = reels.firstIndex(where: { $0.userID == userID }) {
            let indexPath = IndexPath(item: index, section: 0)
            
            // Update the data model
            //reels[index].isFollowing = isFollowing
            
            // Reload the specific cell
            DispatchQueue.main.async {
                if let cell = self.collectionView.cellForItem(at: indexPath) as? ReelsPlayerCollectionViewCell {
                    cell.followLbl.text = isFollowing ? "Following" : "Follow"
                    cell.followLbl.textColor = isFollowing ? .black : .white
                    cell.followContView.backgroundColor = isFollowing ? .white : .clear
                }
            }
        }
    }
}

extension ReelsPlayerViewController: CommentsVCDelegate {
    func didSentComment(commentCount: Int, videoID: Int) {
        if let index = self.reels.firstIndex(where: { $0.videoID == videoID }) {
            self.reels[index].commentsCount = commentCount
            if let cell = self.collectionView.cellForItem(at: IndexPath(row: index, section: 0)) as? ReelsPlayerCollectionViewCell {
                cell.commentsCountLbl.text = self.formatNumbers(commentCount)
            }
        }
    }
}
