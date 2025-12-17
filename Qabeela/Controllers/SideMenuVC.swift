//
//  SideMenuVC.swift
//  Qabeela
//
//  Created by macbook pro on 20/11/2024.
//

import UIKit

class SideMenuVC: QabeelaBaseViewController {
    
    @IBOutlet weak var profileImg: UIImageView!
    @IBOutlet weak var userName: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        if let urlString = UserDefaults.standard.value(forKey: Constants().kAvatar) as? String {
            self.profileImg.sd_setImage(with: URL(string: urlString))
        }
        
        updateFullNameLabel()
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    func updateFullNameLabel() {
        // Retrieve first name and last name from UserDefaults
        let firstName = UserDefaults.standard.string(forKey: Constants().kFirstName) ?? ""
        let lastName = UserDefaults.standard.string(forKey: Constants().kLastName) ?? ""
        
        // Concatenate first name and last name
        let fullName = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        
        // Update the label
        userName.text = fullName.isEmpty ? "Name not available" : fullName
    }

    @IBAction func recentUploadsVC(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "RecentUploadsVC") as? RecentUploadsVC {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func watchHistoryBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "WatchHistoryViewController") as? WatchHistoryViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func watchListBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "WatchLaterViewController") as? WatchLaterViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func termsAndConditionsBtn(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "PrivacyTermsViewController") as? PrivacyTermsViewController {
            vc.url = .termsAndConditions
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func privacyPolicyBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "PrivacyTermsViewController") as? PrivacyTermsViewController {
            vc.url = .privacyPolicy
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func deleteYourAccountBtn(_ sender: UIButton) {
        // Navigate to delete account verification screen
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "DeleteAccountVerificationVC") as? DeleteAccountVerificationVC {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func openURLInBrowser(urlString: String) {
        guard let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) else {
            print("Invalid URL or cannot open URL")
            return
        }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }
    
    @IBAction func logoutBtn(_ sender: UIButton) {
        
        // Check if the side menu is currently presented
        self.dismiss(animated: true) { [weak self] in
            // After dismissing the side menu, present the alert
            self?.logout()
        }
    }
}

// Moved to DeleteAccountConfirmationVC.swift
