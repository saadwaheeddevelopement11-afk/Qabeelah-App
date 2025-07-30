//
//  DiscoverVideosCell.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit

class DiscoverVideosCell: UICollectionViewCell {
    
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var playIcon: UIImageView!
    @IBOutlet weak var viewsCountLbl: UILabel!
    @IBOutlet weak var commentsCountLbl: UILabel!
    @IBOutlet weak var infoBtn: UIButton!
    @IBOutlet weak var infoIcon: UIImageView!
    @IBOutlet weak var lockImg: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }
}
