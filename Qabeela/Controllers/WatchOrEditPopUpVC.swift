//
//  WatchOrEditPopUpVC.swift
//  Qabeela
//
//  Created by macbook pro on 16/01/2025.
//

import UIKit

enum selectionOption {
    case WatchVideo
    case EditVideo
}

enum mediaType {
    case video
    case reel
}


protocol SelectOptionDelegate {
    func didSelectOption(option: selectionOption, index: Int, type: mediaType)
}

class WatchOrEditPopUpVC: UIViewController {

    var selectionDelegate: SelectOptionDelegate?
    var selectedIndex: Int?
    var mediaType: mediaType = .video
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set background to clear color for transparent popup
        view.backgroundColor = .clear

        // Do any additional setup after loading the view.
    }
    
    @IBAction func watchVideoClicked(_ sender: UIButton) {
        print("Watch video clicked")
        self.dismiss(animated: true)
        selectionDelegate?.didSelectOption(option: .WatchVideo, index: selectedIndex ?? 0, type: mediaType)
    }

    @IBAction func editVideoClicked(_ sender: UIButton) {
        print("Edit video clicked")
        self.dismiss(animated: true) 
        selectionDelegate?.didSelectOption(option: .EditVideo, index: selectedIndex ?? 0, type: mediaType)
    }
}

