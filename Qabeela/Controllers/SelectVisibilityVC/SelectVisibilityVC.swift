//
//  SelectVisibilityVC.swift
//  Qabeela
//
//  Created by macbook pro on 17/12/2024.
//

import UIKit

protocol SelectVisibilityDelegate: AnyObject {
    func didSelectVisibility(_ visibility: String)
}

protocol SelectVideoTypeDelegate: AnyObject {
    func didSelectVideoType(_ type: String, segment: Int)
}

enum SelectionMode {
    case visibility
    case videoType
}

class SelectVisibilityVC: UIViewController {
    
    @IBOutlet weak var privateBtn: UIButton!
    @IBOutlet weak var publicBtn: UIButton!
    @IBOutlet weak var confirmButton: UIButton!
    
    @IBOutlet weak var publicImgView: UIImageView!
    @IBOutlet weak var privateImgView: UIImageView!
    
    @IBOutlet weak var firstOptionLbl: UILabel!
    @IBOutlet weak var secondOptionLbl: UILabel!

    weak var delegate: SelectVisibilityDelegate?
    weak var videoTypeDelegate: SelectVideoTypeDelegate?
    
    var selectionMode: SelectionMode = .visibility
    var currentSelection = "Visibility"
    
    private var selectedvisibility: String?
    private var selectedVideoType: String?
    private var selectedSegment: Int = 1 // 1 for Mood, 0 for Video
    
    private let selectedImage = UIImage(named: "check")
    private let deselectedImage = UIImage(named: "UnCheck")

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set background to clear for transparent popup
        view.backgroundColor = .clear
        
        // Configure UI based on selection mode
        if selectionMode == .videoType {
            // Update labels for video type selection
            firstOptionLbl.text = "Moods"
            secondOptionLbl.text = "Video"
        } else {
            // Update labels for video type selection
            firstOptionLbl.text = "Public"
            secondOptionLbl.text = "Private"
        }
        
        // Set initial selection
        switch selectionMode {
        case .visibility:
            switch currentSelection {
            case "Public":
                publicImgView.image = selectedImage
                privateImgView.image = deselectedImage
                selectedvisibility = "Public"
            case "Private":
                publicImgView.image = deselectedImage
                privateImgView.image = selectedImage
                selectedvisibility = "Private"
            default:
                publicImgView.image = deselectedImage
                privateImgView.image = deselectedImage
                selectedvisibility = nil
            }
        case .videoType:
            switch currentSelection {
            case "Moods", "Mood":
                publicImgView.image = selectedImage
                privateImgView.image = deselectedImage
                selectedVideoType = "Moods"
                selectedSegment = 1
            case "Video":
                publicImgView.image = deselectedImage
                privateImgView.image = selectedImage
                selectedVideoType = "Video"
                selectedSegment = 0
            default:
                publicImgView.image = selectedImage
                privateImgView.image = deselectedImage
                selectedVideoType = "Moods"
                selectedSegment = 1
            }
        }
        
        // Add tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(viewTapped))
        self.view.addGestureRecognizer(tapGesture)
    }

    @IBAction func publicButtonTapped(_ sender: UIButton) {
        switch selectionMode {
        case .visibility:
            selectedvisibility = "Public"
            publicImgView.image = selectedImage
            privateImgView.image = deselectedImage
        case .videoType:
            selectedVideoType = "Moods"
            selectedSegment = 1
            publicImgView.image = selectedImage
            privateImgView.image = deselectedImage
        }
    }
    
    @IBAction func PublicButtonTapped(_ sender: UIButton) {
        switch selectionMode {
        case .visibility:
            selectedvisibility = "Private"
            publicImgView.image = deselectedImage
            privateImgView.image = selectedImage
        case .videoType:
            selectedVideoType = "Video"
            selectedSegment = 0
            publicImgView.image = deselectedImage
            privateImgView.image = selectedImage
        }
    }
    
    @IBAction func confirmButtonTapped(_ sender: UIButton) {
        switch selectionMode {
        case .visibility:
            guard let visibility = selectedvisibility else {
                let alert = UIAlertController(title: "", message: "Please select visibility.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
                present(alert, animated: true, completion: nil)
                return
            }
            delegate?.didSelectVisibility(visibility)
        case .videoType:
            guard let videoType = selectedVideoType else {
                let alert = UIAlertController(title: "", message: "Please select a video type.", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
                present(alert, animated: true, completion: nil)
                return
            }
            videoTypeDelegate?.didSelectVideoType(videoType, segment: selectedSegment)
        }
        self.dismiss(animated: true, completion: nil)
    }
    
    @objc func viewTapped() {
        self.dismiss(animated: true, completion: nil)
    }
}
