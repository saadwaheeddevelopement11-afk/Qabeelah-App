//
//  ProfileViewController.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit
import SDWebImage

protocol ProfileVCDelegate {
    func didUpdateRecords()
    func dideleteVideo()
}

protocol ProfileFollowDelegate: AnyObject {
    func didUpdateFollowStatus(for userID: Int, isFollowing: Bool)
}

class ProfileViewController: QabeelaBaseViewController {

    @IBOutlet weak var videosColv: UICollectionView!
    @IBOutlet weak var profileContyellowView: UIView!
    @IBOutlet weak var userNameContView: UIView!
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var followersLbl: UILabel!
    @IBOutlet weak var viewsLbl: UILabel!
    @IBOutlet weak var likesLbl: UILabel!
    @IBOutlet weak var communitiesCountLbl: UILabel!
    @IBOutlet weak var accountNameLbl: UILabel!
    @IBOutlet weak var firstNameLbl: UILabel!
    @IBOutlet weak var noVideosLbl: UILabel!
    @IBOutlet weak var editProfileBtn: UIButton!
    @IBOutlet weak var followProfileBtn: UIButton!
    @IBOutlet weak var backButton: UIButton!
    @IBOutlet weak var sideMenuButton: UIButton!
    @IBOutlet weak var threeDotsButton: UIButton!
    
    var videos = [Video]()
    var reels = [Reel]()
    
    var uploadedVideosByUser = [Video]()
    var uploadedReelsByUser = [Reel]()
    
    var userProfile = [UserProfile]()
    var otherUserID = 0
    var isOtherProfile = false
    
    var profileDelegate: ProfileVCDelegate?
    weak var followDelegate: ProfileFollowDelegate?
    
    private var refreshControl = UIRefreshControl()
    
    var goBackToHome = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {return}
        
        firstNameLbl.text = ""
        accountNameLbl.text = ""
        
        profileImg.layer.cornerRadius = profileImg.frame.height/2
        userNameContView.layer.cornerRadius = userNameContView.bounds.height/2
        
        videosColv.delegate = self
        videosColv.dataSource = self
        videosColv.register(UINib(nibName: "DiscoverVideosCell", bundle: .main), forCellWithReuseIdentifier: "DiscoverVideosCell")
        
