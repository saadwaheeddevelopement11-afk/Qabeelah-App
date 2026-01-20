//
//  UploadVC.swift
//  Qabeela
//
//  Created by macbook pro on 11/07/2024.
//

import UIKit
import AVKit
import Alamofire
import RealmSwift
import Realm

class UploadVC: QabeelaBaseViewController, URLSessionTaskDelegate, URLSessionDataDelegate {
    
    @IBOutlet weak var videoThumbnailImg: UIImageView!
    @IBOutlet weak var titleTextView: UITextView!
    @IBOutlet weak var descriptionTextView: UITextView!
    @IBOutlet weak var hashtagTextView: UITextView!
    @IBOutlet weak var switchBtn: UISwitch!
    @IBOutlet weak var selectCategoriesBtn: UIButton!
    @IBOutlet weak var selectVisibilityBtn: UIButton!
    @IBOutlet weak var categoriesBtnLbl: UILabel!
    @IBOutlet weak var allowCommentsSwicth: UISwitch!
    @IBOutlet weak var categoriesContView: UIView!
    @IBOutlet weak var videoDurationLbl: UILabel!
    @IBOutlet weak var selectedVisibilityLbl: UILabel!
    @IBOutlet weak var selectedCategoryLbl: UILabel!
    @IBOutlet weak var selectedCommunityLbl: UILabel!
    @IBOutlet weak var resetButton: UIButton!
    @IBOutlet weak var resetThumbContView: UIView!
    @IBOutlet weak var videoTypeLbl: UILabel!
        
    var mediaURL: URL?
    var defaultThumbnailURL: URL?
    var defaultThumbnail: UIImage? // Default thumbnail image
    var selectedThumbnailURL: URL? // Selected thumbnail URL from gallery
    
    var videoselectedSegment = 1
    var videoDuration: Double?
    
    private var options = [String]() // Dynamic options array
    private var activeButton: UIButton?
    
    var selectedVisibilityOption = 1
    private let visibilityOptions = ["public", "private"]
    
    private var titlePlaceholderLabel: UILabel!
    private var descriptionPlaceholderLabel: UILabel!
    private var hashtagPlaceholderLabel: UILabel!
    
    var selectedCategory: Categories?
    var selectedCommunity: Community?
    var communities: [Community] = []
    
    private var uploadTasks = [Int: URLSessionUploadTask]() // Track upload tasks by record ID
    private var uploadProgressHandlers = [Int: (Int) -> Void]()
    private var uploadSessions = [Int: URLSession]() // Track URLSession instances to invalidate them
    
    deinit {
        // Clean up all URL sessions
        for (_, session) in uploadSessions {
            session.invalidateAndCancel()
        }
        uploadSessions.removeAll()
        uploadTasks.removeAll()
        uploadProgressHandlers.removeAll()
    }
        
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Check for interrupted uploads
        checkForInterruptedUploads()
        
        //generate the video thumbnail and url for using it
        generateThumbnail()
        
        // Enable the interactive pop gesture
        self.navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        self.navigationController?.interactivePopGestureRecognizer?.delegate = self
        
        if let mediaURL = mediaURL {
            let metadata = recalculateVideoMetadata(for: mediaURL)
            videoDuration = metadata.duration
        }
        videoDurationLbl.text = formatDurationToTime(videoDuration ?? 0.0)
        
        setupPlaceholder()
        
        resetButton.isHidden = true
        resetThumbContView.isHidden = true
        
