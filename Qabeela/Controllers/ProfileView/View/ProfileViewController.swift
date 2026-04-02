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
    @IBOutlet weak var shareProfileBtn: UIButton!
    @IBOutlet weak var backButton: UIButton!
    @IBOutlet weak var sideMenuButton: UIButton!
    @IBOutlet weak var threeDotsButton: UIButton!
    @IBOutlet weak var gotoFollowersBtn: UIButton!
    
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
    private var isRefreshing = false // Prevent multiple simultaneous refreshes
    
    var goBackToHome = false
    
    deinit {
        NotificationCenter.default.removeObserver(self)
        print("ProfileViewController deinitialized")
    }
    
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
        
        // Add swipe gestures to switch between Videos and Reels (Moods)
        let leftSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSegmentSwipe(_:)))
        leftSwipe.direction = .left
        let rightSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSegmentSwipe(_:)))
        rightSwipe.direction = .right
        videosColv.addGestureRecognizer(leftSwipe)
        videosColv.addGestureRecognizer(rightSwipe)
        
        if isOtherProfile {
            editProfileBtn.isHidden = true
            backButton.isHidden = false
            sideMenuButton.isHidden = true
            threeDotsButton.isHidden = false
            gotoFollowersBtn.isEnabled = false
            gotoFollowersBtn.alpha = 0.5
        } else {
            followProfileBtn.isHidden = true
            backButton.isHidden = true
            sideMenuButton.isHidden = false
            threeDotsButton.isHidden = true
            gotoFollowersBtn.isEnabled = true
            gotoFollowersBtn.alpha = 1.0
            //Load all the data from all the APIs
        }
        
        if UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            self.loadData()
            if !isOtherProfile {
                let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
                communitiesCountLbl.text = "\(joinedCommunities.count) Communities"
            }
        }
        // Setup swipe gestures for switching between videos and moods
        setupSwipeGestures()
        
        // Setup keyboard dismissal
        setupKeyboardDismissal()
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
            let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
            communitiesCountLbl.text = "\(joinedCommunities.count) Communities"
        }
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        
    }
    
    private func setupSwipeGestures() {
        // Swipe left to go to moods (segment 1)
        let swipeLeft = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeLeft(_:)))
        swipeLeft.direction = .left
        swipeLeft.numberOfTouchesRequired = 1
        // Allow simultaneous recognition with collection view
        swipeLeft.cancelsTouchesInView = false
        videosColv.addGestureRecognizer(swipeLeft)
        
        // Swipe right to go to videos (segment 0)
        let swipeRight = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipeRight(_:)))
        swipeRight.direction = .right
        swipeRight.numberOfTouchesRequired = 1
        // Allow simultaneous recognition with collection view
        swipeRight.cancelsTouchesInView = false
        videosColv.addGestureRecognizer(swipeRight)
    }
    
    @objc private func handleSwipeLeft(_ gesture: UISwipeGestureRecognizer) {
        // Switch to moods (segment 1) if currently on videos (segment 0)
        guard segmentedControl.selectedSegmentIndex == 0 else { return }
        
        segmentedControl.selectedSegmentIndex = 1
        // Add smooth animation
        UIView.animate(withDuration: 0.25, animations: {
            self.segmentedControl.layoutIfNeeded()
        }) { _ in
            self.segmentedControlValueChanged(self.segmentedControl)
        }
    }
    
    @objc private func handleSwipeRight(_ gesture: UISwipeGestureRecognizer) {
        // Switch to videos (segment 0) if currently on moods (segment 1)
        guard segmentedControl.selectedSegmentIndex == 1 else { return }
        
        segmentedControl.selectedSegmentIndex = 0
        // Add smooth animation
        UIView.animate(withDuration: 0.25, animations: {
            self.segmentedControl.layoutIfNeeded()
        }) { _ in
            self.segmentedControlValueChanged(self.segmentedControl)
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
        // Use safe image loading with memory-efficient downsampling
        imageView.setSafeAvatar(from: url) { _ in
            completion()
        }
    }
    
    func getProfileInfo(completion: @escaping () -> Void) {
        
        if isOtherProfile {
            
            // Only show loader if not refreshing (refresh control already shows loading)
            if !isRefreshing {
            Loader.shared.showLoader(on: self.view)
            }
            let urlString = Constants().kBaseURL1 + Constants().otherUserProfile + "?user_id=\(otherUserID)"
            getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
                guard let self = self else {
                    completion()
                    return
                }
                if !self.isRefreshing {
                Loader.shared.hideLoader()
                }
                print("Profile Response: \(response as Any)")
                self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
                DispatchQueue.main.async {
                    print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
                    self.viewsLbl.text = "\(self.formatNumbers(self.userProfile.first?.views ?? 0)) Views"
                    self.followersLbl.text = "\(self.formatNumbers(self.userProfile.first?.followers ?? 0)) Followers"
                    self.likesLbl.text = "\(self.formatNumbers(self.userProfile.first?.likes ?? 0)) Likes"
                    self.accountNameLbl.text = "@\(self.userProfile.first?.channelName ?? "")"
                    self.profileImg.setSafeAvatar(from: URL(string: self.userProfile.first?.avatar ?? ""))
                    self.firstNameLbl.text = self.userProfile.first?.username ?? ""
                    self.communitiesCountLbl.text = "\(self.formatNumbers(self.userProfile.first?.joinedCommunitiesCount ?? 0)) Communities"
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
                    completion()
                }
            }
        } else {
            // Only show loader if not refreshing
            if !isRefreshing {
            Loader.shared.showLoader(on: self.view)
            }
            getAPIResponse(api: .profileInApp, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
                guard let self = self else {
                completion()
                    return
                }
                if !self.isRefreshing {
                Loader.shared.hideLoader()
                }
                print("Profile Response: \(response as Any)")
                self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
                
                DispatchQueue.main.async {
                    print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
                    self.viewsLbl.text = "\(self.formatNumbers(self.userProfile.first?.views ?? 0)) Views"
                    self.followersLbl.text = "\(self.formatNumbers(self.userProfile.first?.followers ?? 0)) Followers"
                    self.likesLbl.text = "\(self.formatNumbers(self.userProfile.first?.likes ?? 0)) Likes"
                    self.accountNameLbl.text = "@\(self.userProfile.first?.channelName ?? "")"
                    self.profileImg.setSafeAvatar(from: URL(string: self.userProfile.first?.avatar ?? ""))
                    self.firstNameLbl.text = self.userProfile.first?.username ?? ""
                    self.communitiesCountLbl.text = "\(self.formatNumbers(self.userProfile.first?.joinedCommunitiesCount ?? 0)) Communities"
                    completion()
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
        
        // Only show loader if not refreshing (refresh control already shows loading)
        if !isRefreshing {
        Loader.shared.showLoader(on: self.view)
        }
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            guard let self = self else {
                completion()
                return
            }
            print(response as Any)
            if !self.isRefreshing {
            Loader.shared.hideLoader()
            }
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
                    noVideosLbl.text = "No moods yet"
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
                noVideosLbl.text = "No moods yet"
//                noVideosLbl.isHidden = false
            } else {
                noVideosLbl.isHidden = true
            }
            print("second segment")
            videosColv.reloadData()
        }
    }
    
    /// Handle left/right swipe to switch between Videos and Reels (Moods)
    @objc private func handleSegmentSwipe(_ gesture: UISwipeGestureRecognizer) {
        let currentIndex = segmentedControl.selectedSegmentIndex
        let maxIndex = segmentedControl.numberOfSegments - 1
        
        switch gesture.direction {
        case .left:
            // Move to next segment (e.g., Videos -> Reels)
            guard currentIndex < maxIndex else { return }
            segmentedControl.selectedSegmentIndex = currentIndex + 1
            segmentedControlValueChanged(segmentedControl)
        case .right:
            // Move to previous segment (e.g., Reels -> Videos)
            guard currentIndex > 0 else { return }
            segmentedControl.selectedSegmentIndex = currentIndex - 1
            segmentedControlValueChanged(segmentedControl)
        default:
            break
        }
    }
    
    private func setupRefreshControl() {
        refreshControl.addTarget(self, action: #selector(refreshData), for: .valueChanged)
        videosColv.refreshControl = refreshControl
    }
    
    @objc private func refreshData() {
        // Prevent multiple simultaneous refreshes
        guard !isRefreshing else {
            refreshControl.endRefreshing()
            return
        }
        
        isRefreshing = true
        
        // Refresh both profile info and videos
        let dispatchGroup = DispatchGroup()
        var hasError = false
        
        // Refresh profile info
        dispatchGroup.enter()
        getProfileInfo() { [weak self] in
            dispatchGroup.leave()
        }
        
        // Refresh videos
        let isShort = segmentedControl.selectedSegmentIndex == 0 ? 0 : 1
        dispatchGroup.enter()
        getUserVideos(isShort: isShort) { [weak self] in
            if self == nil {
                hasError = true
            }
            dispatchGroup.leave()
        }
        
        // Update UI when all requests complete
        dispatchGroup.notify(queue: .main) { [weak self] in
            guard let self = self else { return }
            self.isRefreshing = false
                self.videosColv.reloadData()
                self.refreshControl.endRefreshing()
            
            // Update communities count
            let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
            self.communitiesCountLbl.text = "\(self.formatNumbers(joinedCommunities.count)) Communities"
        }
    }
    
    @objc func infoButtonForVideosTapped(_ sender: UIButton) {
        let index = sender.tag
        print("Video selected at index: \(index)")
        
        // Bounds check to prevent crashes
        if segmentedControl.selectedSegmentIndex == 0 {
            guard index < uploadedVideosByUser.count else {
                print("⚠️ Index out of bounds for videos: \(index)")
                return
            }
        } else {
            guard index < uploadedReelsByUser.count else {
                print("⚠️ Index out of bounds for reels: \(index)")
                return
            }
        }
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "WatchOrEditPopUpVC") as? WatchOrEditPopUpVC {
            vc.selectionDelegate = self
            vc.selectedIndex = index
            if segmentedControl.selectedSegmentIndex == 0 {
                vc.mediaType = .video
            } else {
                vc.mediaType = .reel
            }
            vc.modalPresentationStyle = .overFullScreen
            vc.modalTransitionStyle = .crossDissolve
            self.present(vc, animated: true)
        }
    }
    
    @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        
        // Get the cell that was long-pressed
        guard let cell = gesture.view as? DiscoverVideosCell,
              let indexPath = videosColv.indexPath(for: cell) else { return }
        
        // Bounds check to prevent crashes
        if segmentedControl.selectedSegmentIndex == 0 {
            guard indexPath.item < uploadedVideosByUser.count else { return }
        } else {
            guard indexPath.item < uploadedReelsByUser.count else { return }
        }
        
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
            vc.isOwnProfile = isOtherProfile ? false : true
            vc.userId = isOtherProfile ? userProfile.first?.id : nil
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
                    
                    // Update followers count on profile for the user being viewed
                    let currentFollowers = self.userProfile.first?.followers ?? 0
                    let newCount: Int
                    if action == "subscribed" {
                        newCount = currentFollowers + 1
                    } else if action == "unsubscribed" {
                        newCount = max(0, currentFollowers - 1)
                    } else {
                        newCount = currentFollowers
                    }
                    self.followersLbl.text = "\(self.formatNumbers(newCount)) Followers"
                    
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
    
    @IBAction func shareProfileBtn(_ sender: UIButton) {
        // Get the user ID - use otherUserID if viewing another user's profile, otherwise use current user's ID
        let userID: Int
        if isOtherProfile {
            userID = otherUserID
        } else {
            // Get from userProfile if available, otherwise from UserDefaults
            userID = userProfile.first?.id ?? UserDefaults.standard.integer(forKey: Constants().kUserID)
        }
        
        // Create the profile share link
        let profileLink = "https://qabeelah.com/channel/\(userID)"
        
        // Create activity items for sharing
        let activityItems: [Any] = [profileLink]
        
        // Create UIActivityViewController
        let activityViewController = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
        
        // For iPad support
        if let popoverController = activityViewController.popoverPresentationController {
            popoverController.sourceView = sender
            popoverController.sourceRect = sender.bounds
        }
        
        // Present the share sheet
        present(activityViewController, animated: true, completion: nil)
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
        
        // Bounds check to prevent crashes
        if type == .video {
            guard index < uploadedVideosByUser.count else {
                print("⚠️ Index out of bounds for videos: \(index)")
                return
            }
        } else {
            guard index < uploadedReelsByUser.count else {
                print("⚠️ Index out of bounds for reels: \(index)")
                return
            }
        }
        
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
                    vc.playReelID = selectedReel.videoID  // Use the selected reel's ID (now first in array)
                    vc.currentPlayingIndex = IndexPath(item: 0, section: 0)  // Update index since it's now first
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
                vc.modalPresentationStyle = .overFullScreen
                vc.modalTransitionStyle = .crossDissolve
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
