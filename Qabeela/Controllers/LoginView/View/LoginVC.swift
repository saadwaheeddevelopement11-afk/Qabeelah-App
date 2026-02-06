//
//  LoginVC.swift
//  Qabeela
//
//  Created by macbook pro on 05/06/2024.
//

import UIKit
import GoogleSignIn
import FirebaseAuth
import FirebaseCore
import AuthenticationServices

class LoginVC: QabeelaBaseViewController {
    
    @IBOutlet weak var userNameTextField: FloatingLabelTextField!
    @IBOutlet weak var agreementTextField: UITextView!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var googleSignInBtn: GIDSignInButton!
    @IBOutlet weak var appleSignInView: UIView!
    
    var commingFromForgotPassword = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        
        self.navigationController?.navigationBar.isHidden = true
        userNameTextField.delegate = self
        
        // Set the floating labels
        userNameTextField.floatingLabel = userNameLbl
        
        setupAggrementTextView()
        
        googleSignInBtn.backgroundColor = .clear
        setupAppleSignInButton()
        googleSignInBtn.style = .standard
        googleSignInBtn.colorScheme = .dark
        googleSignInBtn.layer.cornerRadius = 10
        
        // Setup keyboard dismissal on tap
        setupKeyboardDismissal()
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
        attributedString.addAttribute(.foregroundColor, value: UIColor.white, range: NSRange(location: 48, length: 19))

        // Set the text color of "Privacy Policy" to green
        attributedString.addAttribute(.foregroundColor, value: UIColor.white.cgColor, range: NSRange(location: 100, length: 15))
        
        agreementTextField.attributedText = attributedString
        
        // Set the text alignment to center
        agreementTextField.textAlignment = .center
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func submitBtn(_ sender: UIButton) {
        self.handleBtnGetOTP()
    }

    func handleBtnGetOTP() {
        self.view.endEditing(true)
        let input = userNameTextField.text ?? ""
        let validationType = validateSignup(input: input)
        
        switch validationType {
        case "phone":
            let formattedPhoneNumber = getFormattedPhoneNumber(phn: input)
            print("Proceeding with phone number: \(formattedPhoneNumber)")
            getOTPFromServer(phone: formattedPhoneNumber)

        case "email":
            print("Proceeding with email: \(input)")
            getOTPFromServer(email: input)

        default:
            showToast(message: validationType, font: UIFont.systemFont(ofSize: 14))
        }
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
                
                // Notify AppDelegate to setup OneSignal
                NotificationCenter.default.post(name: NSNotification.Name("UserDidLogin"), object: nil)
            } else {
                // Handle failure response
                UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
                self.showToast(message: message ?? "Failed to Login, try again", font: UIFont.systemFont(ofSize: 14))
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
            } else {
                // Handle failure response
                UserDefaults.standard.set(false, forKey: Constants().kIsLoggedIn)
                self.showToast(message: message ?? "Failed to Login, try again", font: UIFont.systemFont(ofSize: 14))
            }
        }
    }
    
    //MARK: IBAction Method
    @IBAction func txtPhoneNumberChanged(_ sender: UITextField) {
        userNameTextField.text = format(with: "XXXXXXXXXXX", text: userNameTextField.text ?? "")
    }
    
    func getOTPFromServer(phone: String? = nil, email: String? = nil) {
        
        Loader.shared.showLoader(on: self.view)
        if let phone = phone {
            print("Sending OTP to phone number: \(phone)")
            // Implement API request for phone login here
            let phn = getFormattedPhoneNumber(phn: userNameTextField.text ?? "")
            let urlString = Constants().kBaseURL1 + "/api/login?phone=\(phn)"
            getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
                Loader.shared.hideLoader()
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "OTPViewController") as? OTPViewController {
                    vc.phn = self.userNameTextField.text ?? ""
                    vc.email = ""
                    vc.isLoggedInWithPhone = true
                    vc.comingFromResetPassword = self.commingFromForgotPassword
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            }
        } else if let email = email {
            print("Sending OTP to email: \(email)")
            // Implement API request for email login here
            let param = [
                "email" : "\(email)"
            ]
            let urlString = Constants().kBaseURL1 + "/email_verification"
            getApiResponseWithString(api: urlString, querUrl: nil, parameter: param, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
                Loader.shared.hideLoader()
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "OTPViewController") as? OTPViewController {
                    vc.phn = ""
                    vc.email = self.userNameTextField.text ?? ""
                    vc.isLoggedInWithPhone = false
                    vc.comingFromResetPassword = self.commingFromForgotPassword
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            }
        }
    }
}

extension LoginVC: UITextFieldDelegate {
    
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

extension LoginVC: ASAuthorizationControllerDelegate {
    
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

extension LoginVC: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return self.view.window!
    }
}

extension UIViewController {
    func getFormattedPhoneNumber(phn: String) -> String {
        let v1 = phn.replacingOccurrences(of: "-", with: "")
        if v1.hasPrefix("92") {
            return v1 // Return as is if it already starts with "92"
        } else if v1.hasPrefix("0") {
            let v2 = v1.dropFirst()
            return "92" + v2
        }
        return "92" + v1
    }
}