        // Setup keyboard dismissal
        setupKeyboardDismissalwithScroll()
    }
    
    private func setupKeyboardDismissalwithScroll() {
        // Add tap gesture to dismiss keyboard when tapping outside
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboards))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
        
        // Find and configure scroll view if it exists in the view hierarchy
        if let scrollView = findScrollView(in: view) {
            scrollView.keyboardDismissMode = .onDrag
        }
    }
    
    private func findScrollView(in view: UIView) -> UIScrollView? {
        if let scrollView = view as? UIScrollView {
            return scrollView
        }
        for subview in view.subviews {
            if let scrollView = findScrollView(in: subview) {
                return scrollView
            }
        }
        return nil
    }
    
    @objc private func dismissKeyboards() {
        view.endEditing(true)
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to Network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.tabBarController?.tabBar.isHidden = true
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        // Don't clean up if we're just pushing to another view controller
        // Only clean up if we're actually leaving (e.g., popping)
        if isMovingFromParent || isBeingDismissed {
            // Cancel all uploads and clean up sessions
            for (recordId, _) in uploadTasks {
                if let session = uploadSessions[recordId] {
                    session.invalidateAndCancel()
                }
            }
            uploadSessions.removeAll()
            uploadTasks.removeAll()
            uploadProgressHandlers.removeAll()
        }
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        
        // Clean up completed upload sessions
        let completedRecordIds = uploadSessions.keys.filter { !uploadTasks.keys.contains($0) }
        for recordId in completedRecordIds {
            if let session = uploadSessions.removeValue(forKey: recordId) {
                session.invalidateAndCancel()
            }
        }
    }
    
    
    private func checkForInterruptedUploads() {
        let realm = try! Realm()
        let interruptedUploads = realm.objects(MediaRecord.self)
            .filter("uploadStatus == %@", UploadStatuses.pendingUpload.rawValue)
        
        for record in interruptedUploads {
            // Mark as failed if last attempt was more than 1 hour ago
            if record.createdAt.timeIntervalSinceNow < -10800 {
                try! realm.write {
                    record.uploadStatus = UploadStatuses.failToUpload.rawValue
                    // Ensure expiration date is set
                    if record.expirationDate == nil {
                        record.expirationDate = Date().addingTimeInterval(7 * 24 * 60 * 60)
                }
            }
                // Ensure video is saved for retry
                ensureVideoSavedForRetry(item: record)
        }
        }
        
        // Clean up expired videos
        VideoFileManager.shared.cleanupExpiredVideos()
    }
    
    private func setupPlaceholder() {
        titleTextView.delegate = self
        descriptionTextView.delegate = self
        hashtagTextView.delegate = self

        // Create and configure title placeholder
        titlePlaceholderLabel = UILabel()
        titlePlaceholderLabel.attributedText = addAsterisk(text: "Write a title for your video")
        titlePlaceholderLabel.font = titleTextView.font
        titlePlaceholderLabel.textColor = .lightGray
        titlePlaceholderLabel.sizeToFit()
        titleTextView.addSubview(titlePlaceholderLabel)
        
        // Create and configure description placeholder
        descriptionPlaceholderLabel = UILabel()
        descriptionPlaceholderLabel.attributedText = addAsterisk(text: "Describe your video (max 400 chars)")
        descriptionPlaceholderLabel.font = descriptionTextView.font
        descriptionPlaceholderLabel.textColor = .lightGray
        descriptionPlaceholderLabel.sizeToFit()
        descriptionTextView.addSubview(descriptionPlaceholderLabel)
        
        // Create and configure hashtag placeholder
        hashtagPlaceholderLabel = UILabel()
        hashtagPlaceholderLabel.text = "Add hashtags (e.g., #example #tag)"
        hashtagPlaceholderLabel.font = hashtagTextView.font
        hashtagPlaceholderLabel.textColor = .lightGray
        hashtagPlaceholderLabel.sizeToFit()
        hashtagTextView.addSubview(hashtagPlaceholderLabel)
        
        videoTypeLbl.text = videoselectedSegment == 1 ? "Moods" : "Video"
        
        // Position placeholders
        updatePlaceholderPositions()
        
        // Initial visibility
        updatePlaceholderVisibility()
        
        self.getCommunities()
    }
    
    private func updatePlaceholderPositions() {
        let placeholderInsets = UIEdgeInsets(top: 8, left: 5, bottom: 0, right: 0)
        
        titlePlaceholderLabel.frame = CGRect(
            x: placeholderInsets.left,
            y: placeholderInsets.top,
            width: titleTextView.bounds.width - placeholderInsets.left - placeholderInsets.right,
            height: titlePlaceholderLabel.frame.height
        )
        
        descriptionPlaceholderLabel.frame = CGRect(
            x: placeholderInsets.left,
            y: placeholderInsets.top,
            width: descriptionTextView.bounds.width - placeholderInsets.left - placeholderInsets.right,
            height: descriptionPlaceholderLabel.frame.height
        )
        
        hashtagPlaceholderLabel.frame = CGRect(
            x: placeholderInsets.left,
            y: placeholderInsets.top,
            width: hashtagTextView.bounds.width - placeholderInsets.left - placeholderInsets.right,
            height: hashtagPlaceholderLabel.frame.height
        )
    }

    private func updatePlaceholderVisibility() {
        titlePlaceholderLabel.isHidden = !titleTextView.text.isEmpty
        descriptionPlaceholderLabel.isHidden = !descriptionTextView.text.isEmpty
        hashtagPlaceholderLabel.isHidden = !hashtagTextView.text.isEmpty
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updatePlaceholderPositions()
    }
    
    func getCommunities() {
        Loader.shared.showLoader(on: self.view)
        getAPIResponse(api: .communities, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print(response)
            
            do {
                let result = try JSONDecoder().decode(CommunitiesResponse.self, from: response)
                
                // Split data based on icon availability
                self.communities = result.communities
                if !self.communities.isEmpty {
                    self.selectedCommunity = self.communities[0]
                    self.selectedCommunityLbl.text = self.selectedCommunity?.name
                }
            } catch {
                print("Decoding error:", error.localizedDescription)
            }
        }
    }
    
    func addAsterisk(text: String) -> NSMutableAttributedString {
        let titleText = text
        let asterisk = "*"

        // Create an attributed string
        let attributedText = NSMutableAttributedString(string: titleText, attributes: [
            .font: UIFont.systemFont(ofSize: 16),
            .foregroundColor: UIColor.black
        ])

        // Add the asterisk with a baseline offset
        let asteriskAttributed = NSAttributedString(string: asterisk, attributes: [
            .font: UIFont.systemFont(ofSize: 16),
            .foregroundColor: UIColor.red,
            .baselineOffset: 4 // Adjust the value to position it higher
        ])

        // Append the asterisk to the title text
        attributedText.append(asteriskAttributed)

        // Set the attributed text to the label
        return attributedText
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func locationBtn(_ sender: UIButton) {
        guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "LocationVC") as? LocationVC else {return}
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func categoriesBtn(_ sender: UIButton) {
        self.view.endEditing(true)
        guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectCategoriesVC") as? SelectCategoriesVC else {return}
        vc.delegate = self
        vc.isVideosSelected = videoselectedSegment == 1 ? false : true
        vc.selectedCategory = self.selectedCategory
        vc.selectedCommunity = self.selectedCommunity
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        self.present(vc, animated: true)
    }
    
    @IBAction func comunitiesBtn(_ sender: UIButton) {
        self.view.endEditing(true)
        guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectCommunitiesViewController") as? SelectCommunitiesViewController else {return}
        vc.delegate = self
        vc.isVideosSelected = videoselectedSegment == 1 ? false : true
        vc.selectedCommunity = self.selectedCommunity
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        self.present(vc, animated: true)
    }
    
    @IBAction func visibilityBtn(_ sender: UIButton) {
        self.view.endEditing(true)
        guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectVisibilityVC") as? SelectVisibilityVC else {return}
        vc.delegate = self
        vc.currentSelection = selectedVisibilityLbl.text ?? "Visibility"
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        self.present(vc, animated: true)
    }
    
    // Action for picking a new thumbnail
    @IBAction func pickThumbnailButtonTapped(_ sender: UIButton) {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.sourceType = .photoLibrary
        imagePicker.allowsEditing = true
        present(imagePicker, animated: true)
    }
    
    // Action for resetting to the default thumbnail
    @IBAction func resetThumbnailButtonTapped(_ sender: UIButton) {
        videoThumbnailImg.image = defaultThumbnail
        selectedThumbnailURL = nil
        resetButton.isHidden = true
        resetThumbContView.isHidden = true
    }
    
    @IBAction func uploadBtn(_ sender: UIButton) {
        
        guard let _ = mediaURL, let thumbnailURL = defaultThumbnailURL else {
            print("Video or thumbnail not selected")
            showToast(message: "Video or thumbnail not selected", font: UIFont(name: "Lexend", size: 14) ?? .systemFont(ofSize: 14))
            return
        }
        
        guard titleTextView.text != "" && descriptionTextView.text != "" else {
            showToast(message: "Please add video title and description first", font: UIFont(name: "Lexend", size: 14) ?? .systemFont(ofSize: 14))
            print("Please add video title and description first")
            return
        }
        
        guard let thumbnailImage = videoThumbnailImg.image else {
            print("Thumbnail image not selected")
            showToast(message: "Thumbnail image not selected", font: UIFont(name: "Lexend", size: 14) ?? .systemFont(ofSize: 14))
            return
        }
        
        showUploadConfirmationPopup(thumbnailImage: thumbnailImage, thumbnailURL: thumbnailURL)
    }
    
    private func showUploadConfirmationPopup(thumbnailImage: UIImage, thumbnailURL: URL) {
        let videoType = videoselectedSegment == 1 ? "Mood" : "Long Video"
        
        let alertController = UIAlertController(
            title: "Confirm Upload",
            message: "This will be posted as a \(videoType)",
            preferredStyle: .alert
        )
        
        // Cancel action
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel) { _ in
            print("Upload cancelled by user")
        }
        
        // Proceed action
        let proceedAction = UIAlertAction(title: "Proceed", style: .default) { _ in
            self.settingUpThumbnailUpload(thumbnailImage: thumbnailImage, thumbnailURL: thumbnailURL)
        }
        
        alertController.addAction(cancelAction)
        alertController.addAction(proceedAction)
        
        // Optional: Make the proceed action stand out
        proceedAction.setValue(UIColor.systemBlue, forKey: "titleTextColor")
        
        present(alertController, animated: true, completion: nil)
    }
    
    @IBAction func setVideoTypeAction(_ sender: UIButton) {
        self.view.endEditing(true)
        guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectVisibilityVC") as? SelectVisibilityVC else { return }
        vc.selectionMode = .videoType
        vc.videoTypeDelegate = self
        vc.modalPresentationStyle = .overFullScreen
        vc.modalTransitionStyle = .crossDissolve
        vc.currentSelection = videoTypeLbl.text ?? "Moods"
        self.present(vc, animated: true)
    }
    
    //MARK: - Uploading Stuff
    
    //MARK: - Upload Thumbnail
    func settingUpThumbnailUpload(thumbnailImage: UIImage, thumbnailURL: URL) {
        let title = titleTextView.text!
        let description = descriptionTextView.text!
        let tags = hashtagTextView.text ?? ""
        let category = selectedCategory?.lang_key as? Int ?? 1
        let allowComments = allowCommentsSwicth.isOn
        let metadata = mediaURL.map { recalculateVideoMetadata(for: $0) }
        let duration = metadata?.duration ?? self.videoDuration ?? 0.0
        let privacy = selectedVisibilityLbl.text == "Public" || selectedVisibilityLbl.text == "Visibility" ? 0 : 1
        let isShort = videoselectedSegment == 1
        
        // Convert UIImage to Data
        guard let thumbnailData = thumbnailImage.jpegData(compressionQuality: 0.8) else {
            print("Failed to convert thumbnail image to data")
            return
        }
        
        do {
            let realm = try Realm()
            // Create the new MediaRecord object
            let item = MediaRecord()
            item.id = realm.generateID()
            item.serverId = 0
            item.title = title
            item.videoDescription = description
            item.duration = duration
            item.fileSizeBytes = metadata?.fileSizeBytes ?? 0
            item.UploadId = 0
            item.videoType = isShort ? 1 : 0
            item.thumbnailData = thumbnailData
            item.thumbnail = thumbnailURL.absoluteString
            // Store the actual file path for retry functionality
            item.filePath = mediaURL?.absoluteString ?? ""
            item.uploadStatus = 1
            item.createdAt = Date()
            // Set expiration date (1 week from now)
            item.expirationDate = Date().addingTimeInterval(7 * 24 * 60 * 60)
            
            // Save video file to persistent storage for retry
            if let mediaURL = mediaURL {
                if let persistentPath = VideoFileManager.shared.saveVideoForRetry(sourceURL: mediaURL, recordId: item.id) {
                    item.persistentFilePath = persistentPath
                }
            }
            
            self.saveToLocalDatabase(item)
            
            // Notify that upload is starting
            NotificationCenter.default.post(
                name: .uploadProgressUpdated,
                object: nil,
                userInfo: ["recordId": item.id, "message": "Initializing upload..."]
            )
            
            self.navigateToRecentUploadVC()
            
            // Upload thumbnail first
            getPresignUrlForThumbnail(title: title, thumbnailLocation: thumbnailURL, currentItem: item) { thumbnailDBURL in
                if let thumbnailDBURL = thumbnailDBURL {
                    // Call addImage API after uploading thumbnail
                    self.addImage(avatar: "", cover: thumbnailDBURL) { success in
                        if success {
                            // Upload video after thumbnail is uploaded and addImage is called
                            self.getPresignUrl(title: title, description: description, isShort: isShort, tags: tags, category: category, allowComments: allowComments, privacy: privacy, thumbnailLocation: URL(string: thumbnailDBURL)!, duration: duration, item: item)
                        } else {
                            print("Failed to upload thumbnail via addImage API")
                        }
                    }
                } else {
                    print("Failed to upload thumbnail")
                }
            }
        } catch let error {
            print("Error initializing Realm: \(error.localizedDescription)")
        }
    }

    private func recalculateVideoMetadata(for url: URL) -> (duration: Double, fileSizeBytes: Int64) {
        let asset = AVAsset(url: url)
        let durationSeconds = CMTimeGetSeconds(asset.duration)

        var fileSizeBytes: Int64 = 0
        if let fileSize = try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber {
            fileSizeBytes = fileSize.int64Value
        }

        return (duration: durationSeconds.isFinite ? durationSeconds : 0.0, fileSizeBytes: fileSizeBytes)
    }

    func getPresignUrlForThumbnail(title: String, thumbnailLocation: URL, currentItem: MediaRecord, completion: @escaping (String?) -> Void) {
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url/?file_type=image"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            let decoder = JSONDecoder()
            do {
                let response = try decoder.decode(PresignApiResponse.self, from: response)
                print("presignedURL for Thumbnail: \(response.presigned_url), urlForDB: \(response.url_for_db)")
                self.uploadFileToS3(url: response.presigned_url, path: thumbnailLocation.absoluteString, recordId: currentItem.id) { progress in
                    print("Thumbnail upload progress: \(progress)")
                } completion: { success in
                    if success {
                        completion(response.url_for_db)
                    } else {
                        completion(nil)
                    }
                }
            } catch {
                self.handleDecodingError(error)
                completion(nil)
            }
        }
    }
    
    func addImage(avatar: String, cover: String, completion: @escaping (Bool) -> Void) {
        let parameters = [
            "avatar": avatar,
            "cover": cover
        ]
        
        getAPIResponse(api: .avatarCoverBucket, querUrl: nil, parameter: parameters, urlEncoding: .default, jsonEncoding: nil, method: .post, header: getHeaderContent()) { response in
            print(response as Any)
            completion(true)
            
            print("Here image has been uplaoded successdfully")
        }
    }

    //MARK: - Upload Video
    func getPresignUrl(title: String, description: String, isShort: Bool, tags: String, category: Int, allowComments: Bool, privacy: Int, thumbnailLocation: URL, duration: Double, item: MediaRecord) {
        
        // Notify that we're initializing the upload
        NotificationCenter.default.post(
            name: .uploadProgressUpdated,
            object: nil,
            userInfo: ["recordId": item.id, "message": "Initializing upload..."]
        )
        
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url/?file_type=video"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            let decoder = JSONDecoder()
            do {
                let response = try decoder.decode(PresignApiResponse.self, from: response)
                print("Here the presign stuff is being done")
                print("presignedURL: \(response.presigned_url), urlForDB: \(response.url_for_db)")
                self.processSuccessfulUpload(response.presigned_url, item: item) { success in
                    if success {
                        //Do Something
                        let formattedDuration = self.formatDurationToHHMMSS(duration)
                        self.addVideo(title: title, description: description, isShort: isShort, tag: tags, category: category, allowComments: allowComments, privacy: privacy, videoLocation: response.url_for_db, thumbnailLocation: thumbnailLocation.absoluteString, duration: formattedDuration, item: item)
                    } else {
                        print("Failed to upload.")
                        DispatchQueue.main.async {
                            self.updateLocalDatabase(videoId: 0, recordId: item.id, status: .failToUpload)
                            // Ensure video is saved for retry on failure
                            self.ensureVideoSavedForRetry(item: item)
                        }
                    }
                }
            } catch {
                self.handleDecodingError(error)
            }
        }
    }
    
    func processSuccessfulUpload(_ apiResponse: String, item: MediaRecord, completion: @escaping (Bool) -> Void) {
        
        print("Selected Video Path: \(String(describing: mediaURL))")
        uploadFileToS3(url: apiResponse, path: mediaURL?.absoluteString ?? "", recordId: item.id) { percentage in
            print("Video upload progress: \(percentage)%")
            // Post notification for progress update (RecentUploadsVC will listen to this)
            NotificationCenter.default.post(
                name: .uploadProgressUpdated,
                object: nil,
                userInfo: ["recordId": item.id, "percentage": percentage]
            )
        } completion: { [weak self] success in
            if success {
                // Notify that we're finalizing the upload
                NotificationCenter.default.post(
                    name: .uploadProgressUpdated,
                    object: nil,
                    userInfo: ["recordId": item.id, "message": "Finalizing upload..."]
                )
            }
            completion(success)
        }
    }
    
    // MARK: - URLSessionTaskDelegate
    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        print("urlSessionDidFinishEvents")
    }
    
    // MARK: - URLSessionTaskDelegate for progress tracking
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return }
        let progress = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        let percentage = Int(progress * 100)
        
        // Print progress for all tasks
        print("📊 Upload progress: \(percentage)% (\(totalBytesSent)/\(totalBytesExpectedToSend) bytes)")
        
        // Find the recordId for this task by matching taskIdentifier
        let taskIdentifier = task.taskIdentifier
        if let (recordId, storedTask) = uploadTasks.first(where: { $0.value.taskIdentifier == taskIdentifier }) {
            // Post notification directly with percentage on main thread
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .uploadProgressUpdated,
                    object: nil,
                    userInfo: ["recordId": recordId, "percentage": percentage]
                )
                print("✅ Posted progress notification for recordId \(recordId): \(percentage)%")
            }
            
            // Also call stored progress callback if it exists
            if let handler = uploadProgressHandlers[recordId] {
            DispatchQueue.main.async {
                    handler(percentage)
            }
            }
        } else {
            print("⚠️ Could not find recordId for task with identifier: \(taskIdentifier)")
            print("📋 Current uploadTasks: \(uploadTasks.keys)")
        }
    }
    
