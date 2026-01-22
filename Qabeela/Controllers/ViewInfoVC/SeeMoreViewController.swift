//
//  VideoInfoViewController.swift
//  Qabeela
//
//  Created by macbook pro on 23/01/2025.
//

import UIKit
import SDWebImage

protocol SeeMoreDelegate {
    func didTapGoTOProfile(video: Video)
    func didfollow()
}

class SeeMoreViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var likesCountLabel: UILabel!
    @IBOutlet weak var viewsCountLabel: UILabel!
    @IBOutlet weak var dateMonthLabel: UILabel!
    @IBOutlet weak var yearLabel: UILabel!
    @IBOutlet weak var descriptionLlabel: UILabel!
    @IBOutlet weak var userNameLabel: UILabel!
    @IBOutlet weak var followersCountLabel: UILabel!
    @IBOutlet weak var followFollowingLabel: UILabel!
    @IBOutlet weak var userProfileImg: UIImageView!
    @IBOutlet weak var followContView: UIView!
    
    var video: Video?
    var visitProfileDelagate: SeeMoreDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set background to clear for transparent popup
        view.backgroundColor = .clear
        
        titleLabel.font = UIFont(name: "Roboto-Medium", size: 15)
        descriptionLlabel.font = UIFont(name: "Roboto-Regular", size: 15)
        
        followContView.layer.borderWidth = 1
        followContView.layer.borderColor = UIColor.white.cgColor
        followContView.layer.cornerRadius = followContView.bounds.size.height/2
        
        titleLabel.text = video?.title
        likesCountLabel.text = formatNumbers(video?.likes ?? 0)
        viewsCountLabel.text = formatNumbers(video?.views ?? 0)
        descriptionLlabel.text = video?.description ?? ""
        userNameLabel.text = video?.username
        followersCountLabel.text = "3 followers" //formatNumbers(video.followers)
        userProfileImg.layer.cornerRadius = userProfileImg.bounds.height/2
        let avatarUrl = URL(string: "\(video?.avatar ?? "")")
        userProfileImg.sd_setImage(with: avatarUrl, placeholderImage: UIImage(named: "profilePlaceholder"), completed: nil)
        followersCountLabel.text = "\(formatNumbers(video?.subscribersCount ?? 0)) Followers"
        let dateComponent = self.extractDateComponents(from: video?.time ?? 0)
        dateMonthLabel.text = "\(dateComponent.day) \(dateComponent.monthShort)"
        yearLabel.text = "\(dateComponent.year)"
        
        if let userID = video?.userID {
            // Get current user ID
            let currentUserID = UserDefaults.standard.integer(forKey: Constants().kUserID)
            
            // Hide follow button if viewing own profile
            if userID == currentUserID {
                followContView.isHidden = true
            } else {
                followContView.isHidden = false
            // Retrieve the subscription list from UserDefaults
            let subscribedProfiles = getSubscriptionList()
            
            // Check if the user is in the subscription list
            if subscribedProfiles.contains(userID) {
                followFollowingLabel.text = "Following" // User is subscribed
                followFollowingLabel.textColor = .black
                followContView.backgroundColor = .white
            } else {
                followFollowingLabel.text = "Follow" // User is not subscribed
                followFollowingLabel.textColor = .white
                followContView.backgroundColor = .clear
                }
            }
        } else {
            followContView.isHidden = true // Hide if no userID
        }
    }
    
    override func onNetworkReconnect() {
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        print("Connected back to network, at SeeMoreViewController")
    }
    
    /// Updates the follow label text
    private func updateFollowButton(labelText: String) {
        
        followFollowingLabel.text = labelText
        if labelText == "Follow" {
            followFollowingLabel.textColor = .white
            followContView.backgroundColor = .clear
        } else {
            followFollowingLabel.textColor = .black
            followContView.backgroundColor = .white
        }
    }
    
    @IBAction func followBtn(_ sender: UIButton) {
        print("Follow button clicked")
        
        self.triggerHapticFeedback(type: .medium)
        
        if followFollowingLabel.text == "Follow" {
            followFollowingLabel.text = "Following"
            followFollowingLabel.textColor = .black
            followContView.backgroundColor = .white
        } else {
            followFollowingLabel.text = "Follow"
            followFollowingLabel.textColor = .white
            followContView.backgroundColor = .clear
        }
        
        // Provide user feedback with animation
        animateFollowView(label: followFollowingLabel)
        
        // Disable the button to prevent multiple clicks
        sender.isUserInteractionEnabled = false
        
        // Construct API URL
        guard let userID = video?.userID else { return }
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
                        self.updateFollowButton(labelText: "Following")
                    } else if action == "unsubscribed" {
                        // User unsubscribed successfully
                        self.updateFollowButton(labelText: "Follow")
                    } else {
                        print("Unexpected response")
                    }
                    
                    // Persist subscription list locally
                    if let subscriptionList = subscriptionList {
                        self.saveSubscriptionListLocally(subscriptionList)
                    }
                    self.visitProfileDelagate?.didfollow()
                }
            } else {
                DispatchQueue.main.async {
                    print("Failed to parse response")
                    sender.isEnabled = true
                }
            }
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.dismiss(animated: true)
    }
    
    @IBAction func gotoProfileBtn(_ sender: UIButton) {
        
        self.dismiss(animated: true)
        if video != nil {
            visitProfileDelagate?.didTapGoTOProfile(video: video!)
        }
    }
}