        segmentedControl.addTarget(self, action: #selector(segmentedControlValueChanged(_:)), for: .valueChanged)
        
        if isOtherProfile {
            editProfileBtn.isHidden = true
            backButton.isHidden = false
            sideMenuButton.isHidden = true
            threeDotsButton.isHidden = false
        } else {
            followProfileBtn.isHidden = true
            backButton.isHidden = true
            sideMenuButton.isHidden = false
            threeDotsButton.isHidden = true
        }
        
        //Load all the data from all the APIs
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            self.loadData()
            let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
            communitiesCountLbl.text = "\(joinedCommunities.count) Communities"
        }
    }
    
    override func onNetworkReconnect() {
        
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        //Load all the data from all the APIs
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            self.loadData()
        }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        setupRefreshControl()
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                viewController.comingFrom = .profileVC
                viewController.loginSignUpDelegate = self
                self.navigationController?.pushViewController(viewController, animated: true)
            } else {
                print("Could not instantiate LoginSignUpViewController")
            }
        }
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        
        let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
        communitiesCountLbl.text = "\(joinedCommunities.count) Communities"
    }
    
    func loadData() {
        
        let dispatchGroup = DispatchGroup()
        
        // Start first API call
        dispatchGroup.enter()
        self.getProfileInfo() {
            dispatchGroup.leave()
        }
        
        // Start second API call
        //        dispatchGroup.enter()
        //        self.loadProfileData() {
        //            dispatchGroup.leave()
        //        }
        
        // Retrieve phone number from UserDefaults again
        var isshort = 1
        if segmentedControl.selectedSegmentIndex == 0 {
            isshort = 0
        } else {
            isshort = 1
        }
        
        // Start third API call
        dispatchGroup.enter()
        self.getUserVideos(isShort: isshort) {
            dispatchGroup.leave()
        }
        
        // Notify when all API calls are completed
        dispatchGroup.notify(queue: .main) {
            print("All API calls are completed")
            // Perform actions that need to happen after all API calls are completed
        }
    }
    
    func loadProfileData(completion: @escaping () -> Void) {
        
        let avatar = UserDefaults.standard.string(forKey: Constants().kAvatar) ?? ""
        let username = UserDefaults.standard.string(forKey: Constants().kUserName) ?? ""
        //        let email = UserDefaults.standard.string(forKey: Constants().kEmail) ?? ""
        //        let gender = UserDefaults.standard.string(forKey: Constants().kGender) ?? ""
        //        let firstName = UserDefaults.standard.string(forKey: Constants().kFirstName) ?? ""
        //        let lastName = UserDefaults.standard.string(forKey: Constants().kLastName) ?? ""
        //        let phone = UserDefaults.standard.string(forKey: Constants().kPhone) ?? ""
        let channelName = UserDefaults.standard.string(forKey: Constants().kChannelName) ?? ""
        //        let cover = UserDefaults.standard.string(forKey: Constants().kCover) ?? ""
        let likes = UserDefaults.standard.integer(forKey: Constants().kLikes)
        //        let dislikes = UserDefaults.standard.integer(forKey: Constants().kDislikes)
        let followers = UserDefaults.standard.integer(forKey: Constants().kFollowers)
        let views = UserDefaults.standard.integer(forKey: Constants().kViews)
        
        viewsLbl.text = "\(formatNumbers(views)) Views"
        likesLbl.text = "\(formatNumbers(likes)) Likes"
        followersLbl.text = "\(formatNumbers(followers)) Followers"
        accountNameLbl.text = "@\(channelName)"
        firstNameLbl.text = "\(username)"
        
        if let avatarURL = URL(string: avatar) {
            self.loadImage(from: avatarURL, into: profileImg) {
                completion()
            }
        }
    }
    
    func loadImage(from url: URL, into imageView: UIImageView, completion: @escaping () -> Void) {
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            if let data = data, let image = UIImage(data: data) {
                DispatchQueue.main.async {
                    imageView.image = image
                    completion()
                }
            } else {
                print("Failed to load image: \(error?.localizedDescription ?? "Unknown error")")
                completion()
            }
        }
        task.resume()
    }
    
    func getProfileInfo(completion: @escaping () -> Void) {
        
        if isOtherProfile {
            
            Loader.shared.showLoader(on: self.view)
            let urlString = Constants().kBaseURL1 + Constants().otherUserProfile + "?user_id=\(otherUserID)"
            getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
                Loader.shared.hideLoader()
                print("Profile Response: \(response as Any)")
                self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
                DispatchQueue.main.async {
                    print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
                    self.viewsLbl.text = "\(self.formatNumbers(self.userProfile.first?.views ?? 0)) Views"
                    self.followersLbl.text = "\(self.formatNumbers(self.userProfile.first?.followers ?? 0)) Followers"
                    self.likesLbl.text = "\(self.formatNumbers(self.userProfile.first?.likes ?? 0)) Likes"
                    self.accountNameLbl.text = "@\(self.userProfile.first?.channelName ?? "")"
                    self.profileImg.sd_setImage(with: URL(string: self.userProfile.first?.avatar ?? ""))
                    self.firstNameLbl.text = self.userProfile.first?.username ?? ""
                    let subscribedProfiles = self.getSubscriptionList()
                    let userID = self.userProfile.first?.id ?? 0
                    
                    if userID == UserDefaults.standard.integer(forKey: Constants().kUserID) {
                        self.followProfileBtn.isHidden = true
                        self.editProfileBtn.isHidden = false
                    }
                    
                    // Check if the user is in the subscription list
                    if subscribedProfiles.contains(userID) {
                        self.followProfileBtn.setTitle("Following", for: .normal) // User is subscribed
                    } else {
                        self.followProfileBtn.setTitle("Follow", for: .normal)
                    }
                }
            }
        } else {
            Loader.shared.showLoader(on: self.view)
            getAPIResponse(api: .profileInApp, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
                completion()
                Loader.shared.hideLoader()
                print("Profile Response: \(response as Any)")
                self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
                
                DispatchQueue.main.async {
                    print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
                    self.viewsLbl.text = "\(self.formatNumbers(self.userProfile.first?.views ?? 0)) Views"
                    self.followersLbl.text = "\(self.formatNumbers(self.userProfile.first?.followers ?? 0)) Followers"
                    self.likesLbl.text = "\(self.formatNumbers(self.userProfile.first?.likes ?? 0)) Likes"
                    self.accountNameLbl.text = "@\(self.userProfile.first?.channelName ?? "")"
                    self.profileImg.sd_setImage(with: URL(string: self.userProfile.first?.avatar ?? ""))
                    self.firstNameLbl.text = self.userProfile.first?.username ?? ""
                }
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
            self.handleDecodingError(error)
            return nil
        }
    }
    
    func getUserVideos(isShort: Int, completion: @escaping () -> Void) {
        
        var urlString = Constants().kBaseURL1 + "/api/user_videos?is_short=\(isShort)"
        if isOtherProfile {
            urlString = Constants().kBaseURL1 + "/api/other_user_videos?is_short=\(isShort)&user_id=\(otherUserID)"
        }
        
        noVideosLbl.isHidden = true
        Loader.shared.showLoader(on: self.view)
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            Loader.shared.hideLoader()
            self.parseUserVideosData(response, isShort: isShort)
            completion()
        }
    }
    
    func parseUserVideosData(_ data: Data, isShort: Int) {
        let decoder = JSONDecoder()
        do {
            if isShort == 1 {
                uploadedReelsByUser = try decoder.decode([Reel].self, from: data)
                if uploadedReelsByUser.count == 0 {
                    noVideosLbl.text = "No reels yet"
                    noVideosLbl.isHidden = false
                } else {
                    noVideosLbl.isHidden = true
                }
            } else {
                uploadedVideosByUser = try decoder.decode([Video].self, from: data)
                if uploadedVideosByUser.count == 0 {
                    noVideosLbl.text = "No videos yet"
                    noVideosLbl.isHidden = false
                } else {
                    noVideosLbl.isHidden = true
                }
            }
            
            DispatchQueue.main.async {
                self.videosColv.reloadData()
            }
        } catch {
            print("Error decoding JSON: \(error.localizedDescription)")
            handleDecodingError(error)
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @objc func segmentedControlValueChanged(_ sender: UISegmentedControl) {
        
        if sender.selectedSegmentIndex == 0 {
            // value for first index selected here
            getUserVideos(isShort: 0) {
                print("User videos have been loaded")
            }
            print("first segment")
            if uploadedVideosByUser.count == 0 {
                noVideosLbl.text = "No videos yet"
//                noVideosLbl.isHidden = false
            } else {
                noVideosLbl.isHidden = true
            }
            videosColv.reloadData()
        } else {
            getUserVideos(isShort: 1) {
                print("User's reels have been loaded")
            }
            if uploadedReelsByUser.count == 0 {
                noVideosLbl.text = "No reels yet"
//                noVideosLbl.isHidden = false
            } else {
                noVideosLbl.isHidden = true
            }
            print("second segment")
            videosColv.reloadData()
        }
    }
    
    private func setupRefreshControl() {
        refreshControl.addTarget(self, action: #selector(refreshData), for: .valueChanged)
        videosColv.refreshControl = refreshControl
    }
    
    @objc private func refreshData() {
        let isShort = segmentedControl.selectedSegmentIndex == 0 ? 0 : 1
        getUserVideos(isShort: isShort) {
            DispatchQueue.main.async {
                self.videosColv.reloadData()
                self.refreshControl.endRefreshing()
            }
        }
    }
    
    @objc func infoButtonForVideosTapped(_ sender: UIButton) {
        print("Video selected at index: \(sender.tag)")
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "WatchOrEditPopUpVC") as? WatchOrEditPopUpVC {
            vc.selectionDelegate = self
            vc.selectedIndex = sender.tag
            if segmentedControl.selectedSegmentIndex == 0 {
                vc.mediaType = .video
            } else {
                vc.mediaType = .reel
            }
            self.present(vc, animated: true)
        }
    }
    
    @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        
        // Get the cell that was long-pressed
        guard let cell = gesture.view as? DiscoverVideosCell,
              let _ = videosColv.indexPath(for: cell) else { return }
        
        // Perform the same action as the info button based on the segment
        infoButtonForVideosTapped(cell.infoBtn)
    }
    
//    @objc func infoButtonForReelsTapped(_ sender: UIButton) {
//        print("Reel selected at index: \(sender.tag)")
//        
//        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "WatchOrEditPopUpVC") as? WatchOrEditPopUpVC {
//            vc.selectionDelegate = self
//            vc.selectedIndex = sender.tag
//            vc.mediaType = .reel
//            self.present(vc, animated: true)
//        }
//    }
    
    @IBAction func goToFollowersBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "FollowersFollowingViewController") as? FollowersFollowingViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func editProfile(_ sender: UIButton) {
        print("Edit profile clicked")
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditProfileVC") as? EditProfileVC {
            vc.editProfileDelegate = self
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func communtiesInfoBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "CommunitiesInfoVC") as? CommunitiesInfoVC {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func followProfileBtn(_ sender: UIButton) {
        print("Follow button clicked on profileVc")
        
        if sender.titleLabel?.text == "Follow" {
            sender.setTitle("Following", for: .normal)
        } else {
            sender.setTitle("Follow", for: .normal)
        }
        
        // Provide user feedback with animation
//        animateFollowView(label: )
        
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        // Construct API URL
        guard let userID = userProfile.first?.id else { return }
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
                        sender.setTitle("Following", for: .normal)
                        self.followDelegate?.didUpdateFollowStatus(for: self.userProfile.first?.id ?? 0, isFollowing: true)
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        sender.setTitle("Follow", for: .normal)
                        self.followDelegate?.didUpdateFollowStatus(for: self.userProfile.first?.id ?? 0, isFollowing: false)
                    } else {
                        print("Unexpected response")
                        self.followDelegate?.didUpdateFollowStatus(for: self.userProfile.first?.id ?? 0, isFollowing: false)
                    }
                    
                    // Persist subscription list locally
                    if let subscriptionList = subscriptionList {
                        self.saveSubscriptionListLocally(subscriptionList)
                    }
                }
            } else {
                DispatchQueue.main.async {
                    print("Failed to parse response")
                    sender.isEnabled = true
                }
            }
        }
    }
    
    @IBAction func threeDotsButton(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(identifier: "ProfileOptionsVC") as? ProfileOptionsVC {
            vc.modalPresentationStyle = .custom
            vc.modalTransitionStyle = .coverVertical
            vc.profileDelegate = self
            present(vc, animated: true)
        }
        
//        print("Open profile options")
//        let actionSheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
//        
//        // Repost action
//        let repostAction = UIAlertAction(title: "Report", style: .default) { _ in
//            print("Repost tapped")
//            // Handle repost functionality here
//        }
//        
//        // Help & Support action
//        let helpSupportAction = UIAlertAction(title: "Help & Support", style: .default) { _ in
//            print("Help & Support tapped")
//            // Navigate to Help & Support screen
//        }
//        
//        // Block action
//        let blockAction = UIAlertAction(title: "Block User", style: .destructive) { _ in
//            print("Block User tapped")
//            // Show confirmation and block user
//        }
//        
//        // Cancel action
//        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
//        
//        // Add actions to action sheet
//        actionSheet.addAction(repostAction)
//        actionSheet.addAction(helpSupportAction)
//        actionSheet.addAction(blockAction)
//        actionSheet.addAction(cancelAction)
//        
//        // Present the action sheet
//        if let popoverController = actionSheet.popoverPresentationController {
////            popoverController.but = sender
//        }
//        present(actionSheet, animated: true, completion: nil)
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension ProfileViewController: EditProfileVCDelegate {
    
    func didUpdateRecords() {
        //Load all the data from all the APIs
        self.loadData()
    }
}

extension ProfileViewController: SelectOptionDelegate {
    
    func didSelectOption(option: selectionOption, index: Int, type: mediaType) {
        
        if option == .WatchVideo {
            if type == .video {
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                    vc.selectedVideo = uploadedVideosByUser[index]
                    self.navigationController?.pushViewController(vc, animated: true)
                    guard let storedVC = storedPlayerVC else {
                        return
                    }

                    // Stop PiP before restoring
                    if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                        pipController.stopPictureInPicture()
                    }
                }
            } else {
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                    
                    var updatedReels = uploadedReelsByUser
                    
                    // Move the selected reel to the first position
                    let selectedReel = updatedReels.remove(at: index)
                    updatedReels.insert(selectedReel, at: 0)
                    
                    vc.reels = updatedReels
                    vc.paginatedReels?.data = uploadedReelsByUser
                    vc.playReelID = uploadedReelsByUser[index].videoID
                    vc.currentPlayingIndex = IndexPath(index: index)
                    vc.currentPage = 1
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            }
        } else {
            
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "UserVideoViewController") as? UserVideoViewController {
                
                vc.userVideoDelegate = self
                if type == .reel {
                    vc.selectedReel = uploadedReelsByUser[index]
                } else {
                    vc.selectedVideo = uploadedVideosByUser[index]
                }
                vc.modalPresentationStyle = .fullScreen
                self.present(vc, animated: true)
            }
        }
    }
}

