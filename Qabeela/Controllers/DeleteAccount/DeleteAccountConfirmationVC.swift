//
//  DeleteAccountConfirmationVC.swift
//  Qabeela
//
//  Created on 2025.
//

import UIKit

class DeleteAccountConfirmationVC: QabeelaBaseViewController {
    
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
    
    private let iconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.image = UIImage(systemName: "exclamationmark.triangle.fill")
        imageView.tintColor = UIColor(named: "appRedColor")
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private let titleLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Account Deletion Confirmation"
        label.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let warningLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "⚠️ Warning: This action cannot be undone!"
        label.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        label.textColor = UIColor(named: "appRedColor")
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()
    
    private let descriptionLbl: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Your account and all associated data will be permanently deleted. This includes:\n\n• All your videos and content\n• Your profile information\n• Your followers and subscriptions\n• Your watch history and preferences\n\nAre you absolutely sure you want to proceed?"
        label.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        label.textColor = .lightGray
        label.textAlignment = .left
        label.numberOfLines = 0
        return label
    }()
    
    private let deleteAccountBtn: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor(named: "appRedColor")
        button.setTitle("Delete My Account", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        button.layer.cornerRadius = 12
        button.layer.shadowColor = UIColor(named: "appRedColor")?.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowRadius = 8
        button.layer.shadowOpacity = 0.3
        return button
    }()
    
    private let cancelBtn: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor(named: "grayColorBg")
        button.setTitle("Cancel", for: .normal)
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .medium)
        button.layer.cornerRadius = 12
        return button
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupNavigationBar()
        setupUI()
    }
    
    func setupNavigationBar() {
        // Set navigation bar title
        title = "Confirm Deletion"
        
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
        navigationController?.navigationBar.prefersLargeTitles = false
    }
    
    func setupUI() {
        view.backgroundColor = .black
        
        // Add scroll view
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        // Add UI components to content view
        contentView.addSubview(iconImageView)
        contentView.addSubview(titleLbl)
        contentView.addSubview(warningLbl)
        contentView.addSubview(descriptionLbl)
        contentView.addSubview(deleteAccountBtn)
        contentView.addSubview(cancelBtn)
        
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
            
            // Icon Image View
            iconImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 30),
            iconImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            iconImageView.widthAnchor.constraint(equalToConstant: 80),
            iconImageView.heightAnchor.constraint(equalToConstant: 80),
            
            // Title Label
            titleLbl.topAnchor.constraint(equalTo: iconImageView.bottomAnchor, constant: 24),
            titleLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            titleLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Warning Label
            warningLbl.topAnchor.constraint(equalTo: titleLbl.bottomAnchor, constant: 16),
            warningLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            warningLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Description Label
            descriptionLbl.topAnchor.constraint(equalTo: warningLbl.bottomAnchor, constant: 24),
            descriptionLbl.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            descriptionLbl.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            // Delete Account Button
            deleteAccountBtn.topAnchor.constraint(equalTo: descriptionLbl.bottomAnchor, constant: 40),
            deleteAccountBtn.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            deleteAccountBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            deleteAccountBtn.heightAnchor.constraint(equalToConstant: 56),
            
            // Cancel Button
            cancelBtn.topAnchor.constraint(equalTo: deleteAccountBtn.bottomAnchor, constant: 16),
            cancelBtn.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            cancelBtn.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            cancelBtn.heightAnchor.constraint(equalToConstant: 50),
            cancelBtn.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -40)
        ])
        
        // Add button actions
        deleteAccountBtn.addTarget(self, action: #selector(deleteAccountBtnTapped), for: .touchUpInside)
        cancelBtn.addTarget(self, action: #selector(backBtnTapped), for: .touchUpInside)
    }
    
    @objc func deleteAccountBtnTapped() {
        // Show final confirmation alert
        let alert = UIAlertController(
            title: "Final Confirmation",
            message: "This will permanently delete your account. This action cannot be undone. Are you absolutely sure?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: "Delete Account", style: .destructive) { [weak self] _ in
            self?.callDeactivateAccountAPI()
        })
        
        present(alert, animated: true)
    }
    
    func callDeactivateAccountAPI() {
        Loader.shared.showLoader(on: self.view)
        
        let urlString = Constants().kBaseURL1 + "/api/deactivate_account"
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        
        var request = URLRequest(url: URL(string: urlString)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = "".data(using: .utf8)
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                Loader.shared.hideLoader()
                guard let self = self else { return }
                
                if let error = error {
                    self.showToast(message: "Error: \(error.localizedDescription)")
                    return
                }
                
                guard let data = data else {
                    self.showToast(message: "No response from server")
                    return
                }
                
                self.handleDeactivateAccountResponse(data: data)
            }
        }
        
        task.resume()
    }
    
    func handleDeactivateAccountResponse(data: Data) {
        do {
            let response = try JSONDecoder().decode(DeactivateAccountResponse.self, from: data)
            
            if response.status == true {
                // Success - show message and logout
                showToast(message: response.detail ?? "Account deactivated successfully")
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    // Clear UserDefaults and logout
                    self.performLogout()
                }
            } else {
                // Failure
                showToast(message: response.detail ?? "Failed to deactivate account")
            }
        } catch {
            print("Error decoding response: \(error.localizedDescription)")
            showToast(message: "Unexpected response from server")
        }
    }
    
    @objc func backBtnTapped() {
        self.navigationController?.popViewController(animated: true)
    }
}

struct DeactivateAccountResponse: Decodable {
    let status: Bool
    let detail: String?
}
