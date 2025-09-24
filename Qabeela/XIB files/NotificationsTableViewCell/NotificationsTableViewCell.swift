//
//  NotificationsTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 24/01/2025.
//

import UIKit

class NotificationsTableViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var descriptionLbl: UILabel!
    @IBOutlet weak var dateLbl: UILabel!
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var notificationImg: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
        profileImg.layer.cornerRadius = profileImg.bounds.height/2
    }
    
    func setNotificationType(_ type: String?) {
        // Set different icons based on notification type
        switch type {
        case "subscribed_u", "unsubscribed_u":
//            notificationIcon.image = UIImage(systemName: "person.circle.fill")
            print("unsubscribed_u")
        case "liked_ur_video", "liked_ur_comment":
//            notificationIcon.image = UIImage(systemName: "heart.fill")
            print("liked_ur_video or liked_ur_comment")
        case "commented_ur_video", "replied_2ur_comment":
//            notificationIcon.image = UIImage(systemName: "text.bubble.fill")
            print("commented_ur_video or replied_2ur_comment")
        case "disliked_ur_comment":
//            notificationIcon.image = UIImage(systemName: "hand.thumbsdown.fill")
            print("disliked_ur_comment")
        default:
            print("Unknown type")
//            notificationIcon.image = UIImage(systemName: "bell.fill")
        }
    }
}