//    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
//        let progress = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
//        let percentage = Int(progress * 100)
//        print("Upload progress: \(percentage)%")
//    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            print("❌ Upload failed with error: \(error)")
        } else {
            print("✅ Upload completed successfully")
        }
    }

    // This method might work better for some configurations
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        print("📨 Received data during upload")
    }
    
    func uploadFileToS3(url: String, path: String, recordId: Int, progressCallback: @escaping (Int) -> Void, completion: @escaping (Bool) -> Void) {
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
        sessionConfig.timeoutIntervalForRequest = 300
        sessionConfig.timeoutIntervalForResource = 3600
        sessionConfig.urlCache = nil // Disable caching to save memory
        let uploadSession = URLSession(configuration: sessionConfig, delegate: self, delegateQueue: OperationQueue.main)
        
        // Store session to invalidate later
        uploadSessions[recordId] = uploadSession
        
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
            
            // Remove the task and progress handler from tracking when complete
            DispatchQueue.main.async {
                self.uploadTasks.removeValue(forKey: recordId)
                self.uploadProgressHandlers.removeValue(forKey: recordId)
                // Invalidate and remove the session to free memory
                if let session = self.uploadSessions.removeValue(forKey: recordId) {
                    session.invalidateAndCancel()
                }
            }
            
            if let error = error {
                print("Error:", error)
                self.showToast(message: "Uploading Unsuccessful: \(error.localizedDescription)")
                completion(false)
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("Uploaded successfully.")
                completion(true)
            } else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                self.showToast(message: "Upload failed with status code: \(statusCode).")
                completion(false)
            }
        }
        
        // Store the task and progress handler for possible use
        uploadProgressHandlers[recordId] = progressCallback
        uploadTasks[recordId] = task
        task.resume()
    }
    
    // Helper function to format duration as hh:mm:ss if >= 1 hour, otherwise mm:ss
    private func formatDurationToHHMMSS(_ durationInSeconds: Double) -> String {
        let hours = Int(durationInSeconds) / 3600
        let minutes = (Int(durationInSeconds) % 3600) / 60
        let seconds = Int(durationInSeconds) % 60
        
        if hours > 0 {
            // Include hours if duration is 1 hour or more
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            // Exclude hours for durations less than 1 hour
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    func addVideo(title: String, description: String, isShort: Bool, tag: String, category: Int, allowComments: Bool, privacy: Int, videoLocation: String, thumbnailLocation: String, duration: String, item: MediaRecord) {
        
        // Convert parameters to application/x-www-form-urlencoded format
        let parameters = """
        title=\(title)&description=\(description)&is_short=\(isShort ? "true" : "false")&tags=\(tag)&category=\(category)&allow_comments=\(allowComments ? "true" : "false")&privacy=\(privacy)&video_location=\(videoLocation)&thumbnail_location=\(thumbnailLocation)&duration=\(duration)&community_id=\(selectedCommunity?.id ?? 0)
        """
        
        guard let postData = parameters.data(using: .utf8) else {
            print("Failed to encode parameters")
            return
        }

        // Set up the request
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: URL(string: Constants().kBaseURL + "/upload_bucket")!, timeoutInterval: Double.infinity)
        request.addValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpMethod = "POST"
        request.httpBody = postData

        // Make the request using URLSession
        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error: \(error.localizedDescription)")
                self.updateLocalDatabase(videoId: 0, recordId: item.id, status: .failToUpload)
                // Ensure video is saved for retry on failure
                self.ensureVideoSavedForRetry(item: item)
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse {
                print("HTTP Status Code: \(httpResponse.statusCode)")
            }
            
            if let data = data {
                do {
                    // Parse the JSON response
                    if let jsonResponse = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                       let videoId = jsonResponse["ID"] as? Int { // Extract "ID" from response
                        print("Video ID from API response: \(videoId)")
                        
                        // Update the local database with the parsed video ID
                        DispatchQueue.main.async {
                            self.updateLocalDatabase(videoId: videoId, recordId: item.id, status: .uploaded)
                        }
                    } else {
                        print("Failed to parse response or missing 'ID'")
                        DispatchQueue.main.async {
                            self.updateLocalDatabase(videoId: 0, recordId: item.id, status: .failToUpload)
                            // Ensure video is saved for retry on failure
                            self.ensureVideoSavedForRetry(item: item)
                        }
                    }
                } catch {
                    self.handleDecodingError(error)
                    DispatchQueue.main.async {
                        self.updateLocalDatabase(videoId: 0, recordId: item.id, status: .failToUpload)
                        // Ensure video is saved for retry on failure
                        self.ensureVideoSavedForRetry(item: item)
                    }
                }
            }
        }
        
        task.resume()
    }
    
    func generateThumbnail() {
        guard let url = mediaURL else {return}
        let asset = AVAsset(url: url)
        
        // Use AVAssetImageGenerator to create a thumbnail
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 500, height: 500)
        
        // Generate the thumbnail
        generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: CMTimeMake(value: 1, timescale: 1))]) { (time, image, actualTime, result, error) in
            if let image = image {
                // Convert the CGImage to UIImage and update the thumbnail image view on the main queue
                let uiImage = UIImage(cgImage: image)
                DispatchQueue.main.async {
                    print("thumbnail image had been set.")
                    self.videoThumbnailImg.image = uiImage
                    self.defaultThumbnail = uiImage
                    self.saveThumbnailImage(image: uiImage)
                }
            } else {
                print("Error generating thumbnail: \(String(describing: error))")
                print("thumbnail image failed to get.")
            }
        }
    }
    
    func saveThumbnailImage(image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 1.0) else { return }
        let tempDirectory = FileManager.default.temporaryDirectory
        let fileName = UUID().uuidString + ".jpg"
        let fileURL = tempDirectory.appendingPathComponent(fileName)
        
        do {
            try data.write(to: fileURL)
            self.defaultThumbnailURL = fileURL
        } catch {
            handleDecodingError(error)
        }
    }
    
    private func saveToLocalDatabase(_ videoEntry: MediaRecord) {
        let realm = try! Realm()
        try! realm.write {
            realm.add(videoEntry)
        }
        print("Video entry added to local database.")
    }

    private func updateLocalDatabase(videoId: Int, recordId: Int, status: UploadStatuses?) {
        let realm = try! Realm()
        if let videoEntry = realm.object(ofType: MediaRecord.self, forPrimaryKey: recordId) {
            try! realm.write {
                if let status = status {
                    videoEntry.serverId = videoId
                    videoEntry.uploadStatus = status.rawValue
                    
                    // If upload is successful, delete the persistent video file
                    if status == .uploaded {
                        VideoFileManager.shared.deleteVideoFileOnSuccess(for: recordId)
                        videoEntry.persistentFilePath = ""
                    }
                }
            }
            print("Video entry updated in local database.")
        }
    }
    
    /// Ensures video file is saved to persistent storage for retry
    private func ensureVideoSavedForRetry(item: MediaRecord) {
        // Only save if not already saved
        if item.persistentFilePath.isEmpty, let mediaURL = mediaURL {
            if let persistentPath = VideoFileManager.shared.saveVideoForRetry(sourceURL: mediaURL, recordId: item.id) {
                let realm = try! Realm()
                try! realm.write {
                    item.persistentFilePath = persistentPath
                }
            }
        }
    }

    private func navigateToRecentUploadVC() {
        if let recentUploadVC = storyboard?.instantiateViewController(withIdentifier: "RecentUploadsVC") as? RecentUploadsVC {
            recentUploadVC.uploadDelegate = self
            self.navigationController?.pushViewController(recentUploadVC, animated: true)
        }
    }
}

