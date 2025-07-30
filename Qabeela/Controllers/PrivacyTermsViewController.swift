//
//  PrivacyTermsViewController.swift
//  Qabeela
//
//  Created by macbook pro on 18/02/2025.
//
import UIKit
import WebKit

enum urlType {
    case privacyPolicy
    case termsAndConditions
    case DeleteAccount
}

class PrivacyTermsViewController: UIViewController, WKNavigationDelegate, UIGestureRecognizerDelegate {
    
    @IBOutlet weak var topView: UIView!
    @IBOutlet weak var topLbl: UILabel!
    
    var url: urlType = .termsAndConditions // Determines which page to load
    private var webView: WKWebView!
    private var progressBar: UIProgressView!
    
    private let privacyPolicyURL = Constants().privacyPolicy
    private let termsConditionsURL = Constants().termsAndConditions
    private let deleteAccount = "https://qabeelah.com/deactivate_account.php"
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        
        // Load the appropriate page based on `showTerms` flag
        let urlString = url == .termsAndConditions ? termsConditionsURL : url == .privacyPolicy ? privacyPolicyURL : deleteAccount
        loadWebPage(urlString: urlString)
        webView.isUserInteractionEnabled = true
        
        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.preferences.javaScriptEnabled = true
        webView = WKWebView(frame: .zero, configuration: webConfiguration)
        webView.gestureRecognizers?.forEach { $0.cancelsTouchesInView = false }
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.tabBarController?.tabBar.isHidden = true
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.tabBarController?.tabBar.isHidden = false
    }
    
    private func setupUI() {

        topLbl.text = url == .termsAndConditions ? "Terms & Conditions" : url == .privacyPolicy ? "Privacy Policy" : "Delete Account"
        
        // Initialize Progress Bar
        progressBar = UIProgressView(progressViewStyle: .default)
        progressBar.tintColor = .blue
        progressBar.translatesAutoresizingMaskIntoConstraints = false
        progressBar.isHidden = false
        
        // Initialize WebView
        webView = WKWebView()
        webView.navigationDelegate = self
        webView.addObserver(self, forKeyPath: "estimatedProgress", options: .new, context: nil)
        webView.translatesAutoresizingMaskIntoConstraints = false
        
        // Add views
        view.addSubview(progressBar)
        view.addSubview(webView)
        
        // Apply Constraints
        NSLayoutConstraint.activate([
            progressBar.topAnchor.constraint(equalTo: self.topView.bottomAnchor),
            progressBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            progressBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            
            webView.topAnchor.constraint(equalTo: progressBar.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
    
    private func loadWebPage(urlString: String) {
        guard let url = URL(string: urlString) else { return }
        webView.load(URLRequest(url: url))
    }
    
    // Observe WebView Progress
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey : Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == "estimatedProgress" {
            DispatchQueue.main.async {
                self.progressBar.isHidden = false
                self.progressBar.progress = Float(self.webView.estimatedProgress)
                if self.webView.estimatedProgress >= 1.0 {
                    self.progressBar.isHidden = true
                }
            }
        }
    }
    
    deinit {
        webView.removeObserver(self, forKeyPath: "estimatedProgress")
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.tabBarController?.tabBar.isHidden = false
        self.navigationController?.popViewController(animated: true)
    }
}
