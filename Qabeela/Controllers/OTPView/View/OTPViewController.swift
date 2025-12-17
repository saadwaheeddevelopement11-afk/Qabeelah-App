//
//  OTPViewController.swift
//  Qabeela
//
//  Created by macbook pro on 01/07/2024.
//

import UIKit
import SVPinView

class OTPViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var agreementTextField: UITextView!
    @IBOutlet weak var phoneNobtn: UIButton!
    @IBOutlet weak var enterOtpDescriptionLbl: UILabel!
    @IBOutlet weak var enterPhnOrEmailLbl: UILabel!
    @IBOutlet weak var pinView: SVPinView!
    
    var phn = ""
    var email = ""
    
    var isLoggedInWithPhone = false
    var comingFromResetPassword = false
    var comingFromDeleteAccount = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        //set aggrement string with actions
        self.setAggrementAttributedString()
        setupAggrementTextView()
        
        pinView.didFinishCallback = { [weak self] pin in
            print("The pin entered is \(pin)")
            self?.handleOTP()
        }
        
        if isLoggedInWithPhone {
            enterPhnOrEmailLbl.text = phn
            enterOtpDescriptionLbl.text = "Enter the 4 digits code that was sent to your mobile number"
        } else {
            enterPhnOrEmailLbl.text = email
            enterOtpDescriptionLbl.text = "Enter the 4 digits code that was sent to your email"
        }
    }
    
    func setupAggrementTextView() {
        let attributedString = NSMutableAttributedString(string: "By signing up, you confirm that you agree to our Terms & Conditions and have read and understood our Privacy Policy")
        
        // Set the link attributes
        attributedString.addAttribute(.link, value: "https://portallapp.com/pages/terms-of-use", range: NSRange(location: 48, length: 19))
        attributedString.addAttribute(.link, value: "https://portallapp.com/pages/portall-customer-privacy-notice", range: NSRange(location: 100, length: 15))
        
        // Set the text color and font attributes for the entire string
        let textColor = UIColor.white
        let fontSize: CGFloat = 13
        let font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        attributedString.addAttribute(.foregroundColor, value: textColor, range: NSRange(location: 0, length: attributedString.length))
        attributedString.addAttribute(.font, value: font, range: NSRange(location: 0, length: attributedString.length))

        // Set the text color of "Terms & Conditions" to green
        attributedString.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 48, length: 19))

        // Set the text color of "Privacy Policy" to green
        attributedString.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 100, length: 15))
        
        agreementTextField.attributedText = attributedString
        
        // Set the text alignment to center
        agreementTextField.textAlignment = .center
    }
    
    @IBAction func editPhnOrEmailBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func submitBtn(_ sender: UIButton) {
        self.handleOTP()
    }
}

extension OTPViewController: PresentedViewControllerDelegate {
    
    func didFinishPresenting() {
        let storyboard = UIStoryboard(name: "MainTabBar", bundle: nil)
        if let initialViewController = storyboard.instantiateInitialViewController() {
            if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                appDelegate.window?.rootViewController = initialViewController
                appDelegate.window?.makeKeyAndVisible()
            }
        } else {
            print("Could not instantiate initial view controller from MainTabBar storyboard")
        }
    }
}
