//
//  MusicListTblViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 27/01/2025.
//

import UIKit

class MusicListTblViewCell: UITableViewCell {
    
    @IBOutlet weak var titleLbl: UILabel!
    @IBOutlet weak var playBtn: UIButton!
    @IBOutlet weak var playImg: UIImageView!
    @IBOutlet weak var selectOrDownloadImg: UIImageView!
    @IBOutlet weak var selectOrDownloadBtn: UIButton!
    @IBOutlet weak var downloadPercentageLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        titleLbl.font = UIFont(name: "Roboto-Regular", size: 13)
        downloadPercentageLbl.font = UIFont(name: "Roboto-Regular", size: 12)
    }

    func configure(with sound: SoundModel) {
        downloadPercentageLbl.text = ""
        titleLbl.text = sound.title
        downloadPercentageLbl.isHidden = !sound.isDownloading
        downloadPercentageLbl.text = "Downloading: \(Int(sound.progress * 100))%"
        playImg.image = UIImage(named: sound.localPath == nil ? "downloadIcon" : "play")
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
}
