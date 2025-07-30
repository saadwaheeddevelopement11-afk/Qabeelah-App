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
}