extension UploadVC: UploadMediaDelegate {
    func diduploadSuccessfully(success: Bool) {
        self.navigationController?.popToRootViewController(animated: true)
    }
    
    func didRequestRetryUpload(for record: MediaRecord) {
        print("didRequestRetryUpload")
    }
    
    func didRequestCancelUpload(for record: MediaRecord) {
        // Try to cancel active task first
        if let task = uploadTasks[record.id] {
            task.cancel()
            uploadTasks.removeValue(forKey: record.id)
        }
        
        // Update status regardless of whether task was found
        let realm = try! Realm()
        try! realm.write {
            if record.uploadStatus == UploadStatuses.pendingUpload.rawValue {
                record.uploadStatus = UploadStatuses.cancelled.rawValue
            } else {
                record.uploadStatus = UploadStatuses.failToUpload.rawValue
            }
        }
    }
    
    func didRequestDeleteUpload(for record: MediaRecord) {
        print("didRequestDeleteUpload")
    }
}

//Helper extension to append Data to Data
extension Data {
    mutating func append(_ string: String) {
        if let data = string.data(using: .utf8) {
            append(data)
        }
    }
}

extension UploadVC: UIGestureRecognizerDelegate {
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}

extension UploadVC: UITextViewDelegate {
    
    func textViewDidChange(_ textView: UITextView) {
        updatePlaceholderVisibility()
        
        if textView == descriptionTextView {
            // Limit the text to 400 characters
            let characterLimit = 400
            if textView.text.count > characterLimit {
                textView.text = String(textView.text.prefix(characterLimit))
                // Move cursor to end
                textView.selectedRange = NSRange(location: textView.text.count, length: 0)
            }
        }
    }
    
