//
//  ConfirmPasswordVC.swift
//  Qabeela
//
//  Created by macbook pro on 14/01/2025.
//

import UIKit
import Alamofire

class ConfirmPasswordVC: QabeelaBaseViewController {
    
    @IBOutlet weak var passwordLbl: UILabel!
    @IBOutlet weak var passwordTextField: FloatingLabelTextField!
    @IBOutlet weak var confirmPasswordLbl: UILabel!
    @IBOutlet weak var confirmPasswordTextField: FloatingLabelTextField!
    @IBOutlet weak var showPasswordButton: UIButton!
    @IBOutlet weak var showConfirmPasswordButton: UIButton!
    @IBOutlet weak var passwordEyeImage: UIImageView!
    @IBOutlet weak var confirmPasswordEyeImage: UIImageView!
    
    var accessToken = ""
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        passwordTextField.delegate = self
        confirmPasswordTextField.delegate = self
        
        // Set the floating labels
        passwordTextField.floatingLabel = passwordLbl
        confirmPasswordTextField.floatingLabel = confirmPasswordLbl
        
        passwordTextField.isSecureTextEntry = true
        confirmPasswordTextField.isSecureTextEntry = true
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    // MARK: - Actions
    @IBAction func resetPasswordBtn(_ sender: UIButton) {
        guard let newPassword = passwordTextField.text, !newPassword.isEmpty else {
            showToast(message: "Password cannot be empty.")
            return
        }
        
        guard let confirmPassword = confirmPasswordTextField.text, !confirmPassword.isEmpty else {
            showToast(message: "Confirm Password cannot be empty.")
            return
        }
        
        guard newPassword.count >= 4 else {
            showToast(message: "Password must be at least 4 characters long.")
            return
        }
        
        guard newPassword == confirmPassword else {
            showToast(message: "Password and Confirm Password do not match.")
            return
        }
        
        // API call
        let param = [
            "new_password": newPassword
        ] as [String: Any]
        
        getAPIResponse(api: .resetPassword, querUrl: nil, parameter: param, urlEncoding: .default, jsonEncoding: nil, method: .post, header: getConstomHeaderContentwithFormURLEncoded()) { response in
            print("Response: \(response)")
            self.parseBasicPasswordResetResponse(responseData: response)
        }
    }
    
    func parseBasicPasswordResetResponse(responseData: Data) {
        do {
            // Decode only the fields we care about
            let decoder = JSONDecoder()
            let response = try decoder.decode(PasswordResetResponse.self, from: responseData)
            
            // Print or use the extracted fields
            print("Status: \(response.status)")
            print("Status Code: \(response.statusCode)")
            print("Message: \(response.message)")
            
            // Handle logic based on the response
            if response.status {
                print("Password reset was successful.")
                // Success: Show the success message in a toast
                showToast(message: response.message)
                
                // Wait for 2 seconds before popping the view controller
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    if let signUpVC = self.navigationController?.viewControllers.first(where: { $0 is SignUpViewController }) {
                        self.navigationController?.popToViewController(signUpVC, animated: true)
                    } else {
                        print("SignUpViewController not found in the navigation stack.")
                    }
                }
            } else {
                print("Password reset failed: \(response.message)")
                self.showToast(message: response.message)
            }
        } catch {
            print("Error parsing response: \(error.localizedDescription)")
            self.showToast(message: error.localizedDescription)
            handleDecodingError(error)
        }
    }

    
