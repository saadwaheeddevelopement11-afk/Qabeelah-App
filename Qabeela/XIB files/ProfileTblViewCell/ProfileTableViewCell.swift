//
//  ProfileTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 29/01/2025.
//

import UIKit

class ProfileTableViewCell: UITableViewCell {
    
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var profileNameTitle: UILabel!
    @IBOutlet weak var followersLbl: UILabel!
    @IBOutlet weak var ProfileBtn: UIButton!
    @IBOutlet weak var followLbl: UILabel!
    @IBOutlet weak var followContView: UIView!


    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        followContView.layer.borderColor = UIColor.white.cgColor
        followContView.layer.borderWidth = 1
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
        profileImg.layer.cornerRadius = profileImg.bounds.height/2
    }
}
