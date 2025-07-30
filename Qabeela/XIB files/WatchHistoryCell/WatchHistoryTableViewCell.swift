//
//  WatchHistoryTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 20/11/2024.
//

import UIKit

class WatchHistoryTableViewCell: UITableViewCell {
    
    @IBOutlet weak var videoNameLbl: UILabel!
    @IBOutlet weak var videoInfoLbl: UILabel!
    @IBOutlet weak var videodurationLbl: UILabel!
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var videoThumbnail: UIImageView!
    @IBOutlet weak var profileImgContView: UIView!
    @IBOutlet weak var videoDuration: UILabel!
    @IBOutlet weak var continueWatchingFromLbl: UILabel!
    @IBOutlet weak var continueWatchingFromContView: UIView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        // Initialization code
        videoNameLbl.font = UIFont(name: "Mulish-Medium", size: 14)
        videoInfoLbl.font = UIFont(name: "Mulish-Medium", size: 12)
        videodurationLbl.font = UIFont(name: "Lexend-Bold", size: 12)
        
        profileImgContView.layer.cornerRadius = profileImgContView.frame.height/2
        profileImg.layer.cornerRadius = profileImg.frame.height/2
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        // Configure the view for the selected state
    }
}
