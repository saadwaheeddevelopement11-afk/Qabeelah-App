//
//  SignUpVC.swift
//  Qabeela
//
//  Created by macbook pro on 05/06/2024.
//

import UIKit

class SignUpVC: QabeelaBaseViewController {
    
    @IBOutlet weak var fullNameTextField: FloatingLabelTextField!
    @IBOutlet weak var userNameTextField: FloatingLabelTextField!
    @IBOutlet weak var emailaddressTextField: FloatingLabelTextField!
    @IBOutlet weak var phoneNumberTextField: FloatingLabelTextField!
    @IBOutlet weak var whatsAppNoTextField: FloatingLabelTextField!
    @IBOutlet weak var passwordTextField: FloatingLabelTextField!
    
    @IBOutlet weak var fullNameLbl: UILabel!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var emailAddressLbl: UILabel!
    @IBOutlet weak var phoneNumberLbl: UILabel!
    @IBOutlet weak var whatsappNoLbl: UILabel!
    @IBOutlet weak var passwordLbl: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        self.navigationController?.navigationBar.isHidden = true
        
        fullNameTextField.delegate = self
        userNameTextField.delegate = self
        emailaddressTextField.delegate = self
        phoneNumberTextField.delegate = self
        whatsAppNoTextField.delegate = self
        passwordTextField.delegate = self
        
        // Set the floating labels
        fullNameTextField.floatingLabel = fullNameLbl
        userNameTextField.floatingLabel = userNameLbl
        emailaddressTextField.floatingLabel = emailAddressLbl
        phoneNumberTextField.floatingLabel = phoneNumberLbl
        whatsAppNoTextField.floatingLabel = whatsappNoLbl
        passwordTextField.floatingLabel = passwordLbl
        
        // Setup keyboard dismissal on tap
        setupKeyboardDismissal()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func submitBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "OTPViewController") as? OTPViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}


