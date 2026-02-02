//
//  EditProfileVC.swift
//  Qabeela
//
//  Created by macbook pro on 24/07/2024.
//

import UIKit
import SDWebImage

protocol PresentedViewControllerDelegate: AnyObject {
    func didFinishPresenting()
}

protocol EditProfileVCDelegate {
    func didUpdateRecords()
}

class EditProfileVC: QabeelaBaseViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate, URLSessionDelegate {
    
    @IBOutlet weak var channelNameTextField: FloatingLabelTextField!
    @IBOutlet weak var phoneNumberTextField: FloatingLabelTextField!
    @IBOutlet weak var userNameTextField: FloatingLabelTextField!
    @IBOutlet weak var firstNameTextField: FloatingLabelTextField!
    @IBOutlet weak var LastNameTextField: FloatingLabelTextField!
    @IBOutlet weak var genderTextField: FloatingLabelTextField!
    @IBOutlet weak var ageTextField: FloatingLabelTextField!
    @IBOutlet weak var emailTextField: FloatingLabelTextField!
    @IBOutlet weak var changePasswordTextField: FloatingLabelTextField!
    
    @IBOutlet weak var channelNameLbl: UILabel!
    @IBOutlet weak var userNameLbl: UILabel!
    @IBOutlet weak var phoneNumberLbl: UILabel!
    @IBOutlet weak var firstNameLbl: UILabel!
    @IBOutlet weak var lastNameLbl: UILabel!
    @IBOutlet weak var genderLbl: UILabel!
    @IBOutlet weak var ageLbl: UILabel!
    @IBOutlet weak var emailLbl: UILabel!
    @IBOutlet weak var changePassordLbl: UILabel!
    @IBOutlet weak var passwordContView: UIView!
    @IBOutlet weak var paswordStatusImg: UIImageView!
    
    @IBOutlet weak var eidtProfileImgBtn: UIButton!
    @IBOutlet weak var profileImg: UIImageView!
    
    @IBOutlet weak var editEmailImg: UIImageView!
    @IBOutlet weak var editEmailBtn: UIButton!
    
    @IBOutlet weak var channelNameStatusImg: UIImageView!
    @IBOutlet weak var suggestionChannelNameLbl: UILabel!
    @IBOutlet weak var suggestionNameContView: UIView!
    
    var avatarImage: UIImage?
    var coverImage: UIImage?
    
    weak var delegate: PresentedViewControllerDelegate?
    var editProfileDelegate: EditProfileVCDelegate?
    
    var channelName: String = ""
    var phoneNumber = ""
    
    var userProfile = [UserProfile]()
    var channelNameCheckTimer: Timer?
    
    var mediaURL: URL?
    
