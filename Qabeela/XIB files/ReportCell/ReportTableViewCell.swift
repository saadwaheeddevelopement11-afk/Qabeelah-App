//
//  ReportTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 05/08/2024.
//

import UIKit

class ReportTableViewCell: UITableViewCell {
    
    @IBOutlet weak var selectionImage: UIImageView!
    @IBOutlet weak var reasonLbl: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

    }
}


