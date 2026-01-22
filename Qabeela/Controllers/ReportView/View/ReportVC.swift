//
//  ReportVC.swift
//  Qabeela
//
//  Created by macbook pro on 05/08/2024.
//

import UIKit

class ReportVC: QabeelaBaseViewController {
    
    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var reportButton: UIButton!
    @IBOutlet weak var cancelButton: UIButton!
    @IBOutlet weak var customReasonTextView: UITextView!
    @IBOutlet weak var activityIndicator: UIActivityIndicatorView!
    
    let reasons = ["Inappropriate content", "Harassment or bullying", "Hate speech", "Spam or misleading", "Violence", "Copyright infringement", "Self-harm or suicide", "Misinformation", "Other"]

    var selectedReasonIndex: Int?
    var videoID = 0
    var commentID = 0
    var replyId = 0
    var userID = 0
    var comingFrom = ""
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set background to clear for transparent popup
        view.backgroundColor = .clear
        
        self.activityIndicator.isHidden = true
        
        setupTableView()
        setupButtons()
        setupTextView()
        
        // Setup keyboard dismissal on tap
        setupKeyboardDismissal()
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    func setupTableView() {
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UINib(nibName: "ReportTableViewCell", bundle: .main), forCellReuseIdentifier: "ReportTableViewCell")
    }
    
    func setupButtons() {
        reportButton.setTitle("Report", for: .normal)
        reportButton.setTitleColor(.white, for: .normal)
        reportButton.backgroundColor = .red
        reportButton.addTarget(self, action: #selector(reportButtonTapped), for: .touchUpInside)
        
        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.setTitleColor(.white, for: .normal)
        cancelButton.backgroundColor = .gray
        cancelButton.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)
    }
    
    func setupTextView() {
        customReasonTextView.delegate = self
        customReasonTextView.layer.borderColor = UIColor.lightGray.cgColor
        customReasonTextView.layer.borderWidth = 1.0
        customReasonTextView.layer.cornerRadius = 12.0
        customReasonTextView.text = "Write other reason..."
        customReasonTextView.textColor = UIColor.lightGray
        customReasonTextView.isEditable = false
        customReasonTextView.isSelectable = false
        
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(textViewTapped))
        customReasonTextView.addGestureRecognizer(tapGesture)
    }
    
    @objc func textViewTapped() {
        selectedReasonIndex = reasons.count - 1 // Select "Other"
        customReasonTextView.isEditable = true
        customReasonTextView.isSelectable = true
        if customReasonTextView.text == "Enter custom reason..." {
            customReasonTextView.text = ""
            customReasonTextView.textColor = UIColor.black
        }
        customReasonTextView.becomeFirstResponder()
        tableView.reloadData()
        scrollToBottom()
    }
    
    @objc func reportButtonTapped() {
        var reason: String?
        
        if let index = selectedReasonIndex, index < reasons.count - 1 {
            reason = reasons[index]
        } else if let index = selectedReasonIndex, index == reasons.count - 1,
                  !customReasonTextView.text.isEmpty, customReasonTextView.textColor != UIColor.lightGray {
            reason = customReasonTextView.text
        }
        
        guard let finalReason = reason else {
            // Show an alert to select a reason
            let alert = UIAlertController(title: "Error", message: "Please select a reason or write any other reason", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
            self.present(alert, animated: true, completion: nil)
            return
        }
        
        // Call the report API
        var userId = UserDefaults.standard.integer(forKey: Constants().kUserID)
        if self.userID != 0 {
            userId = userID
        }
        
        // Call the report API
        self.reportContent(reason: finalReason, videoID: videoID, commentId: commentID, replyId: replyId, userId: userId)
    }
    
    @objc func cancelButtonTapped() {
        self.dismiss(animated: true, completion: nil)
    }
    
    func reportContent(reason: String, videoID: Int, commentId: Int, replyId: Int, userId: Int) {
        
        self.activityIndicator.isHidden = false
        self.activityIndicator.startAnimating()
        // Implement the API call here
        print("Reported for reason: \(reason)")
        
        var urlString = Constants().kBaseURL1 + "/api/report_content?type=video&user_id=\(userId)&text=\(reason)"
        
        if videoID != 0 {
            urlString += "&video_id=\(videoID)"
        }
        if commentID != 0 {
            urlString += "&comment_id=\(commentID)"
        }
        if replyId != 0 {
            urlString += "&reply_id=\(replyId)"
        }
        
        if comingFrom == "ProfileVC" {
            urlString = Constants().kBaseURL1 + "/api/report_content?type=channel&profile_id=\(userId)&user_id=\(userId)&text=\(reason)"
        }
        
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            print(response as Any)
            
            do {
                if let jsonResponse = try JSONSerialization.jsonObject(with: response, options: []) as? [String: Any] {
                    let status = jsonResponse["status"] as? Int
                    let message = jsonResponse["message"] as? String
                    
                    DispatchQueue.main.async {
                        if status == 1 {
                            // Report submitted successfully, dismiss the view controller
                            self.activityIndicator.stopAnimating()
                            self.activityIndicator.isHidden = true
                            
                            self.showToast(message: "Reported Successfully")
                            // Dismiss the view controller
                            
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                self.dismiss(animated: true, completion: nil)
                            }
                        } else {
                            // Show the failure message
                            let alert = UIAlertController(title: "Error", message: message ?? "Report submission failed", preferredStyle: .alert)
                            alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
                            self.present(alert, animated: true, completion: nil)
                        }
                    }
                }
            } catch {
                self.handleDecodingError(error)
            }
        }
    }
    
    func scrollToBottom() {
        let indexPath = IndexPath(row: reasons.count - 1, section: 0)
        tableView.scrollToRow(at: indexPath, at: .bottom, animated: true)
    }
}

// MARK: - UITableViewDataSource and UITableViewDelegate
extension ReportVC: UITableViewDelegate, UITableViewDataSource, UITextViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return reasons.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "ReportTableViewCell", for: indexPath) as? ReportTableViewCell else {return UITableViewCell()}
        cell.reasonLbl?.text = reasons[indexPath.row]
        
        if indexPath.row == selectedReasonIndex {
            cell.selectionImage?.image = UIImage(named: "check")
        } else {
            cell.selectionImage?.image = UIImage(named: "UnCheck")
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedReasonIndex = indexPath.row
        
        if reasons[indexPath.row] == "Other" {
            customReasonTextView.isEditable = true
            customReasonTextView.isSelectable = true
            customReasonTextView.text = ""
            customReasonTextView.textColor = UIColor.black
            customReasonTextView.becomeFirstResponder()
        } else {
            customReasonTextView.isEditable = false
            customReasonTextView.isSelectable = false
            customReasonTextView.text = "Write other reason..."
            customReasonTextView.textColor = UIColor.lightGray
        }
        
        tableView.reloadData()
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 40
    }
    
    // MARK: - UITextViewDelegate
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == UIColor.lightGray {
            textView.text = nil
            textView.textColor = UIColor.white
        }
    }
    
    func textViewDidEndEditing(_ textView: UITextView) {
        if textView.text.isEmpty {
            textView.text = "Write other reason..."
            textView.textColor = UIColor.lightGray
        }
    }
}
