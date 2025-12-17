//
//  DeleteAccountVerificationVC.swift
//  Qabeela
//
//  Created on 2025.
//

import UIKit

class DeleteAccountVerificationVC: QabeelaBaseViewController {
    
    // MARK: - UI Components
    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        return scrollView
    }()
    
    private let contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private let titleLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Verify Your Identity"
        label.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let descriptionLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Please select a verification method to confirm account deletion. We'll send you a verification code."
        label.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        label.textColor = .lightGray
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let phoneBtn: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor(named: "appRedColor")
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        button.layer.cornerRadius = 12
        button.layer.shadowColor = UIColor(named: "appRedColor")?.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 4
        button.layer.shadowOpacity = 0.3
        return button
    }()
    
    private let emailBtn: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor(named: "appRedColor")
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        button.layer.cornerRadius = 12
        button.layer.shadowColor = UIColor(named: "appRedColor")?.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 2)
        button.layer.shadowRadius = 4
        button.layer.shadowOpacity = 0.3
        return button
    }()
    
    private let phoneIconView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "phone.fill")
        imageView.tintColor = .white
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let emailIconView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "envelope.fill")
        imageView.tintColor = .white
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let warningLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "⚠️ This action cannot be undone"
        label.font = UIFont.systemFont(ofSize: 14, weight: .medium)
        label.textColor = UIColor(named: "appRedColor")
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    var userPhone: Int = 0
    var userEmail: String = ""
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupNavigationBar()
        setupUI()
        loadUserData()
    }
    
    func setupNavigationBar() {
        // Set navigation bar title
        title = "Delete Account"
        
        // Add back button
        let backButton = UIBarButtonItem(
            image: UIImage(systemName: "chevron.left"),
            style: .plain,
            target: self,
            action: #selector(backBtnTapped)
        )
        backButton.tintColor = .white
        navigationItem.leftBarButtonItem = backButton
        
        // Set navigation bar appearance for black background
        navigationController?.navigationBar.barTintColor = .black
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]
        navigationController?.navigationBar.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        
        // Set navigation bar appearance
        navigationController?.navigationBar.prefersLargeTitles = false
    }
    
    func setupUI() {
        view.backgroundColor = .black
        
        // Add scroll view
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        // Add UI components to content view
        contentView.addSubview(titleLbl)
        contentView.addSubview(descriptionLbl)
        contentView.addSubview(warningLbl)
        contentView.addSubview(phoneBtn)
        contentView.addSubview(emailBtn)
        
        // Add icons to buttons
        phoneBtn.addSubview(phoneIconView)
        emailBtn.addSubview(emailIconView)
        
        // Setup constraints
        NSLayoutConstraint.activate([
            // Scroll View
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            // Content View
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            // Title Label
            titleLbl.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 40),
            titleLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            titleLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Description Label
            descriptionLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 16),
            descriptionLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            descriptionLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Warning Label
            warningLbl.topAnchor.constraint(equalTo: descriptionLbl.bottomAnchor, constant: 24),
            warningLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            warningLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Phone Button
            phoneBtn.topAnchor.constraint(equalTo: warningLbl.bottomAnchor, constant: 40),
            phoneBtn.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            phoneBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            phoneBtn.heightAnchor.constraint(equalToConstant: 60),
            
            // Phone Icon
            phoneIconView.leadingAnchor.constraint(equalTo: phoneBtn.leadingAnchor, constant: 20),
            phoneIconView.centerYAnchor.constraint(equalTo: phoneBtn.centerYAnchor),
            phoneIconView.widthAnchor.constraint(equalToConstant: 24),
            phoneIconView.heightAnchor.constraint(equalToConstant: 24),
            
            // Email Button
            emailBtn.topAnchor.constraint(equalTo: phoneBtn.bottomAnchor, constant: 16),
            emailBtn.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            emailBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            emailBtn.heightAnchor.constraint(equalToConstant: 60),
            emailBtn.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -40),
            
            // Email Icon
            emailIconView.leadingAnchor.constraint(equalTo: emailBtn.leadingAnchor, constant: 20),
            emailIconView.centerYAnchor.constraint(equalTo: emailBtn.centerYAnchor),
            emailIconView.widthAnchor.constraint(equalToConstant: 24),
            emailIconView.heightAnchor.constraint(equalToConstant: 24)
        ])
        
        // Add button actions
        phoneBtn.addTarget(self, action: #selector(phoneBtnTapped), for: .touchUpInside)
        emailBtn.addTarget(self, action: #selector(emailBtnTapped), for: .touchUpInside)
        
        // Adjust button title insets to account for icon
        phoneBtn.titleEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 0)
        emailBtn.titleEdgeInsets = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 0)
    }
    
    func loadUserData() {
        userPhone = UserDefaults.standard.integer(forKey: Constants().kPhone)
        userEmail = UserDefaults.standard.string(forKey: Constants().kEmail) ?? ""
        
        // Update button titles with user info
        if userPhone > 0 {
            let formattedPhone = formatPhoneNumberForDisplay(phone: userPhone)
            phoneBtn.setTitle("Verify via Phone: \(formattedPhone)", for: .normal)
        } else {
            phoneBtn.isEnabled = false
            phoneBtn.alpha = 0.5
            phoneBtn.backgroundColor = UIColor(named: "grayColorBg")
        }
        
        if !userEmail.isEmpty {
            emailBtn.setTitle("Verify via Email: \(userEmail)", for: .normal)
        } else {
            emailBtn.isEnabled = false
            emailBtn.alpha = 0.5
            emailBtn.backgroundColor = UIColor(named: "grayColorBg")
        }
    }
    
    func formatPhoneNumberForDisplay(phone: Int) -> String {
        let phoneString = String(phone)
        if phoneString.count >= 10 {
            let index = phoneString.index(phoneString.startIndex, offsetBy: phoneString.count - 10)
            let lastTen = String(phoneString[index...])
            return "***\(lastTen)"
        }
        return "***\(phoneString)"
    }
    
    @objc func phoneBtnTapped() {
        guard userPhone > 0 else {
            showToast(message: "Phone number not available")
            return
        }
        
        // Call login API to send OTP
        Loader.shared.showLoader(on: self.view)
        let phoneString = String(userPhone)
        let formattedPhone = getFormattedPhoneNumber(phn: phoneString)
        let urlString = Constants().kBaseURL1 + "/api/login?phone=\(formattedPhone)"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { [weak self] response in
            Loader.shared.hideLoader()
            guard let self = self else { return }
            
            // Navigate to OTP screen for phone verification
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "OTPViewController") as? OTPViewController {
                vc.phn = String(self.userPhone)
                vc.email = ""
                vc.isLoggedInWithPhone = true
                vc.comingFromDeleteAccount = true
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
    
    @objc func emailBtnTapped() {
        guard !userEmail.isEmpty else {
            showToast(message: "Email not available")
            return
        }
        
        // Call email verification API to send OTP
        Loader.shared.showLoader(on: self.view)
        let params = ["email": userEmail]
        let urlString = Constants().kBaseURL1 + "/email_verification"
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { [weak self] response in
            Loader.shared.hideLoader()
            guard let self = self else { return }
            
            // Navigate to OTP screen for email verification
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "OTPViewController") as? OTPViewController {
                vc.phn = ""
                vc.email = self.userEmail
                vc.isLoggedInWithPhone = false
                vc.comingFromDeleteAccount = true
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
    
    @objc func backBtnTapped() {
        self.navigationController?.popViewController(animated: true)
    }
}
