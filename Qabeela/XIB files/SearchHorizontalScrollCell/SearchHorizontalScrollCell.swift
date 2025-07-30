//
//  searchHorizontalScrollCell.swift
//  Qabeela
//
//  Created by macbook pro on 02/07/2024.
//

import UIKit

class SearchHorizontalScrollCell: UICollectionViewCell {
    
    @IBOutlet weak var categoryLbl: UILabel!
    @IBOutlet weak var categoryBackView: UIView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        categoryLbl.font = UIFont(name: "Roboto-Regular", size: 12)
    }
}
