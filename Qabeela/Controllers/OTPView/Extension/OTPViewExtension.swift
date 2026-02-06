//
//  OTPViewExtension.swift
//  Qabeela
//
//  Created by macbook pro on 22/07/2024.
//

import Foundation
import UIKit

extension OTPViewController {
    
    func handleOTP() {
        let pin = pinView.getPin()
        
        // Basic validation for OTP input
        if pin.isEmpty || pin.count < 4 {
            showToast(message: "Please enter OTP first!", font: UIFont.systemFont(ofSize: 14))
            return
        }
        
        var urlString = ""
        var params: [String: Any]?
        
        Loader.shared.showLoader(on: self.view)
        if isLoggedInWithPhone {
            // Phone number verification API
            let formattedPhone = getFormattedPhoneNumber(phn: phn)
            params = nil
            urlString = "\(Constants().kBaseURL1)/api/verify_otp?phone=\(formattedPhone)&otp=\(pin)"
        } else {
            // Email verification API
            params = [
                "email" : "\(email)",
                "verification_code" : pin
            ] as [String: Any]
            urlString = "\(Constants().kBaseURL1)/verify_email_code"
        }
        
        // Make API call
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            // Parse response
            let json = try? JSONSerialization.jsonObject(with: response, options: .mutableContainers) as? [String: Any]
            
            let status = json?["status"] as? Bool
            let message = json?["message"] as? String
            let newUser = json?["new_user"] as? Int
            
            if status == true {
                if let messageLower = message?.lowercased(),
                   messageLower.contains("already") || messageLower.contains("exist") {
                    self.showToast(message: message ?? "Email already exists with another account.", font: UIFont.systemFont(ofSize: 14))
                    return
                }
                
                // Handle delete account verification flow
                guard self.comingFromDeleteAccount == false else {
                    // Navigate to delete account confirmation screen
                    let storyboard = UIStoryboard(name: "MainTabBar", bundle: .main)
                    if let vc = storyboard.instantiateViewController(withIdentifier: "DeleteAccountConfirmationVC") as? DeleteAccountConfirmationVC {
                        self.navigationController?.pushViewController(vc, animated: true)
                    }
                    return
                }
                
                guard self.comingFromResetPassword == false else {
                    let accessToken = json?["access_token"] as? String ?? ""
                    if let vc = self.storyboard?.instantiateViewController(withIdentifier: "ConfirmPasswordVC") as? ConfirmPasswordVC {
                        vc.accessToken = accessToken
                        self.navigationController?.pushViewController(vc, animated: true)
                    }
                    return
                }
                
                // Handle successful response
                self.saveUserProfile(json: json)
                
                // Check if user is new
                if newUser == 1 {
                    let storyBoard = UIStoryboard.init(name: "MainTabBar", bundle: .main)
                    if let vc = storyBoard.instantiateViewController(withIdentifier: "EditProfileVC") as? EditProfileVC {
                        vc.delegate = self
                        self.navigationController?.pushViewController(vc, animated: true)
                    }
                } else {
                    self.navigateToMainScreen()
                }
                UserDefaults.standard.set(true, forKey: Constants().kIsLoggedIn)
                
                // Notify AppDelegate to setup OneSignal
                NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
            } else {
                // Handle failure response
                UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
                self.showToast(message: message ?? "Invalid OTP", font: UIFont.systemFont(ofSize: 14))
            }
        }
    }
    
    // Helper function to save user profile
    private func saveUserProfile(json: [String: Any]?) {
        if let userProfileArray = json?["user_profile"] as? [[String: Any]], let dic = userProfileArray.first {
            UserDefaults.standard.set(dic["id"] as? Int ?? 0, forKey: Constants().kUserID)
            UserDefaults.standard.set(dic["username"] as? String ?? "", forKey: Constants().kUserName)
            UserDefaults.standard.set(dic["email"] as? String ?? "", forKey: Constants().kEmail)
            UserDefaults.standard.set(dic["gender"] as? String ?? "", forKey: Constants().kGender)
            UserDefaults.standard.set(dic["password"] as? String ?? "", forKey: Constants().kPassword)
            UserDefaults.standard.set(dic["first_name"] as? String ?? "", forKey: Constants().kFirstName)
            UserDefaults.standard.set(dic["last_name"] as? String ?? "", forKey: Constants().kLastName)
            UserDefaults.standard.set(dic["age"] as? Int ?? 0, forKey: Constants().kAge)
            UserDefaults.standard.set(dic["phone"] as? Int ?? 0, forKey: Constants().kPhone)
            UserDefaults.standard.set(dic["channel_name"] as? String ?? "", forKey: Constants().kChannelName)
            UserDefaults.standard.set(dic["avatar"] as? String ?? "", forKey: Constants().kAvatar)
            UserDefaults.standard.set(dic["cover"] as? String ?? "", forKey: Constants().kCover)
            UserDefaults.standard.set(dic["likes"] as? Int ?? 0, forKey: Constants().kLikes)
            UserDefaults.standard.set(dic["dislikes"] as? Int ?? 0, forKey: Constants().kDislikes)
            UserDefaults.standard.set(dic["followers"] as? Int ?? 0, forKey: Constants().kFollowers)
            UserDefaults.standard.set(dic["views"] as? Int ?? 0, forKey: Constants().kViews)
            UserDefaults.standard.set(json?["access_token"] as? String ?? "", forKey: Constants().kAccessToken)
            UserDefaults.standard.synchronize()
        }
    }
    
    func setAggrementAttributedString() {
        
        let attributedString = NSMutableAttributedString(string: "By continuing, you agree to our Terms of Service and acknowledge that you have read our Privacy Policy.")
        
        // Set the link attributes
        attributedString.addAttribute(.link, value: "https://portallapp.com/pages/terms-of-use", range: NSRange(location: 31, length: 17))
        attributedString.addAttribute(.link, value: "https://portallapp.com/pages/portall-customer-privacy-notice", range: NSRange(location: 87, length: 15))
        
        // Set the text color and font attributes for the entire string
        let textColor = UIColor.lightGray
        let fontSize: CGFloat = 14
        let font = UIFont.systemFont(ofSize: fontSize, weight: .regular)
        attributedString.addAttribute(.foregroundColor, value: textColor, range: NSRange(location: 0, length: attributedString.length))
        attributedString.addAttribute(.font, value: font, range: NSRange(location: 0, length: attributedString.length))
        agreementTextField.attributedText = attributedString
        
        // Set the specific text color for "Terms of Service" and "Privacy Policy"
        let highlightColor = UIColor.white
        attributedString.addAttribute(.strokeColor, value: highlightColor, range: NSRange(location: 31, length: 17))
        attributedString.addAttribute(.foregroundColor, value: highlightColor, range: NSRange(location: 87, length: 15))
        
        // Set the text alignment to center
        agreementTextField.textAlignment = .center
        phoneNobtn.titleLabel?.text = phn
    }
}
