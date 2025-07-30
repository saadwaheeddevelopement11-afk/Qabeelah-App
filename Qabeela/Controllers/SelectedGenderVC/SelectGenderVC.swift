//
//  SelectGenderVC.swift
//  Qabeela
//
//  Created by macbook pro on 01/08/2024.
//

import UIKit

protocol SelectGenderDelegate: AnyObject {
    func didSelectGender(_ gender: String)
}

class SelectGenderVC: UIViewController {

    @IBOutlet weak var maleButton: UIButton!
    @IBOutlet weak var femaleButton: UIButton!
    @IBOutlet weak var otherButton: UIButton!
    @IBOutlet weak var confirmButton: UIButton!
    
    @IBOutlet weak var maleImageView: UIImageView!
    @IBOutlet weak var femaleImageView: UIImageView!
    @IBOutlet weak var otherImageView: UIImageView!
    
    weak var delegate: SelectGenderDelegate?
    
    var selectedGender: String?
    private let selectedImage = UIImage(named: "check") // Replace with your selected image
    private let deselectedImage = UIImage(named: "UnCheck") // Replace with your deselected image

    override func viewDidLoad() {
        super.viewDidLoad()
        // Set initial state
        maleImageView.image = deselectedImage
        femaleImageView.image = deselectedImage
        
        // Add tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(viewTapped))
        self.view.addGestureRecognizer(tapGesture)
        
        setDefaultsSelection()
    }
    
    func setDefaultsSelection() {
        guard selectedGender != nil else {return}
        if selectedGender == "Male" {
            maleImageView.image = selectedImage
            femaleImageView.image = deselectedImage
            otherImageView.image = deselectedImage
        } else if selectedGender == "Female" {
            maleImageView.image = deselectedImage
            otherImageView.image = deselectedImage
            femaleImageView.image = selectedImage
        } else {
            selectedGender = "Other"
            otherImageView.image = selectedImage
            femaleImageView.image = deselectedImage
            maleImageView.image = deselectedImage
        }
    }

    @IBAction func maleButtonTapped(_ sender: UIButton) {
        selectedGender = "Male"
        maleImageView.image = selectedImage
        femaleImageView.image = deselectedImage
        otherImageView.image = deselectedImage
    }
    
    @IBAction func femaleButtonTapped(_ sender: UIButton) {
        selectedGender = "Female"
        maleImageView.image = deselectedImage
        otherImageView.image = deselectedImage
        femaleImageView.image = selectedImage
    }
    
    @IBAction func otherButtonTapped(_ sender: UIButton) {
        selectedGender = "Other"
        otherImageView.image = selectedImage
        femaleImageView.image = deselectedImage
        maleImageView.image = deselectedImage
    }
    
    @IBAction func confirmButtonTapped(_ sender: UIButton) {
        guard let gender = selectedGender else {
            // Show an alert or some feedback to select a gender
            let alert = UIAlertController(title: "Error", message: "Please select a gender.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            present(alert, animated: true, completion: nil)
            return
        }
        delegate?.didSelectGender(gender)
        self.dismiss(animated: true, completion: nil)
    }
    
    @objc func viewTapped() {
        self.dismiss(animated: true, completion: nil)
    }
}

