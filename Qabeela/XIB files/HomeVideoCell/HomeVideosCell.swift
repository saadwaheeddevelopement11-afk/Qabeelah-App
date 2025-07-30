//
//  HomeVideosCell.swift
//  Qabeela
//
//  Created by macbook pro on 02/07/2024.
//

import UIKit
import SkeletonView

class HomeVideosCell: UITableViewCell {
    
    @IBOutlet weak var nameLbl: UILabel!
    @IBOutlet weak var videoNameLbl: UILabel!
    @IBOutlet weak var videoInfoLbl: UILabel!
    @IBOutlet weak var videodurationLbl: UILabel!
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var videoThumbnail: UIImageView!
    @IBOutlet weak var profileImgContView: UIView!
    @IBOutlet weak var videoDuration: UILabel!
    @IBOutlet weak var profileBtnTapped: UIButton!
    @IBOutlet weak var continueWatchingLbl: UILabel!
    @IBOutlet weak var watchedProgressView: UIProgressView!
    @IBOutlet weak var watchedProgressContView: UIView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        nameLbl.font = UIFont(name: "Roboto-Regular", size: 13)
        videoNameLbl.font = UIFont(name: "Roboto-Medium", size: 14)
        videoInfoLbl.font = UIFont(name: "Roboto-Regular", size: 13)
        videodurationLbl.font = UIFont(name: "Roboto-Medium", size: 12)
        
        profileImgContView.layer.cornerRadius = profileImgContView.bounds.height/2
        profileImg.layer.cornerRadius = profileImg.bounds.height/2
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
}
