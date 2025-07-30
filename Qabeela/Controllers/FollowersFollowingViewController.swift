//
//  FollowersFollowingViewController.swift
//  Qabeela
//
//  Created by macbook pro on 26/01/2025.
//

import UIKit

enum TabType {
    case followers
    case following
}

class FollowersFollowingViewController: QabeelaBaseViewController {
    // MARK: - Outlets
    @IBOutlet weak var stackView: UIStackView!
    @IBOutlet weak var followersView: UIView!
    @IBOutlet weak var followingView: UIView!
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var redIndicatorViewFollower: UIView!
    @IBOutlet weak var redIndicatorViewFollowing: UIView!
    
    // MARK: - Properties
    private var followers: [User] = []
    private var following: [User] = []
    private var selectedTab: TabType = .followers
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupSwipeGestures()
        switchToFollowers() // Default tab
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    // MARK: - Setup UI
    private func setupUI() {
        // Initial UI configuration
        updateSegmentAppearance()
        
        // Add tap gestures for segment switching
        let followersTapGesture = UITapGestureRecognizer(target: self, action: #selector(selectFollowers))
        followersView.addGestureRecognizer(followersTapGesture)
        
        let followingTapGesture = UITapGestureRecognizer(target: self, action: #selector(selectFollowing))
        followingView.addGestureRecognizer(followingTapGesture)
        
        // TableView setup
        tableView.dataSource = self
        tableView.delegate = self
        
        tableView.register(UINib(nibName: "FollowersFollowingTableViewCell", bundle: .main), forCellReuseIdentifier: "FollowersFollowingTableViewCell")
    }
    
    // MARK: - Setup Swipe Gestures
    private func setupSwipeGestures() {
        // Left Swipe Gesture
        let leftSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        leftSwipe.direction = .left
        view.addGestureRecognizer(leftSwipe)

        // Right Swipe Gesture
        let rightSwipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe(_:)))
        rightSwipe.direction = .right
        view.addGestureRecognizer(rightSwipe)
    }

    // MARK: - Handle Swipe Gestures
    @objc private func handleSwipe(_ gesture: UISwipeGestureRecognizer) {
        switch gesture.direction {
        case .left:
            // Switch to "Following" tab if currently on "Followers"
            if selectedTab == .followers {
                switchToFollowing()
            }
        case .right:
            // Switch to "Followers" tab if currently on "Following"
            if selectedTab == .following {
                switchToFollowers()
            }
        default:
            break
        }
    }

    // MARK: - Tab Switching
    @objc private func selectFollowers() {
        switchToFollowers()
    }
    
    @objc private func selectFollowing() {
        switchToFollowing()
    }
    
    private func switchToFollowers() {
        selectedTab = .followers
        updateSegmentAppearance()
        fetchFollowers()
    }
    
    private func switchToFollowing() {
        selectedTab = .following
        updateSegmentAppearance()
        fetchFollowing()
    }
    
    // MARK: - Update Segment Appearance
    private func updateSegmentAppearance() {
        UIView.animate(withDuration: 0.3) {
            switch self.selectedTab {
            case .followers:
                self.followersView.backgroundColor = .darkGray
                self.followingView.backgroundColor = .clear
                
                // Move red indicator to followers
                self.redIndicatorViewFollower.isHidden = false
                self.redIndicatorViewFollowing.isHidden = true
            case .following:
                self.followersView.backgroundColor = .clear
                self.followingView.backgroundColor = .darkGray
                
                // Move red indicator to following
                self.redIndicatorViewFollower.isHidden = true
                self.redIndicatorViewFollowing.isHidden = false
            }
        }
    }
    
    // MARK: - API Calls
    private func fetchFollowers() {
        DispatchQueue.global().async {
            self.getAPIResponse(api: .getFollowers, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: self.getHeaderContent()) { response in
                
                do {
                    self.followers = try JSONDecoder().decode([User].self, from: response)
                    DispatchQueue.main.async {
                        self.tableView.reloadData()
                    }
                } catch {
                    print("Failed to parse response: \(error)")
                }
            }
        }
    }
    
    private func fetchFollowing() {
        DispatchQueue.global().async {
            self.getAPIResponse(api: .getFollowing, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: self.getHeaderContent()) { response in
                
                do {
                    self.following = try JSONDecoder().decode([User].self, from: response)
                    let userIds = self.following.compactMap { $0.userID }
                    self.saveSubscriptionListLocally(userIds)
                    DispatchQueue.main.async {
                        self.tableView.reloadData()
                    }
                } catch {
                    print("Failed to parse response: \(error)")
                }
            }
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

// MARK: - UITableViewDataSource & UITableViewDelegate
extension FollowersFollowingViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch selectedTab {
        case .followers:
            return followers.count
        case .following:
            return following.count
        }
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "FollowersFollowingTableViewCell", for: indexPath) as? FollowersFollowingTableViewCell else {return UITableViewCell()}
        cell.followerNameLbl?.text = (selectedTab == .followers) ? followers[indexPath.row].username : following[indexPath.row].username
        cell.followerProfileImg.sd_setImage(with: URL(string: ((selectedTab == .followers) ? followers[indexPath.row].avatar : following[indexPath.row].avatar) ?? ""))
        cell.followContView.isHidden = (selectedTab == .followers)
        
        cell.followLbl.text = "Following" // User is subscribed
        cell.followLbl.textColor = .black
        cell.followContView.backgroundColor = .white
        
//        let userID = (selectedTab == .followers) ? followers[indexPath.row].userID : following[indexPath.row].userID
//        // Retrieve the subscription list from UserDefaults
//        let subscribedProfiles = getSubscriptionList()
//        
//        // Check if the user is in the subscription list
//        if subscribedProfiles.contains(userID ?? 0) {
//            cell.followLbl.text = "Following" // User is subscribed
//            cell.followLbl.textColor = .black
//            cell.followContView.backgroundColor = .white
//        } else {
//            cell.followLbl.text = "Follow" // User is not subscribed
//            cell.followLbl.textColor = .white
//            cell.followContView.backgroundColor = .clear
//        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ProfileViewController") as? ProfileViewController {
            vc.isOtherProfile = true
            if let userID = (selectedTab == .followers) ? followers[indexPath.row].userID : following[indexPath.row].userID {
                vc.otherUserID = userID
            }
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
}


struct User: Codable {
    let email: String?
    let phone: Int?
    let username: String?
    let userID: Int?
    let avatar: String?

    enum CodingKeys: String, CodingKey {
        case email, phone, username
        case userID = "user_id"
        case avatar
    }
}

