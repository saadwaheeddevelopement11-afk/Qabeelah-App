//
//  WatchHistoryTableViewCellNew.swift
//  Qabeela
//
//  Created by macbook pro on 27/02/2025.
//

import UIKit

class WatchHistoryTableViewCellNew: UITableViewCell {
    
    @IBOutlet weak var thumbnail: UIImageView!
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var watchVideoFromLbl: UILabel!
    @IBOutlet weak var videoWatchDuration: UILabel!
    @IBOutlet weak var cancelBtn: UIButton!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
}