extension ProfileViewController: UserVideoDelegate {
    func didDeleteVideo() {
        print("Video deleted")
        showToast(message: "Video deleted successfully")
        loadData()
    }
    
    func didSaveChangesSuccessfully() {
        //Load all the data from all the APIs
        self.loadData()
    }
}

extension ProfileViewController: LoginSignUpControllerDelegate {
    func didPopFromLoginVC() {
        if let tabBarController = self.tabBarController {
            // Switch to Home tab if coming from tab bar
            if tabBarController.selectedIndex != 0 {
                tabBarController.selectedIndex = 0
            }
            tabBarController.tabBar.isHidden = false
        }
    }
}

extension ProfileViewController: ProfileOptionsDelegate {
    
    func didSelectProfileOptions(option: ProfileOptions) {
        if option == .reportUser {
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ReportVC") as? ReportVC {
                vc.userID = self.otherUserID
                vc.comingFrom = "ProfileVC"
                self.present(vc, animated: true)
            }
        } else if option == .blockUser {
            print("Block User tapped")
            showBlockUserAlert(userID: self.otherUserID)
        }
    }
    
    private func showBlockUserAlert(userID: Int) {
        let alert = UIAlertController(title: "Block User", message: "Are you sure you want to block this user?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: "Block", style: .destructive, handler: { _ in
            self.blockUser(userID: userID)
        }))
        present(alert, animated: true, completion: nil)
    }
    
    func blockUser(userID: Int) {
        
        getApiResponseWithString(api: Constants().kBaseURL + "/block_user?blocked_id=\(userID)", querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { responseData in
            
            do {
                // Ensure responseData is converted to a dictionary
                if let json = try JSONSerialization.jsonObject(with: responseData, options: []) as? [String: Any] {
                    
                    if let success = json["success"] as? Bool, success {
                        print("User blocked successfully")
                        self.showToast(message: json["message"] as? String ?? "User blocked")
                    } else {
                        self.showToast(message: json["message"] as? String ?? "Failed to block user")
                    }
                }
            } catch {
                print("Error decoding JSON: \(error.localizedDescription)")
                self.showToast(message: "Something went wrong")
            }
        }
    }
}

extension ProfileViewController: UIGestureRecognizerDelegate {
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}
