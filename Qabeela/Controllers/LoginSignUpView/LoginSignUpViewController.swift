//
//  ViewController.swift
//  Qabeela
//
//  Created by macbook pro on 05/06/2024.
//

import UIKit

protocol LoginSignUpControllerDelegate {
    func didPopFromLoginVC()
}

enum comingFrom {
    case appLaunch
    case CameraVC
    case profileVC
    case VideoPlayerVC
    case ReelsPlayerVC
    case SelectedReelsPlayerVC
}

class LoginSignUpViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var signUpContView: UIView!
    @IBOutlet weak var backBtn: UIButton!
    
    var loginSignUpDelegate: LoginSignUpControllerDelegate?
    var comingFrom: comingFrom = .appLaunch
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.tabBarController?.tabBar.isHidden = true
        
        // Do any additional setup after loading the view.
        signUpContView.layer.borderColor = UIColor(named: "grayColorBg")?.cgColor
        signUpContView.layer.borderWidth = 2
        signUpContView.layer.cornerRadius = 5
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
//        if comingFrom == .CameraVC || comingFrom == .profileVC {
//            backBtn.isHidden = false
//        } else {
//            backBtn.isHidden = true
//        }
    }
    
    @IBAction func goToSignUpVC() {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "LoginVC") as? LoginVC {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func goToLogin() {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SignUpViewController") as? SignUpViewController {
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        if comingFrom == .CameraVC {
            self.navigationController?.popToRootViewController(animated: true)
        }
        else if comingFrom == .profileVC {
            if let nav = self.navigationController {
                // Filter view controllers of the target classes, excluding the current one
                let targetVCs = nav.viewControllers.filter {
                    ($0.isKind(of: VideoPlayerViewController.self) || $0.isKind(of: SelectedReelsPlayerViewController.self)) && $0 != self
                }
                
                if let target = targetVCs.last {
                    // Pop to the nearest instance of either VideoPlayerViewController or SelectedReelsPlayerViewController
                    nav.popToViewController(target, animated: true)
                } else {
                    // Fallback: Pop to the previous view controller
                    nav.popToRootViewController(animated: true)
                }
            }
            loginSignUpDelegate?.didPopFromLoginVC()
        } else if comingFrom == .VideoPlayerVC  || comingFrom == .ReelsPlayerVC || comingFrom == .SelectedReelsPlayerVC {
            self.navigationController?.popViewController(animated: true)
            loginSignUpDelegate?.didPopFromLoginVC()
        }
        else {
            self.navigateToMainScreen()
        }
    }
}