    func textViewDidBeginEditing(_ textView: UITextView) {
        if textView.textColor == .lightGray {
            textView.text = nil
            textView.textColor = .black
        }
    }

    func textViewDidEndEditing(_ textView: UITextView) {
//        if textView.text.isEmpty {
//            setPlaceholder(for: textView, text: "Your placeholder text")
//        }
    }
    
//    func setPlaceholder(for textView: UITextView, text: String) {
//        textView.attributedText = NSAttributedString(
//            string: text,
//            attributes: [
//                .foregroundColor: UIColor.lightGray,
//                .font: textView.font ?? UIFont.systemFont(ofSize: 16)
//            ]
//        )
//    }
}

extension UploadVC: SelectVisibilityDelegate {
    func didSelectVisibility(_ visibility: String) {
        print(visibility)
        selectedVisibilityLbl.text = visibility
    }
}

extension UploadVC: SelectCategoryDelegate {
    
    func didSelectCategory(_ category: Categories) {
        print("Selected Category: \(category)")
        self.selectedCategory = category
        selectedCategoryLbl.text = category.english
    }
}

extension UploadVC: SelectCommunityDelegate {
    func didSelectCommunity(_ community: Community) {
        print("Selected Community: \(community)")
        self.selectedCommunity = community
        selectedCommunityLbl.text = community.name
    }
}

extension UploadVC: SelectVideoTypeDelegate {
    func didSelectVideoType(_ type: String, segment: Int) {
        videoselectedSegment = segment
        videoTypeLbl.text = type
        print("Selected Video Type: \(type), Segment: \(segment)")
    }
}

extension UploadVC: UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    
    // UIImagePickerControllerDelegate - When user picks an image
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        dismiss(animated: true)

        if let pickedImage = info[.editedImage] as? UIImage {
            videoThumbnailImg.image = pickedImage
            resetButton.isHidden = false // Show the reset button
            resetThumbContView.isHidden = false
            
            // If you need the image URL
            if let imageURL = info[.imageURL] as? URL {
                selectedThumbnailURL = imageURL
                print("Selected Thumbnail URL: \(imageURL)")
            }
        }
    }

    // UIImagePickerControllerDelegate - When user cancels picking
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        dismiss(animated: true)
    }
}

