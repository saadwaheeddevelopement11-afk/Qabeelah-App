//
//  CommentsVCTableVCell.swift
//  Qabeela
//
//  Created by macbook pro on 19/07/2024.
//

import UIKit

class CommentsVCTableVCell: UITableViewCell {
    
    @IBOutlet weak var commentLbl: UILabel!
    @IBOutlet weak var likeBtn: UIButton!
    @IBOutlet weak var likeImg: UIImageView!
    @IBOutlet weak var userName: UILabel!
    @IBOutlet weak var userImg: UIImageView!
    @IBOutlet weak var timeLbl: UILabel!
    @IBOutlet weak var leftMarginConstraint: NSLayoutConstraint!
    @IBOutlet weak var replyImgWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var userImgWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var replyContView: UIView!
    @IBOutlet weak var replyBtn: UIButton!
    @IBOutlet weak var likesLbl: UILabel!
    @IBOutlet weak var mdiaViewHeight: NSLayoutConstraint!
    @IBOutlet weak var mdiaImageview: UIImageView!
    @IBOutlet weak var videoMediaIcon: UIImageView!
    @IBOutlet weak var likesAndReplyCont: UIView!
    @IBOutlet weak var playMediaBtn: UIButton!
        
//    var onLike: (() -> Void)?

    override func awakeFromNib() {
        super.awakeFromNib()
//        likeBtn.addTarget(self, action: #selector(likeButtonTapped), for: .touchUpInside)
    }
    
//    @objc func likeButtonTapped() {
//        onLike?()
//        likeImg.image = UIImage(named: "likedIcon")
//    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
}