//    func handlePasswordResetResponse(responseData: Data) {
//        do {
//            let decoder = JSONDecoder()
//            let response = try decoder.decode(ResetPasswordResponse.self, from: responseData)
//            
//            if response.status {
//                // Success: Show the success message in a toast
//                showToast(message: response.message)
//                
//                // Parse user profile if available
//                if let userProfileArray = response.userProfile as? [[String: Any]], let userProfileData = userProfileArray.first {
//                    let userProfile = parseUserProfile(userProfileData)
//                    // Update user profile UI or save in the app (e.g., saving avatar, phone, etc.)
//                    print("User Profile: \(userProfile)")
//                }
//                
//                // Wait for 2 seconds before popping the view controller
//                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
//                    self.navigationController?.popViewController(animated: true)
//                }
//            } else {
//                // Failure: Show the failure message in a toast
//                showToast(message: response.message)
//            }
//        } catch {
//            print("Error parsing response: \(error.localizedDescription)")
//        }
//    }
    
    // Example for parsing user profile
    func parseUserProfile(_ data: [String: Any]) -> String {
        // Parse user profile (this is just a basic example)
        let firstName = data["first_name"] as? String ?? "No First Name"
        let lastName = data["last_name"] as? String ?? "No Last Name"
        return "\(firstName) \(lastName)"
    }
    
    func getConstomHeaderContentwithFormURLEncoded() -> HTTPHeaders {
        let headers: HTTPHeaders = [.authorization(bearerToken: accessToken), .contentType("application/x-www-form-urlencoded"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    @IBAction func showPasswordTapped(_ sender: UIButton) {
        passwordTextField.isSecureTextEntry.toggle()
        let image = passwordTextField.isSecureTextEntry ? UIImage(systemName: "eye.fill") : UIImage(systemName: "eye.slash.fill")
        passwordEyeImage.image = image
    }
    
    @IBAction func showConfirmPasswordTapped(_ sender: UIButton) {
        confirmPasswordTextField.isSecureTextEntry.toggle()
        let image = confirmPasswordTextField.isSecureTextEntry ? UIImage(systemName: "eye.fill") : UIImage(systemName: "eye.slash.fill")
        confirmPasswordEyeImage.image = image
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension ConfirmPasswordVC: UITextFieldDelegate {
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        guard let floatingLabelTextField = textField as? FloatingLabelTextField else { return }
        if textField.text == "" {
            floatingLabelTextField.animateFloatingLabel(up: true)
        }
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        guard let floatingLabelTextField = textField as? FloatingLabelTextField else { return }
        if textField.text == "" {
            floatingLabelTextField.animateFloatingLabel(up: false)
        }
    }
}

//// Model for UserProfile
//struct ResetUserProfile: Codable {
//    let id: Int
//    let views: String?
//    let followers: Int
//    let phone: String
//    let age: Int
//    let isPassword: Int
//    let likes: Int
//    let channelName: String?
//    let avatar: String
//    let firstName: String
//    let cover: String
//    let username: String
//    let lastName: String
//    let email: String
//    let gender: String
//    let dislikes: Int
//    
//    enum CodingKeys: String, CodingKey {
//        case id, views, followers, phone, age, likes, avatar, cover, username, dislikes
//        case isPassword = "is_password"
//        case channelName = "channel_name"
//        case firstName = "first_name"
//        case lastName = "last_name"
//        case email, gender
//    }
//}
//
//// Model for the Password Reset Response
//struct ResetPasswordResponse: Codable {
//    let status: Int
//    let message: String
//    let statusCode: Int
//    let userProfile: [ResetUserProfile]
//
//    enum CodingKeys: String, CodingKey {
//        case status, message
//        case statusCode = "status_code"
//        case userProfile = "user_profile"
//    }
//}

struct PasswordResetResponse: Codable {
    let status: Bool
    let statusCode: Int
    let message: String

    enum CodingKeys: String, CodingKey {
        case status
        case statusCode = "status_code"
        case message
    }
}


// MARK: - Welcome
//struct ResetPasswordResponse: Codable {
//    let status: Bool
//    let message: String
//    let statusCode: Int
//    let userProfile: [ResetUserProfile]
//
//    enum CodingKeys: String, CodingKey {
//        case status, message
//        case statusCode = "status_code"
//        case userProfile = "user_profile"
//    }
//}

// MARK: - UserProfile
//struct ResetUserProfile: Codable {
//    let id, views, followers, phone: Int
//    let age: String
//    let isPassword, likes: Int
//    let channelName: String
//    let avatar: String
//    let firstName: String
//    let cover: String
//    let username, lastName, email, gender: String
//    let dislikes: Int
//
//    enum CodingKeys: String, CodingKey {
//        case id, views, followers, phone, age
//        case isPassword = "is_password"
//        case likes
//        case channelName = "channel_name"
//        case avatar
//        case firstName = "first_name"
//        case cover, username
//        case lastName = "last_name"
//        case email, gender, dislikes
//    }
//}
