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

class SelectVisibilityVC: UIViewController {
    
    @IBOutlet weak var privateBtn: UIButton!
    @IBOutlet weak var publicBtn: UIButton!
    @IBOutlet weak var confirmButton: UIButton!
    
    @IBOutlet weak var publicImgView: UIImageView!
    @IBOutlet weak var privateImgView: UIImageView!

    weak var delegate: SelectVisibilityDelegate?
    var currentSelection = "Visibility"
    
    private var selectedvisibility: String?
    private let selectedImage = UIImage(named: "check") // Replace with your selected image
    private let deselectedImage = UIImage(named: "UnCheck") // Replace with your deselected image

    override func viewDidLoad() {
        super.viewDidLoad()
        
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
        
        // Add tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(viewTapped))
        self.view.addGestureRecognizer(tapGesture)
    }

    @IBAction func publicButtonTapped(_ sender: UIButton) {
        selectedvisibility = "Public"
        publicImgView.image = selectedImage
        privateImgView.image = deselectedImage
    }
    
    @IBAction func PublicButtonTapped(_ sender: UIButton) {
        selectedvisibility = "Private"
        publicImgView.image = deselectedImage
        privateImgView.image = selectedImage
    }
    
    @IBAction func confirmButtonTapped(_ sender: UIButton) {
        guard let visibility = selectedvisibility else {
            // Show an alert or some feedback to select a gender
            let alert = UIAlertController(title: "Error", message: "Please select visibility.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            present(alert, animated: true, completion: nil)
            return
        }
        delegate?.didSelectVisibility(visibility)
        self.dismiss(animated: true, completion: nil)
    }
    
    @objc func viewTapped() {
        self.dismiss(animated: true, completion: nil)
    }
}
