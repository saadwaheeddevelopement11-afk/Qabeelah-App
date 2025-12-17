//
//  RecentUploadsCell.swift
//  Qabeela
//
//  Created by macbook pro on 21/01/2025.
//

import UIKit

class RecentUploadsCell: UITableViewCell {
    
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var titlelbl: UILabel!
    @IBOutlet weak var descriptionLbl: UILabel!
    @IBOutlet weak var statusLbl: UILabel!
    @IBOutlet weak var statusImg: UIImageView!
    @IBOutlet weak var cancelBtn: UIButton!
    @IBOutlet weak var retryBtn: UIButton!
    @IBOutlet weak var percentageLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        titlelbl.font = UIFont(name: "Roboto-Regular", size: 14)
        descriptionLbl.font = UIFont(name: "Roboto-Regular", size: 13)
        statusLbl.font = UIFont(name: "Roboto-Regular", size: 13)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
}
