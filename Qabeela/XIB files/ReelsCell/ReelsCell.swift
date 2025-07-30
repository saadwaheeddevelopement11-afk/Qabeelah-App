//
//  ReelsCell.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit

class ReelsCell: UICollectionViewCell {
    
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var reelInfoView: UIView!
    @IBOutlet weak var reelsViewsLbl: UILabel!
    @IBOutlet weak var reelsTitleLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        reelsTitleLbl.font = UIFont(name: "Roboto-Regular", size: 13)
        reelsViewsLbl.font = UIFont(name: "Roboto-Regular", size: 12)
    }
}
