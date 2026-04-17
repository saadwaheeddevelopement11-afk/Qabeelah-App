//
//  UIViewController + Alamofire.swift
//  Qabeela
//
//  Created by macbook pro on 04/07/2024.
//

import UIKit
import Alamofire

extension UIViewController {
    
    func getHeaderContent() -> HTTPHeaders {
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""  
        let headers: HTTPHeaders = [.authorization(bearerToken: token), .contentType("application/json"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    func getHeaderContentWithoutToken() -> HTTPHeaders {
        let headers: HTTPHeaders = [.contentType("application/json"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    func getHeaderContentwithFormURLEncoded() -> HTTPHeaders {
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [.authorization(bearerToken: token), .contentType("application/x-www-form-urlencoded"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    private func getAPIUrl(api: API_Helper, querUrl: String?, playBaseUrl: Bool, withSlashApi: Bool) -> String {
        
        var url = ""
        if playBaseUrl {
            url = API_Helper.playBaseUrl.rawValue + api.rawValue
        } else  {
            if withSlashApi {
                url = API_Helper.baseUrl.rawValue + api.rawValue
            } else {
                url = API_Helper.baseUrlWithoutSlashApi.rawValue + api.rawValue
            }
        }
        
        if querUrl != nil {
            url = String(format: "%@?%@", url, querUrl ?? "")
        }
        return url
    }
    
    func getAPIResponse(api: API_Helper, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: HTTPMethod, header: HTTPHeaders?, progressString:String = "Loading...", showloading: Bool = true, playBaseUrl: Bool = false, withSlashApi: Bool = true, completion:@escaping (((Data) -> Void))) {
        let url = getAPIUrl(api: api, querUrl: querUrl, playBaseUrl: playBaseUrl, withSlashApi: withSlashApi)
        if showloading {
            //IdeationProgress.shared.showProgress(with: progressString)
        }
        AF.request(url, method: method, parameters: parameter, encoding: urlEncoding == nil ? jsonEncoding ?? JSONEncoding.default : urlEncoding ?? URLEncoding.default, headers: header).responseJSON(completionHandler: { response in
            switch response.result {
            case .success(let JSON):
                //IdeationProgress.shared.hideProgress()
                let dic = JSON as? [String: Any] ?? [String: Any]()
                let status = dic["status"] as? String ?? "success"
                let msg = dic["message"] as? String ?? ""
                
                print(url)
                print(dic)
                
                if let statusCode = response.response?.statusCode {
                    
                    if statusCode == 500 {
                        // Handle 500 error, show appropriate alert
                        print("Internal Server Error. Please try again later.")
                        Loader.shared.hideLoader()
                        self.showToast(message: "Internal Server Error. Please try again later.")
                        return
                    }
                    if statusCode == 403 {
                        Loader.shared.hideLoader()
                        self.handleSessionExpired()
                        return
                    }
                    if statusCode == 401 {
                        //self.push(viewController: SignupViewController.self, storyboard: .Signup)
                        Loader.shared.hideLoader()
                        self.showToast(message: "Login Session Expired")
                        return
                    }
                }
                
                if status == "success" {
                    completion(response.data ?? Data())
                }
                else {
                    print(msg)
                    self.showToast(message: msg)
                }
                
            case .failure(let error):
                Loader.shared.hideLoader()
                if let afError = error as? AFError {
                    // Handle Alamofire errors
                    switch afError {
                    case .sessionTaskFailed(let error):
                        if let nsError = error as NSError? {
                            if nsError.domain == NSURLErrorDomain {
                                switch nsError.code {
                                case NSURLErrorNotConnectedToInternet:
                                    print("The Internet connection appears to be offline.")
                                    self.showToast(message: "The Internet connection appears to be offline.", font: UIFont.systemFont(ofSize: 14))
                                case NSURLErrorTimedOut:
                                    print("The request timed out. Please try again later.")
                                    self.showToast(message: "The request timed out. Please try again later.", font: UIFont.systemFont(ofSize: 14))
                                default:
                                    print("Error: \(error.localizedDescription)")
                                    self.showToast(message: "Error: \(error.localizedDescription)", font: UIFont.systemFont(ofSize: 14))
                                }
                            } else {
                                // Handle other types of errors, such as HTTP status codes
                                if let statusCode = response.response?.statusCode {
                                    switch statusCode {
                                    case 401:
                                        print("Your session has expired. Please log in again.")
                                        self.showToast(message: "Your session has expired. Please log in again.", font: UIFont.systemFont(ofSize: 14))
//                                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                                    case 403:
                                        print("Your session has expired. Please log in again.")
                                        self.handleSessionExpired()
                                    case 500:
                                        print("Internal Server Error. Please try again later.")
                                        self.showToast(message: "Internal Server Error. Please try again later.")
                                    case 400...499:
                                        print("An error occurred: \(error.localizedDescription)")
                                        self.showToast(message: "Error: \(error.localizedDescription)")
                                    default:
                                        print("An unexpected error occurred. Please try again later.")
                                        self.showToast(message: "An unexpected error occurred. Please try again later.")
                                    }
                                } else {
                                    print("Unknown")
                                    self.showToast(message: "Unknown Error")
                                }
                            }
                        }
                    default:
                        // Handle other Alamofire errors
                        if error.localizedDescription == "JSON could not be serialized because of error:\nThe data couldn’t be read because it isn’t in the correct format." {
                            print("Please Re-Login, if the error continues")
                            self.showToast(message: "Please Re-Login, if the error continues")
                        } else {
                            print("An error occurred: \(error.localizedDescription)")
                            self.showToast(message: "Error: \(error.localizedDescription)")
                        }
                    }
                } else {
                    // Handle other types of errors
                    print("An error occurred: \(error.localizedDescription)")
                    self.showToast(message: "Error: \(error.localizedDescription)")
                }
                print("Failure \(error)")
//                self.showToast(message: "Failure \(error.localizedDescription)")
            }
        })
    }
    
    func getJsonAPIResponse(api: API_Helper, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: HTTPMethod, header: HTTPHeaders?, withSlashApi: Bool = true, completion:@escaping (((Data) -> Void))) {
        let url = getAPIUrl(api: api, querUrl: querUrl, playBaseUrl: false, withSlashApi: withSlashApi)

        AF.request(url, method: method, parameters: parameter, encoding: JSONEncoding.default, headers: header).responseJSON(completionHandler: { response in
            switch response.result {
            case .success(let JSON):
                let dic = JSON as? [String: Any] ?? [String: Any]()
                let status = dic["status"] as? String ?? "success"
                let msg = dic["message"] as? String ?? ""
                
                print(url)
                print(dic)
                
                if let httpURLResponse = response.response {
                    if httpURLResponse.statusCode == 403 {
                        self.handleSessionExpired()
                        return
                    } else if httpURLResponse.statusCode == 401 {
//                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                        self.showToast(message: "Login session expired")
                        return
                    }
                    else if httpURLResponse.statusCode == 500 {
                        print("Internal Server Error. Please try again later.")
                        self.showToast(message: "Internal Server Error. Please try again later.")
                        return
                    }
                }
                
                if status == "success" {
                    completion(response.data ?? Data())
                }
                else {
                    print(msg)
                    self.showToast(message: msg)
                }
            case .failure(let error):
                if let afError = error as? AFError {
                    // Handle Alamofire errors
                    switch afError {
                    case .sessionTaskFailed(let error):
                        if let nsError = error as NSError? {
                            if nsError.domain == NSURLErrorDomain {
                                switch nsError.code {
                                case NSURLErrorNotConnectedToInternet:
                                    print("The Internet connection appears to be offline.")
                                    self.showToast(message: "The Internet connection appears to be offline.")
                                case NSURLErrorTimedOut:
                                    print("The request timed out. Please try again later.")
                                    self.showToast(message: "The request timed out. Please try again later.")
                                default:
                                    print("Error: \(error.localizedDescription)")
                                    self.showToast(message: "Error: \(error.localizedDescription)")
                                }
                            } else {
                                // Handle other types of errors, such as HTTP status codes
                                if let statusCode = response.response?.statusCode {
                                    switch statusCode {
                                    case 401:
                                        print("Your session has expired. Please log in again.")
                                        self.showToast(message: "Login session expired")
//                                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                                    case 403:
                                        print("Your session has expired. Please log in again.")
                                        self.handleSessionExpired()
                                    case 500:
                                        print("Internal Server Error. Please try again later.")
                                        self.showToast(message: "Internal Server Error. Please try again later.")
                                    case 400...499:
                                        print("An error occurred: \(error.localizedDescription)")
                                        self.showToast(message: "Error: \(error.localizedDescription)")
                                    default:
                                        print("An unexpected error occurred. Please try again later.")
                                        self.showToast(message: "An unexpected error occurred. Please try again later.")
                                    }
                                } else {
                                    print("Unknown")
                                    self.showToast(message: "Unknown Erorr")
                                }
                            }
                        }
                    default:
                        // Handle other Alamofire errors
                        if error.localizedDescription == "JSON could not be serialized because of error:\nThe data couldn’t be read because it isn’t in the correct format." {
                            print("Please Re-Login, if the error continues")
                            self.showToast(message: "Please Re-Login, if the error continues")
                        } else {
                            print("An error occurred: \(error.localizedDescription)")
                            self.showToast(message: "Error: \(error.localizedDescription)")
                        }
                    }
                } else {
                    // Handle other types of errors
                    print("An error occurred: \(error.localizedDescription)")
                    self.showToast(message: "Error: \(error.localizedDescription)")
                }
                print("Failure: \(error.localizedDescription)")
                //self.printInConsole(msg: "Failure \(error)")
            }
        })
    }
    
    func getApiResponseWithString(api: String, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: HTTPMethod, header: HTTPHeaders?, showloading:Bool = true, invokeCompletionOnFailure: Bool = false, completion:@escaping (((Data) -> Void))) {
        
        if showloading {
            //IdeationProgress.shared.showProgress()
        }
        
        AF.request(api, method: method, parameters: parameter, encoding: urlEncoding == nil ? jsonEncoding ?? JSONEncoding.default : urlEncoding ?? URLEncoding.default, headers: header).responseJSON(completionHandler: { response in
            
            let completeOnFailureIfNeeded: () -> Void = {
                guard invokeCompletionOnFailure else { return }
                DispatchQueue.main.async {
                    completion(response.data ?? Data())
                }
            }
            
            switch response.result {
            case .success(let JSON):

                let dic = JSON as? [String: Any] ?? [String: Any]()
                let status = dic["status"] as? String ?? "success"
                let msg = dic["message"] as? String ?? ""
                
                print(api)
                print(dic)
                
                if let httpURLResponse = response.response {
                    if httpURLResponse.statusCode == 401 {
                        self.showToast(message: "Login session has expired.")
//                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                        completeOnFailureIfNeeded()
                        return
                    }
                    else if httpURLResponse.statusCode == 500 {
                        print("Error in server communication")
                        self.showToast(message: "Error in server communication")
                        completeOnFailureIfNeeded()
                        return
                    }
                }
                
                if status == "success" || status == "1 " || status == "0 " {
                    completion(response.data ?? Data())
                }
                else {
                    print(msg)
                    self.showToast(message: msg)
                    completeOnFailureIfNeeded()
                }
            case .failure(let error):
                Loader.shared.hideLoader()
                if let afError = error as? AFError {
                    // Handle Alamofire errors
                    switch afError {
                    case .sessionTaskFailed(let error):
                        if let nsError = error as NSError? {
                            if nsError.domain == NSURLErrorDomain {
                                switch nsError.code {
                                case NSURLErrorNotConnectedToInternet:
                                    print("The Internet connection appears to be offline.")
                                    self.showToast(message: "The Internet connection appears to be offline.")
                                case NSURLErrorTimedOut:
                                    print("The request timed out. Please try again later.")
                                    self.showToast(message: "The request timed out. Please try again later.")
                                default:
                                    print("An error occurred: \(error.localizedDescription)")
                                    self.showToast(message: "Error: \(error.localizedDescription)")
                                }
                            } else {
                                // Handle other types of errors, such as HTTP status codes
                                if let statusCode = response.response?.statusCode {
                                    switch statusCode {
                                    case 401:
                                        print("Your session has expired. Please log in again.")
                                        self.showToast(message: "Login session has expired")
//                                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                                    case 500:
                                        print("Internal Server Error. Please try again later.")
                                        self.showToast(message: "Internal Server Error. Please try again later.")
                                    case 400...499:
                                        print("An error occurred: \(error.localizedDescription)")
                                        self.showToast(message: "Error: \(error.localizedDescription)")
                                    default:
                                        print("An unexpected error occurred. Please try again later.")
                                        self.showToast(message: "An unexpected error occurred. Please try again later.")
                                    }
                                } else {
                                    print("Unknown")
                                    self.showToast(message: "Unknown Error")
                                }
                            }
                        }
                    default:
                        // Handle other Alamofire errors
                        if error.localizedDescription == "JSON could not be serialized because of error:\nThe data couldn’t be read because it isn’t in the correct format." {
                            self.showToast(message: "Something went wrong please try again")
                        } else {
                            self.showToast(message: "Error: \(error.localizedDescription)")
                        }
                    }
                } else {
                    // Handle other types of errors
                    print("An error occurred: \(error.localizedDescription)")
                    self.showToast(message: "Error: \(error.localizedDescription)")
                }
                print("Failure \(error)")
                completeOnFailureIfNeeded()
            }
        })
    }
}

extension UIViewController {
    func handleSessionExpired() {
        DispatchQueue.main.async {
            // Immediately clear all user data so session is invalidated even if app is killed.
            if let topVC = UIApplication.shared.topViewController() as? QabeelaBaseViewController {
                topVC.clearSessionData()
            } else {
                QabeelaBaseViewController().clearSessionData()
            }
            
            let alert = UIAlertController(
                title: "Session Expired",
                message: "Your session has expired. Please log in again.",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
                if let topVC = UIApplication.shared.topViewController() as? QabeelaBaseViewController {
                    topVC.performLogout()
                }
            }))
            let presenter = self.topMostViewController()
            if presenter.presentedViewController == nil {
                presenter.present(alert, animated: true)
            }
        }
    }
    
    func topMostViewController() -> UIViewController {
        if let presentedVC = self.presentedViewController {
            return presentedVC.topMostViewController()
        } else if let navVC = self as? UINavigationController {
            return navVC.visibleViewController?.topMostViewController() ?? navVC
        } else if let tabVC = self as? UITabBarController {
            return tabVC.selectedViewController?.topMostViewController() ?? tabVC
        }
        return self
    }
    
    /// Sets up keyboard dismissal when tapping outside text fields/text views
    /// Call this method in viewDidLoad() to enable tap-to-dismiss keyboard functionality
    func setupKeyboardDismissal() {
        // Create a tap gesture recognizer
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false // Allow other gestures to work normally
        view.addGestureRecognizer(tapGesture)
    }
    
    /// Dismisses the keyboard by ending editing on the view
    @objc func dismissKeyboard() {
        view.endEditing(true)
    }
}
