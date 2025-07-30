//
//  CategoriesSelectionTblVCell.swift
//  Qabeela
//
//  Created by macbook pro on 17/12/2024.
//

import UIKit

class CategoriesSelectionTblVCell: UITableViewCell {
    
    @IBOutlet weak var categoryName: UILabel!
    @IBOutlet weak var selectionRadioImg: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
}
