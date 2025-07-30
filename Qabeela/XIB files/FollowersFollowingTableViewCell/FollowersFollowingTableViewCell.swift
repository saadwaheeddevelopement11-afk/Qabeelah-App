//
//  FollowersFollowingTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 26/01/2025.
//

import UIKit

class FollowersFollowingTableViewCell: UITableViewCell {
    
    @IBOutlet weak var followContView: UIView!
    @IBOutlet weak var followLbl: UILabel!
    @IBOutlet weak var followBtn: UIButton!
    @IBOutlet weak var followerProfileImg: UIImageView!
    @IBOutlet weak var followerNameLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        followContView.layer.borderWidth = 1
        followContView.layer.borderColor = UIColor.white.cgColor
        followContView.layer.cornerRadius = followContView.bounds.size.height/2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
}