    // DatePicker
    private let datePicker: UIDatePicker = {
        let picker = UIDatePicker()
        picker.datePickerMode = .date
        if #available(iOS 13.4, *) {
            picker.preferredDatePickerStyle = .wheels
        } else {
            // Fallback on earlier versions
        } // For iOS 14 and above
        picker.maximumDate = Date() // Prevent selecting future dates
        return picker
    }()
    
    // DateFormatter
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd-MM-yyyy" // Desired format
        return formatter
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        self.navigationController?.navigationBar.isHidden = true
        
        phoneNumberTextField.delegate = self
        channelNameTextField.delegate = self
        firstNameTextField.delegate = self
        LastNameTextField.delegate = self
        userNameTextField.delegate = self
        genderTextField.delegate = self
        ageTextField.delegate = self
        emailTextField.delegate = self
        changePasswordTextField.delegate = self
        
        // Set the floating labels
        phoneNumberTextField.floatingLabel = phoneNumberLbl
        channelNameTextField.floatingLabel = channelNameLbl
        firstNameTextField.floatingLabel = firstNameLbl
        userNameTextField.floatingLabel = userNameLbl
        LastNameTextField.floatingLabel = lastNameLbl
        genderTextField.floatingLabel = genderLbl
        ageTextField.floatingLabel = ageLbl
        emailTextField.floatingLabel = emailLbl
        changePasswordTextField.floatingLabel = changePassordLbl
        
        // Setup keyboard dismissal on tap
        setupKeyboardDismissal()
        
        self.getProfileInfo()
    }
    
    deinit {
        // Clean up temporary files when view controller is deallocated
        cleanupTempImageFile()
    }
    
    override func onNetworkReconnect() {
        
        print("Reconnedcted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        self.getProfileInfo()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let avaratURL = URL(string: UserDefaults.standard.string(forKey: Constants().kAvatar) ?? "") {
            self.loadImage(from: avaratURL, into: profileImg)
        }
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
    }
    
    func getProfileInfo() {
        
        Loader.shared.showLoader(on: self.view)
        getAPIResponse(api: .profileInApp, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            self.userProfile = self.parseProfileInfo(jsonData: response) ?? []
            print("Got the profile info: where username: \(self.userProfile.first?.username ?? ""), email: \(self.userProfile.first?.email ?? "")")
            
            Loader.shared.hideLoader()
            DispatchQueue.main.async {
                self.channelNameTextField.text = self.userProfile.first?.channelName ?? ""
                if let userName = self.userProfile.first?.username {
                    self.userNameTextField.text = "\(userName)"
                } else {
                    self.userNameTextField.text = ""
                }
                
                if let phone = self.userProfile.first?.phone {
                    self.phoneNumberTextField.text = "\(phone)"
                } else {
                    self.phoneNumberTextField.text = ""
                }
                self.emailTextField.text = self.userProfile.first?.email ?? ""
                self.firstNameTextField.text = self.userProfile.first?.firstName ?? ""
                self.LastNameTextField.text = self.userProfile.first?.lastName ?? ""
                self.genderTextField.text = self.userProfile.first?.gender ?? ""
                self.profileImg.sd_setImage(with: URL(string: self.userProfile.first?.avatar ?? ""))
                
                if self.userProfile.first?.isPassword == 1 {
                    self.paswordStatusImg.image = UIImage(named: "editIcon")
                    self.changePasswordTextField.text = "123456"
                } else {
                    self.paswordStatusImg.image = UIImage(named: "warning")
                    self.changePasswordTextField.text = ""
                }
                
                if self.userProfile.first?.email != nil && self.userProfile.first?.email != "" {
                    self.editEmailImg.image = UIImage(named: "greenTick")
                    self.editEmailBtn.isUserInteractionEnabled = false
                } else {
                    self.editEmailImg.image = UIImage(named: "editIcon")
                    self.editEmailBtn.isUserInteractionEnabled = true
                }
                
                if self.channelNameTextField.text != "" {
                    self.channelNameTextField.animateFloatingLabel(up: true)
                }
                
                if self.userProfile.first?.age != "0" {
                    self.ageTextField.text = self.userProfile.first?.age
                }
                
                if self.userNameTextField.text != "" {
                    self.userNameTextField.animateFloatingLabel(up: true)
                }
                
                if self.phoneNumberTextField.text != "" {
                    self.phoneNumberTextField.animateFloatingLabel(up: true)
                }
                
                if self.emailTextField.text != "" {
                    self.emailTextField.animateFloatingLabel(up: true)
                }
                
                if self.firstNameTextField.text != "" {
                    self.firstNameTextField.animateFloatingLabel(up: true)
                }
                
                if self.LastNameTextField.text != "" {
                    self.LastNameTextField.animateFloatingLabel(up: true)
                }
                
                if self.genderTextField.text != "" {
                    self.genderTextField.animateFloatingLabel(up: true)
                }
                
                if self.ageTextField.text != "" && self.ageTextField.text != "0" {
                    self.ageTextField.animateFloatingLabel(up: true)
                }
                
                if self.changePasswordTextField.text != "" {
                    self.changePasswordTextField.animateFloatingLabel(up: true)
                }
            }
        }
    }
    
    // Function to parse JSON data
    func parseProfileInfo(jsonData: Data) -> [UserProfile]? {
        do {
            let decoder = JSONDecoder()
            let newsItems = try decoder.decode([UserProfile].self, from: jsonData)
            return newsItems
        } catch {
            handleDecodingError(error)
            return nil
        }
    }
    
    func loadImage(from url: URL, into imageView: UIImageView) {
        // Use safe image loading with memory-efficient downsampling
        imageView.setSafeAvatar(from: url)
    }
    
    // MARK: - Image Compression
    
    /// Compress and resize image to target maximum size in MB
    /// - Parameters:
    ///   - image: Original image to compress
    ///   - maxSizeMB: Maximum file size in MB (default: 1.0)
    /// - Returns: Compressed image data, or nil if compression fails
    private func compressImage(_ image: UIImage, maxSizeMB: Double = 1.0) -> UIImage? {
        let maxSizeBytes = Int(maxSizeMB * 1024 * 1024) // Convert MB to bytes
        let maxDimension: CGFloat = 1200 // Maximum width or height (reasonable for profile images)
        
        // First, resize the image if it's too large
        var resizedImage = image
        if image.size.width > maxDimension || image.size.height > maxDimension {
            resizedImage = resizeImage(image, maxDimension: maxDimension) ?? image
        }
        
        // Try different compression qualities to get under 1MB
        var compressionQuality: CGFloat = 0.8
        var imageData = resizedImage.jpegData(compressionQuality: compressionQuality)
        
        // If still too large, reduce quality progressively
        while let data = imageData, data.count > maxSizeBytes && compressionQuality > 0.1 {
            compressionQuality -= 0.1
            imageData = resizedImage.jpegData(compressionQuality: compressionQuality)
        }
        
        // If still too large, resize more aggressively
        if let data = imageData, data.count > maxSizeBytes {
            var smallerDimension = maxDimension
            while let data = imageData, data.count > maxSizeBytes && smallerDimension > 400 {
                smallerDimension -= 200
                if let smallerImage = resizeImage(resizedImage, maxDimension: smallerDimension) {
                    resizedImage = smallerImage
                    compressionQuality = 0.8
                    imageData = resizedImage.jpegData(compressionQuality: compressionQuality)
                } else {
                    break
                }
            }
        }
        
        // Convert back to UIImage
        if let finalData = imageData, let finalImage = UIImage(data: finalData) {
            print("✅ Image compressed: Original size ~\(Int(image.size.width))x\(Int(image.size.height)), Final size: \(finalData.count / 1024)KB")
            return finalImage
        }
        
        return nil
    }
    
    /// Resize image to maximum dimension while maintaining aspect ratio
    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let size = image.size
        var newSize: CGSize
        
        if size.width > size.height {
            // Landscape
            if size.width > maxDimension {
                let ratio = maxDimension / size.width
                newSize = CGSize(width: maxDimension, height: size.height * ratio)
            } else {
                return image // No resize needed
            }
        } else {
            // Portrait or square
            if size.height > maxDimension {
                let ratio = maxDimension / size.height
                newSize = CGSize(width: size.width * ratio, height: maxDimension)
            } else {
                return image // No resize needed
            }
        }
        
        // Resize the image
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return resizedImage
    }
    
    /// Save compressed image to temporary file
    private func saveCompressedImageToTempFile(_ image: UIImage) -> URL? {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            print("Failed to convert image to JPEG data")
            return nil
        }
        
        // Create temporary file URL
        let tempDirectory = FileManager.default.temporaryDirectory
        let fileName = "compressed_profile_\(UUID().uuidString).jpg"
        let fileURL = tempDirectory.appendingPathComponent(fileName)
        
        do {
            try imageData.write(to: fileURL)
            print("✅ Compressed image saved to temporary file: \(fileURL.path)")
            return fileURL
        } catch {
            print("❌ Failed to save compressed image: \(error.localizedDescription)")
            return nil
        }
    }
    
    /// Get file size in MB
    private func getFileSizeInMB(for url: URL) -> Double {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            if let fileSize = attributes[.size] as? Int64 {
                return Double(fileSize) / (1024 * 1024) // Convert to MB
            }
        } catch {
            print("Error getting file size: \(error.localizedDescription)")
        }
        return 0.0
    }
    
    /// Clean up temporary compressed image file
    private func cleanupTempImageFile() {
        if let tempURL = mediaURL, tempURL.path.contains("compressed_profile_") {
            do {
                try FileManager.default.removeItem(at: tempURL)
                print("✅ Cleaned up temporary image file: \(tempURL.path)")
            } catch {
                print("⚠️ Failed to cleanup temporary file: \(error.localizedDescription)")
            }
        }
    }
    
    @IBAction func editProfileImgAction(_ sender: UIButton) {
        self.pickAvatarImage()
    }
    
    @IBAction func changePassowordAction(_ sender: UIButton) {
        print("Change password clicked")
        if let vc  = self.storyboard?.instantiateViewController(withIdentifier: "ChangePasswordVC") as? ChangePasswordVC {
            vc.comingFromEditProfile = true
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func selectGenderBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectGenderVC") as? SelectGenderVC {
            vc.delegate = self
            vc.selectedGender = genderTextField.text
            self.present(vc, animated: true)
        }
    }
    
    func checkChannel(text: String) {
        
        let urlString = Constants().kBaseURL1 + Constants().checkChannel + "?channel_str=\(text)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            self.handleChannelCheckResponse(response: response)
        }
    }
    
    func handleChannelCheckResponse(response: Data) {
        
        do {
            let decoder = JSONDecoder()
            let channelResponse = try decoder.decode(ChannelCheckResponse.self, from: response)
            
            if channelResponse.status {
                // If status is true, the channel exists
                if let suggestion = channelResponse.suggestion {
                    print("Not allowed to use this name with channel: \(suggestion)")
                    self.channelNameLbl.textColor = .red
                    self.channelNameStatusImg.image = UIImage(named: "warning")
                    self.suggestionNameContView.isHidden = false
                    self.suggestionChannelNameLbl.text = "\(suggestion) is available"
                } else {
                    print("Not allowed to use this name")
                    self.channelNameLbl.textColor = .red
                    self.channelNameStatusImg.image = UIImage(named: "warning")
                    self.suggestionNameContView.isHidden = true
                }
            } else {
                // If status is false, the channel does not exist
                print("Allowed to use this name")
                self.channelNameLbl.textColor = .lightGray
                self.channelNameStatusImg.image = UIImage(named: "greenTick")
                self.suggestionNameContView.isHidden = true
            }
        } catch {
            handleDecodingError(error) // Print the error for debugging
        }
    }
    
    func pickAvatarImage() {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.sourceType = .photoLibrary
        imagePicker.allowsEditing = true
        present(imagePicker, animated: true, completion: nil)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let selectedImage = info[.originalImage] as? UIImage {
            // Compress and resize image to max 1MB before upload
            if let compressedImage = compressImage(selectedImage, maxSizeMB: 1.0) {
                avatarImage = compressedImage
                profileImg.image = compressedImage
                
                // Save compressed image to temporary file
                if let compressedImageURL = saveCompressedImageToTempFile(compressedImage) {
                    mediaURL = compressedImageURL
                    print("Compressed image saved to: \(compressedImageURL.path)")
                    print("Compressed image size: \(getFileSizeInMB(for: compressedImageURL)) MB")
                } else {
                    showToast(message: "Failed to prepare image for upload")
                    picker.dismiss(animated: true, completion: nil)
                    return
                }
            } else {
                // Fallback to original if compression fails
                avatarImage = selectedImage
                profileImg.image = selectedImage
                if let imageURL = info[.imageURL] as? URL {
                    mediaURL = imageURL
                } else {
                    mediaURL = URL(string: "")
                }
            }
            self.getPresignUrl()
        }
        picker.dismiss(animated: true, completion: nil)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
    
    func getPresignUrl() {
        
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url/?file_type=image"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            let decoder = JSONDecoder()
            do {
                let response = try decoder.decode(PresignApiResponse.self, from: response)
                print("presignedURL: \(response.presigned_url), urlForDB: \(response.url_for_db)")
                self.processSuccessfulUpload(response.presigned_url) { success in
                    if success {
                        //Do Something
                        self.addProfile(dbUrl: response.url_for_db)
                    } else {
                        print("Failed to upload.")
                    }
                }
            } catch {
                self.handleDecodingError(error)
            }
        }
    }
    
    func processSuccessfulUpload(_ apiResponse: String, completion: @escaping (Bool) -> Void) {
        
        print("Selected image Path: \(String(describing: mediaURL))")
        uploadFileToS3(url: apiResponse, path: mediaURL?.absoluteString ?? "") { intValue in
            print("Some Int Value: \(intValue)")
        } completion: { success in
            if success {
                completion(true)
            } else {
                completion(false)
            }
        }
    }
    
    func uploadFileToS3(url: String, path: String, progressCallback: @escaping (Int) -> Void, completion: @escaping (Bool) -> Void) {
        // Create the URL properly by removing any invalid "file:" prefix
        let filePath = path.replacingOccurrences(of: "file:/", with: "")
        let fileURL = URL(fileURLWithPath: filePath)
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            showToast(message: "File does not exist.")
            completion(false)
            return
        }
        
        // Create a custom URL session with a delegate to track progress
        let sessionConfig = URLSessionConfiguration.default
        let uploadSession = URLSession(configuration: sessionConfig, delegate: self, delegateQueue: nil)
        
        // Prepare the request
        guard let uploadURL = URL(string: url) else {
            showToast(message: "Invalid URL.")
            completion(false)
            return
        }
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        
        // Create the upload task using `upload(for:fromFile:)`
        let task = uploadSession.uploadTask(with: request, fromFile: fileURL) { data, response, error in
            if let error = error {
                print("Error:", error)
                self.showToast(message: "Uploading Unsuccessful: \(error.localizedDescription)")
//                self.timeRemainingLabel.text = "Upload failed."
                completion(false)
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("Uploaded successfully.")
                // Clean up temporary compressed image file after successful upload
                self.cleanupTempImageFile()
                completion(true)
            } else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                self.showToast(message: "Upload failed with status code: \(statusCode).")
                // Clean up temporary file even on failure
                self.cleanupTempImageFile()
                completion(false)
            }
        }
        
        // Track progress
        task.resume()
    }
    
    func addProfile(dbUrl: String) {
        
        let parameters = [
            "avatar": dbUrl
        ]
        
        getAPIResponse(api: .avatarCoverBucket, querUrl: nil, parameter: parameters, urlEncoding: .httpBody, jsonEncoding: nil, method: .post, header: getHeaderContentwithFormURLEncoded()) { response in
            print(response)
            self.handleAPIResponse(response: response)
        }
    }
    
    func handleAPIResponse(response: Data) {
        do {
            // Convert Data to [String: Any]
            if let responseDict = try JSONSerialization.jsonObject(with: response, options: []) as? [String: Any],
               let message = responseDict["message"] as? String {
                print("API Response Message: \(message)")
                
                // Perform actions based on the message
                if message == "updated successfully." {
                    // Take action when the update is successful
                    print("Uploaded Image successfully")
                    editProfileDelegate?.didUpdateRecords()
                } else {
                    // Handle other responses
                    print("Unsuccessful Image upload")
                }
            } else {
                print("Invalid API response format - could not parse as dictionary or missing message.")
            }
        } catch {
            print("Error parsing JSON: \(error.localizedDescription)")
            print("Raw response data: \(String(data: response, encoding: .utf8) ?? "Unable to convert to string")")
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        
        if (delegate != nil) {
            delegate?.didFinishPresenting()
        } else{
            self.navigationController?.popViewController(animated: true)
        }
    }
    
    @IBAction func submitBtn(_ sender: UIButton) {
        print("Submit Button")
        
        updateUserProfile(userName: userNameTextField.text ?? "", email: "", gender: "Male", password: "1234", firstName: firstNameTextField.text ?? "", lastName: LastNameTextField.text ?? "", age: ageTextField.text ?? "", channelName: channelNameTextField.text ?? "")
    }
    
    func updateUserProfile(userName: String, email: String, gender: String, password: String, firstName: String, lastName: String, age: String, channelName: String) {
        
        let urlString = Constants().kBaseURL1 +  "/api/profile?username=\(channelName)&email=\(email)&gender=\(gender)&password=\(password)&first_name=\(firstName)&last_name=\(lastName)&age=\(age)&channel_name=\(channelName)"
        Loader.shared.showLoader(on: self.view)
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .put, header: getHeaderContent()) { response in
            print(response)
            Loader.shared.hideLoader()
            self.handleApiResponse(data: response)
        }
    }
    
    func handleApiResponse(data: Data) {
        do {
            let decoder = JSONDecoder()
            let response = try decoder.decode(editProfileModel.self, from: data)
            if response.message == "User profile updated successfully" {
                self.showToast(message: response.message ?? "")
                
                // Update OneSignal user data after profile update
                if let appDelegate = UIApplication.shared.delegate as? AppDelegate {
                    appDelegate.setOneSignalUserData()
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    if (self.delegate != nil) {
                        self.delegate?.didFinishPresenting()
                    } else{
                        self.navigationController?.popViewController(animated: true)
                        self.editProfileDelegate?.didUpdateRecords()
                    }
                }
            } else {
                self.showToast(message: "Failed to update profile.")
            }
        } catch {
            handleDecodingError(error)
            self.showToast(message: "Eror while updating user profile")
        }
    }
    
    @IBAction func verifyEmail(_ sender: UIButton) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EmailVerificationVC") as? EmailVerificationVC {
            vc.emailVerifyDelegate = self
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @IBAction func selectDateOfBirthAction(_ sender: UIButton) {
        showDatePicker()
    }
    
    //MARK: - Date of Birth Picker Setup
    @objc private func showDatePicker() {
        // Create an alert controller
        let alertController = UIAlertController(title: "Select Date of Birth", message: nil, preferredStyle: .actionSheet)
        
        // Create date picker
        let datePicker = UIDatePicker()
        datePicker.datePickerMode = .date
        datePicker.maximumDate = Date() // Disable future dates
        if #available(iOS 13.4, *) {
            datePicker.preferredDatePickerStyle = .wheels
        } else {
            // Fallback on earlier versions
        } // iOS 14 and above
        
        // Set the initial date picker value to current date if text field is empty
        if let dateText = ageTextField.text, let date = dateFormatter.date(from: dateText) {
            datePicker.date = date
        }
        
        // Add the date picker to the alert controller
        alertController.view.addSubview(datePicker)
        datePicker.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            datePicker.leadingAnchor.constraint(equalTo: alertController.view.leadingAnchor, constant: 20),
            datePicker.trailingAnchor.constraint(equalTo: alertController.view.trailingAnchor, constant: -20),
            datePicker.topAnchor.constraint(equalTo: alertController.view.topAnchor, constant: 50),
            datePicker.heightAnchor.constraint(equalToConstant: 150)
        ])
        
        // Add 'Done' action
        let doneAction = UIAlertAction(title: "Done", style: .default) { _ in
            let selectedDate = datePicker.date
            if self.ageTextField.text == "" {
                self.ageTextField.animateFloatingLabel(up: true)
            }
            self.ageTextField.text = self.dateFormatter.string(from: selectedDate)
        }
        
        // Add 'Cancel' action
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
        
        alertController.addAction(doneAction)
        alertController.addAction(cancelAction)
        
        // Adjust the height of the alert controller
        alertController.view.heightAnchor.constraint(equalToConstant: 300).isActive = true
        
        // Present the alert controller
        present(alertController, animated: true)
    }
    
    private func configureDatePicker() {
        // Set UIDatePicker as input view
        ageTextField.inputView = datePicker
        
        // Add toolbar with 'Done' button
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let doneButton = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(doneButtonTapped))
        toolbar.setItems([doneButton], animated: true)
        ageTextField.inputAccessoryView = toolbar
        
        // Add target for date picker value change
        datePicker.addTarget(self, action: #selector(dateChanged), for: .valueChanged)
    }
    
    @objc private func doneButtonTapped() {
        // Dismiss the date picker
        ageTextField.resignFirstResponder()
    }
    
    @objc private func dateChanged() {
        // Get selected date and format it
        let selectedDate = datePicker.date
        ageTextField.text = dateFormatter.string(from: selectedDate)
    }
}

