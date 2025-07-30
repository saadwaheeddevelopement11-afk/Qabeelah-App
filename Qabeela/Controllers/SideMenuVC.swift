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

        // Do any additional setup after loading the view.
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
//        openURLInBrowser(urlString: Constants().termsAndConditions)
    }
    
    @IBAction func privacyPolicyBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "PrivacyTermsViewController") as? PrivacyTermsViewController {
            vc.url = .privacyPolicy
            self.navigationController?.pushViewController(vc, animated: true)
        }
//        openURLInBrowser(urlString: Constants().privacyPolicy)
    }
    
    @IBAction func deleteYourAccountBtn(_ sender: UIButton) {
        // Check if the side menu is currently presented
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "PrivacyTermsViewController") as? PrivacyTermsViewController {
            vc.url = .DeleteAccount
            self.navigationController?.pushViewController(vc, animated: true)
        }
//        deactivateAccount(phn: UserDefaults.standard.integer(forKey: Constants().kPhone))
    }
    
    func deactivateAccount(phn: Int) {
        self.dismiss(animated: true) { [weak self] in
            guard let self = self else { return }
            
            // Show confirmation alert
            let alertController = UIAlertController(
                title: "Confirm Deactivation",
                message: "Are you sure you want to deactivate your account? This action cannot be undone.",
                preferredStyle: .alert
            )
            
            // Confirm action
            let confirmAction = UIAlertAction(title: "Yes", style: .destructive) { _ in
                Loader.shared.showLoader(on: self.view)
                let urlString = Constants().kBaseURL1 + "/api/deactivate_account?phone=\(phn)"
                self.getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: self.getHeaderContent()) { response in
                    print(response)
                    Loader.shared.hideLoader()
                    self.handleAccountDeactivationResponse(data: response)
                }
            }
            
            // Cancel action
            let cancelAction = UIAlertAction(title: "Cancel", style: .cancel, handler: nil)
            
            // Add actions
            alertController.addAction(confirmAction)
            alertController.addAction(cancelAction)
            
            // Present the alert from the root view controller
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = scene.windows.first?.rootViewController {
                rootVC.present(alertController, animated: true, completion: nil)
            }
        }
    }

    func handleAccountDeactivationResponse(data: Data) {
        do {
            // Decode the response into the model
            let response = try JSONDecoder().decode(DeactivateAccountResponse.self, from: data)
            
            if response.status == 200 {
                // Success case
                print("Success: \(response.detail)")
                UIApplication.shared.topViewController()?.showToast(message: response.detail)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    self.performLogout()
                }
            } else {
                // Failure case
                print("Failed: \(response.detail)")
                DispatchQueue.main.async {
                    UIApplication.shared.topViewController()?.showToast(message: response.detail)
                }
            }
        } catch {
            // Handle decoding error
            print("Error decoding response: \(error.localizedDescription)")
            
            DispatchQueue.main.async {
                UIApplication.shared.topViewController()?.showToast(message: "Unexpected response from the server.")
            }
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

struct DeactivateAccountResponse: Decodable {
    let status: Int
    let detail: String
}
