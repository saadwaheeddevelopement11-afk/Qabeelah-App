//
//  EmailVerificationVC.swift
//  Qabeela
//
//  Created by macbook pro on 14/11/2024.
//

import UIKit

protocol EmailVerificationDelegate: NSObject {
    
    func didVerifyEmail()
}

class EmailVerificationVC: QabeelaBaseViewController {
    
    @IBOutlet weak var emaiTextField: FloatingLabelTextField!
    @IBOutlet weak var otpCodeTextField: FloatingLabelTextField!
    @IBOutlet weak var emailLbl: UILabel!
    @IBOutlet weak var otpCodeLbl: UILabel!
    
    var emailVerifyDelegate: EmailVerificationDelegate?

    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        
        emaiTextField.delegate = self
        otpCodeTextField.delegate = self
        
        // Set the floating labels
        emaiTextField.floatingLabel = emailLbl
        otpCodeTextField.floatingLabel = otpCodeLbl
        
        // Add text change listener to enable/disable confirm button
        emaiTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        otpCodeTextField.addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }

    // MARK: - Actions
    @IBAction func getOtp(_ sender: UIButton) {
        guard let email = emaiTextField.text, !email.isEmpty else {
            showToast(message: "Please enter an email address.")
            return
        }
        
        if isValidEmail(email) {
            verifyEmail(email: email)
        } else {
            showToast(message: "Please enter a valid email address.")
        }
    }
    
    @IBAction func confirmBtn(_ sender: UIButton) {
        guard let email = emaiTextField.text, !email.isEmpty else {
            showToast(message: "Please enter an email address.")
            return
        }
        
        guard let code = otpCodeTextField.text, !code.isEmpty else {
            showToast(message: "Please enter the OTP code.")
            return
        }
        
        if isValidEmail(email) {
            verifyEmailCode(email: email, code: code)
        } else {
            showToast(message: "Please enter a valid email address.")
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }

    // MARK: - API Calls
    
    func verifyEmail(email: String) {
        
        Loader.shared.showLoader(on: self.view)
        let params = ["email": email]
        getAPIResponse(api: .verifyEmail, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent(), withSlashApi: false) { response in
            print(response)
            Loader.shared.hideLoader()
            self.handleAPIResponse(responseData: response, apiType: "email")
        }
    }
    
    func verifyEmailCode(email: String, code: String) {
        
        Loader.shared.showLoader(on: self.view)
        let params = [
            "email": email,
            "verification_code": code
        ]
        getAPIResponse(api: .verifyEmailCode, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent(), withSlashApi: false) { response in
            print(response)
            Loader.shared.hideLoader()
            self.handleAPIResponse(responseData: response, apiType: "code")
        }
    }

    // MARK: - API Response Handling
    func handleAPIResponse(responseData: Data, apiType: String) {
        do {
            if let jsonResponse = try JSONSerialization.jsonObject(with: responseData, options: []) as? [String: Any] {
                if let status = jsonResponse["status"] as? Bool {
                    
                    let message = jsonResponse["message"] as? String ?? "An unknown error occurred."
                    showToast(message: message)
                    
                    if status {
                        // Perform any additional actions on success if needed
                        
                        self.emailVerifyDelegate?.didVerifyEmail()
                        if apiType == "code" {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                self.navigationController?.popViewController(animated: true)
                            }
                        }
                    } else {
                        // You can add additional logging or UI changes on failure
                    }
                    
                } else {
                    if let detail = jsonResponse["message"] as? String {
                        showToast(message: detail)
                    } else {
                        showToast(message: "Unexpected response format. Please try again.")
                    }
                }
            }
        } catch {
            showToast(message: "Something went wrong, Please try again.")
            print("Parsing error: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Helper Methods
    @objc func textFieldDidChange() {
        // You can add any additional real-time validation here if needed
    }
    
    // Email validation check
    func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
}

extension EmailVerificationVC: UITextFieldDelegate {
    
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

extension EmailVerificationVC: UIGestureRecognizerDelegate {
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}
