//
//  SignUpViewController.swift
//  Qabeela
//
//  Created by macbook pro on 10/01/2025.
//

import UIKit
import Alamofire
import GoogleSignIn
import AuthenticationServices
import FirebaseAuth
import FirebaseCore

class SignUpViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var userNameOrEmailLbl: UILabel!
    @IBOutlet weak var userNameOrEmailTextField: FloatingLabelTextField!
    @IBOutlet weak var passwordLbl: UILabel!
    @IBOutlet weak var passwordTextField: FloatingLabelTextField!
    @IBOutlet weak var signInTitleLabel: UILabel!
    @IBOutlet weak var passwordEyeImage: UIImageView!
    
    @IBOutlet weak var googleSignInBtn: GIDSignInButton!
    @IBOutlet weak var appleSignInView: UIView!

    override func viewDidLoad() {
        super.viewDidLoad()

        userNameOrEmailTextField.delegate = self
        passwordTextField.delegate = self
        
        // Set the floating labels
        userNameOrEmailTextField.floatingLabel = userNameOrEmailLbl
        passwordTextField.floatingLabel = passwordLbl
        
        passwordTextField.isSecureTextEntry = true
        
//        googleSignInBtn.backgroundColor = .clear
        setupAppleSignInButton()
        googleSignInBtn.style = .wide
        googleSignInBtn.colorScheme = .dark
        googleSignInBtn.layer.cornerRadius = 10
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    func getOTPFromServer(username: String, password: String) {
        
        Loader.shared.showLoader(on: self.view)
        let params = [
            "username": username,
            "password": password
        ]  as [String: Any]
        
        getAPIResponse(api: .loginWithPassword, querUrl: nil, parameter: params, urlEncoding: .default, jsonEncoding: nil, method: .post, header: getHeaderContentwithFormURLEncoded()) { response in
            Loader.shared.hideLoader()
            do {
                // Decode the JSON data into a dictionary
                if let jsonResponse = try JSONSerialization.jsonObject(with: response, options: []) as? [String: Any] {
                    
                    if let statusCode = jsonResponse["status_code"] as? Int,
                       let status = jsonResponse["status"] as? Bool,
                       let message = jsonResponse["message"] as? String {
                        
                        if statusCode == 200 {
                            if status {
                                self.showToast(message: "Success: \(message)")
                                // Handle successful response
                                self.saveUserProfile(json: jsonResponse)
                                
                                // Check if user is new
                                //                                if newUser == 1 {
                                //                                    if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditProfileVC") as? EditProfileVC {
                                //                                        vc.delegate = self
                                //                                        self.navigationController?.pushViewController(vc, animated: true)
                                //                                        self.present(vc, animated: true)
                                //                                    }
                                //                                } else {
                                self.navigateToMainScreen()
                                //                                }
                                UserDefaults.standard.set(true, forKey: Constants().kIsLoggedIn)
                                
                                // Notify AppDelegate to setup OneSignal
                                NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
                            } else {
                                self.showToast(message: "Error: \(message)")
                            }
                        } else {
                            self.showToast(message: "Unexpected error occurred. Status Code: \(statusCode)")
                        }
                    } else {
                        self.showToast(message: "Invalid server response. Please try again.")
                    }
                    
                } else {
                    self.showToast(message: "Failed to parse server response.")
                }
                
            } catch {
                self.showToast(message: "Error decoding response: \(error.localizedDescription)")
                self.handleDecodingError(error)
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
    
    /// Validates if the input is a valid Pakistani phone number or email
    private func isValidPhoneOrEmail(_ text: String) -> Bool {
        // Email validation
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        
        // Pakistani phone number validation
        // Should start with 92 or 0, followed by 10 digits
        let pakistaniPhoneRegex = "^(92|0)[0-9]{10}$"
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", pakistaniPhoneRegex)
        
        return emailPredicate.evaluate(with: text) || phonePredicate.evaluate(with: text)
    }
    
    @IBAction func signInBtn(_ sender: UIButton) {
        
        self.view.endEditing(true)
        
        print("Sign In Tapped")
        guard let userNameOrEmail = userNameOrEmailTextField.text, !userNameOrEmail.isEmpty else {
            self.showToast(message: "Phone number or Email cannot be empty")
            return
        }
        
        guard let password = passwordTextField.text, !password.isEmpty else {
            self.showToast(message: "Password cannot be empty")
            return
        }
        
        // Validate phone number or email
        guard isValidPhoneOrEmail(userNameOrEmail) else {
            self.showToast(message: "Please enter a valid phone number or email")
            return
        }
        
        // Validate password
        guard passwordTextField.text?.count ?? 0 >= 4 else {
            self.showToast(message: "Password must be at least 4 characters long")
            return
        }
        
        getOTPFromServer(username: userNameOrEmail, password: password)
    }
    
    @IBAction func forgetPassword(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "LoginVC") as? LoginVC {
            vc.commingFromForgotPassword = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func showPasswordTapped(_ sender: UIButton) {
        passwordTextField.isSecureTextEntry.toggle()
        let image = passwordTextField.isSecureTextEntry ? UIImage(systemName: "eye.fill") : UIImage(systemName: "eye.slash.fill")
        passwordEyeImage.image = image
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    //MARK: - SignIn with Google Implementation
    @IBAction func handleGoogleSignIn(_ sender: GIDSignInButton) {
        guard let clientID = FirebaseApp.app()?.options.clientID else { return }
        
        // Create Google Sign-In configuration object
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        // Start the sign-in flow
        GIDSignIn.sharedInstance.signIn(withPresenting: self) { [weak self] result, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Google Sign-In failed with error: \(error.localizedDescription)")
                return
            }
            
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                print("Failed to retrieve user or ID token")
                return
            }
            
            let email = user.profile?.email ?? ""
//            let accessToken = user.accessToken.tokenString
            
            // Call your API to register the user
            self.preceedSignInWithGoogle(email: email, accessTokenKey: idToken)
        }
    }
    
    func preceedSignInWithGoogle(email: String, accessTokenKey: String) {
        
        Loader.shared.showLoader(on: self.view)
        print("idToken: \(accessTokenKey)")
        let urlString = Constants().kBaseURL + "/signin_via_google?ios=1&token_google=\(accessTokenKey)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContentWithoutToken()) { response in
            Loader.shared.hideLoader()
            // Parse response
            let json = try? JSONSerialization.jsonObject(with: response, options: .mutableContainers) as? [String: Any]
            
            let status = json?["status"] as? Bool
            let message = json?["message"] as? String
            let newUser = json?["new_user"] as? Int
            
            if status == true {
                // Handle successful response
                self.saveUserProfile(json: json)
                self.navigateToMainScreen()
                UserDefaults.standard.set(true, forKey: Constants().kIsLoggedIn)
            } else {
                // Handle failure response
                UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
                self.showToast(message: message ?? "Failed to Login, try again", font: UIFont.systemFont(ofSize: 14))
            }
        }
    }
    
    //MARK: - Sign In with Apple Implementation
    func setupAppleSignInButton() {
        let appleSignInButton = ASAuthorizationAppleIDButton(type: .signIn, style: .white)
        appleSignInButton.addTarget(self, action: #selector(handleAppleSignIn), for: .touchUpInside)
        appleSignInButton.translatesAutoresizingMaskIntoConstraints = false
        appleSignInView.addSubview(appleSignInButton)

        NSLayoutConstraint.activate([
            appleSignInButton.centerXAnchor.constraint(equalTo: appleSignInView.centerXAnchor),
            appleSignInButton.centerYAnchor.constraint(equalTo: appleSignInView.centerYAnchor),
            appleSignInButton.widthAnchor.constraint(equalToConstant: self.view.bounds.width - 58),
            appleSignInButton.heightAnchor.constraint(equalToConstant: 40)
        ])
    }
    
    @objc func handleAppleSignIn() {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email] // Request user's name and email

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
    
    func preceedSignInWithApple(email: String, accessTokenKey: String) {
        
        Loader.shared.showLoader(on: self.view)
        print("idToken: \(accessTokenKey)")
        let urlString = Constants().kBaseURL + "/signin_via_apple?email=\(email)&token_apple=\(accessTokenKey)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContentWithoutToken()) { response in
            Loader.shared.hideLoader()
            // Parse response
            let json = try? JSONSerialization.jsonObject(with: response, options: .mutableContainers) as? [String: Any]
            
            let status = json?["status"] as? Bool
            let message = json?["message"] as? String
            let newUser = json?["new_user"] as? Int
            
            if status == true {
                // Handle successful response
                self.saveUserProfile(json: json)
                self.navigateToMainScreen()
                UserDefaults.standard.set(true, forKey: Constants().kIsLoggedIn)
                
                // Notify AppDelegate to setup OneSignal
                NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
            } else {
                // Handle failure response
                UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
                self.showToast(message: message ?? "Failed to Login, try again", font: UIFont.systemFont(ofSize: 14))
            }
        }
    }
}

extension SignUpViewController: UITextFieldDelegate {
    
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

extension SignUpViewController: ASAuthorizationControllerDelegate {
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
            // Get user details
            let userIdentifier = appleIDCredential.user
//            let fullName = appleIDCredential.fullName
            let email = appleIDCredential.email

            // Get the authorization code and identity token
            if let identityToken = appleIDCredential.identityToken,
               let authCode = appleIDCredential.authorizationCode {
                let tokenString = String(data: identityToken, encoding: .utf8)
                let authCodeString = String(data: authCode, encoding: .utf8)

                print("User Identifier: \(userIdentifier)")
                print("Identity Token: \(tokenString ?? "")")
                print("Authorization Code: \(authCodeString ?? "")")

                // Send the identity token and authorization code to your backend
                self.preceedSignInWithApple(email: email ?? "", accessTokenKey: tokenString ?? "")
            }
        }
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        print("Sign in with Apple failed: \(error.localizedDescription)")
    }
}

extension SignUpViewController: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return self.view.window!
    }
}