extension EditProfileVC: UITextFieldDelegate {
    
    func textFieldDidBeginEditing(_ textField: UITextField) {
        guard let floatingLabelTextField = textField as? FloatingLabelTextField else { return }
        if textField.text == "" {
            floatingLabelTextField.animateFloatingLabel(up: true)
        }
    }
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        // Combine the current text and the replacement string to get the full string
        let currentText = textField.text ?? ""
        let updatedText = (currentText as NSString).replacingCharacters(in: range, with: string)
        
        // Cancel any ongoing timer to avoid unnecessary API calls
        channelNameCheckTimer?.invalidate()
        print("Updated text: \(updatedText)")
        // Start a new timer to call the API after a delay (e.g., 0.5 seconds)
        
        if updatedText.count < 3 {
            channelNameStatusImg.image = UIImage(named: "warning")
            if updatedText.count == 0 {
                channelNameLbl.textColor = UIColor.red
                channelNameStatusImg.image = UIImage(named: "warning")
                suggestionNameContView.isHidden = false
                suggestionChannelNameLbl.text = "Channel name is required"
            }
        } else {
            suggestionNameContView.isHidden = true
            suggestionChannelNameLbl.text = ""
            channelNameCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false, block: { [weak self] _ in
                self?.checkChannel(text: updatedText)
            })
        }
        return true
    }
    
    func textFieldDidEndEditing(_ textField: UITextField) {
        guard let floatingLabelTextField = textField as? FloatingLabelTextField else { return }
        if textField.text == "" {
            floatingLabelTextField.animateFloatingLabel(up: false)
        }
    }
}

extension EditProfileVC: UIGestureRecognizerDelegate {
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}

extension EditProfileVC: SelectGenderDelegate {
    
    func didSelectGender(_ gender: String) {
        if genderTextField.text == "" {
            genderTextField.animateFloatingLabel(up: true)            
        }
        genderTextField.text = gender
    }
}


struct ChannelCheckResponse: Decodable {
    let status: Bool
    let message: String
    let suggestion: String? // Make suggestion optional
}

extension EditProfileVC: EmailVerificationDelegate {
    func didVerifyEmail() {
        self.getProfileInfo()
    }
}
