//
//  CommunitiesTblViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 30/07/2025.
//

import UIKit

class CommunitiesTblViewCell: UITableViewCell {
    
    @IBOutlet weak var communityImage: UIImageView!
    @IBOutlet weak var communityLbl: UILabel!
    @IBOutlet weak var membersCountLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
