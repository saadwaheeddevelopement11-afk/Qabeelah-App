//
//  ChangePasswordVC.swift
//  Qabeela
//
//  Created by macbook pro on 17/01/2025.
//

import UIKit
import Alamofire

class ChangePasswordVC: UIViewController {
    
    @IBOutlet weak var passwordLbl: UILabel!
    @IBOutlet weak var passwordTextField: FloatingLabelTextField!
    @IBOutlet weak var confirmPasswordLbl: UILabel!
    @IBOutlet weak var confirmPasswordTextField: FloatingLabelTextField!
    @IBOutlet weak var showPasswordButton: UIButton!
    @IBOutlet weak var showConfirmPasswordButton: UIButton!
    @IBOutlet weak var passwordEyeImage: UIImageView!
    @IBOutlet weak var confirmPasswordEyeImage: UIImageView!
    
    // Track where this VC was pushed from
    var comingFromEditProfile = false
    var comingFromSignUp = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        passwordTextField.delegate = self
        confirmPasswordTextField.delegate = self
        
        // Show "Done" on keyboard and dismiss on Done tap so Confirm button stays accessible
        passwordTextField.returnKeyType = .done
        confirmPasswordTextField.returnKeyType = .done
        
        // Set the floating labels
        passwordTextField.floatingLabel = passwordLbl
        confirmPasswordTextField.floatingLabel = confirmPasswordLbl
        
        passwordTextField.isSecureTextEntry = true
        confirmPasswordTextField.isSecureTextEntry = true
        
        // Setup keyboard dismissal on tap
        setupKeyboardDismissal()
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
                print(response.message) //"Password reset was successful.")
                //Success: Show the success message in a toast
                showToast(message: response.message)
                
                // Wait for 2 seconds before popping the view controller
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    self.popToCorrectViewController()
                }
            } else {
                print("Password reset failed: \(response.message)")
                self.showToast(message: response.message)
            }
        } catch {
            print("Error parsing response: \(error.localizedDescription)")
            self.showToast(message: error.localizedDescription)
        }
    }
    
    // Example for parsing user profile
    func parseUserProfile(_ data: [String: Any]) -> String {
        // Parse user profile (this is just a basic example)
        let firstName = data["first_name"] as? String ?? "No First Name"
        let lastName = data["last_name"] as? String ?? "No Last Name"
        return "\(firstName) \(lastName)"
    }
    
    func getConstomHeaderContentwithFormURLEncoded() -> HTTPHeaders {
        
        let accessToken = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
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
    
    // MARK: - Navigation Helper
    private func popToCorrectViewController() {
        if comingFromEditProfile {
            // Pop back to EditProfileVC
            if let editProfileVC = self.navigationController?.viewControllers.first(where: { $0 is EditProfileVC }) {
                self.navigationController?.popToViewController(editProfileVC, animated: true)
            } else {
                print("EditProfileVC not found in the navigation stack. Popping normally.")
                self.navigationController?.popViewController(animated: true)
            }
        } else {
            // Pop back to SignUpViewController
            if let signUpVC = self.navigationController?.viewControllers.first(where: { $0 is SignUpViewController }) {
                self.navigationController?.popToViewController(signUpVC, animated: true)
            } else {
                print("SignUpViewController not found in the navigation stack. Popping normally.")
                self.navigationController?.popViewController(animated: true)
            }
        }
    }
}

extension ChangePasswordVC: UITextFieldDelegate {
    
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
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        // Dismiss keyboard when user taps Done so the Confirm button is visible
        view.endEditing(true)
        return true
    }
}
