//
//  UploadService.swift
//  Qabeela
//
//  Created on 2025.
//

import UIKit
import Alamofire
import RealmSwift

/// Service class to handle video uploads - extracted from UploadVC for reusability
class UploadService: NSObject, URLSessionTaskDelegate, URLSessionDataDelegate {
    
    static let shared = UploadService()
    
    private var uploadTasks = [Int: URLSessionUploadTask]() // Track upload tasks by record ID
    private var progressCallbacks = [Int: (Int) -> Void]() // Track progress callbacks by record ID
    private var uploadSessions = [Int: URLSession]() // Track URLSession instances to invalidate them
    
    private override init() {
        super.init()
    }
    
    deinit {
        // Clean up all URL sessions
        for (_, session) in uploadSessions {
            session.invalidateAndCancel()
        }
        uploadSessions.removeAll()
        uploadTasks.removeAll()
        progressCallbacks.removeAll()
    }
    
    // MARK: - Public Upload Methods
    
    /// Retry upload for a failed MediaRecord
    func retryUpload(for record: MediaRecord, completion: @escaping (Bool) -> Void) {
        // Reset status to pending
        let realm = try! Realm()
        try! realm.write {
            record.uploadStatus = UploadStatuses.pendingUpload.rawValue
        }
        
        // Get the original file path from record
        guard let filePath = getFilePath(for: record) else {
            showError(message: "Original file not found")
            completion(false)
            return
        }
        
        // Get thumbnail URL
        guard let thumbnailURL = URL(string: record.thumbnail) else {
            showError(message: "Thumbnail URL not found")
            completion(false)
            return
        }
        
        // Start upload process
        startUploadProcess(for: record, filePath: filePath, thumbnailURL: thumbnailURL, completion: completion)
    }
    
    /// Start upload process for a MediaRecord
    func startUploadProcess(for record: MediaRecord, filePath: String, thumbnailURL: URL, completion: @escaping (Bool) -> Void) {
        postUploadMessage(recordId: record.id, message: "Preparing upload...")
        // Upload thumbnail first
        getPresignUrlForThumbnail(title: record.title, thumbnailLocation: thumbnailURL, currentItem: record) { [weak self] thumbnailDBURL in
            guard let self = self else { return }
            
            if let thumbnailDBURL = thumbnailDBURL {
                // Call addImage API after uploading thumbnail
                self.addImage(avatar: "", cover: thumbnailDBURL, recordId: record.id) { success in
                    if success {
                        // Upload video after thumbnail is uploaded
                        let tags = record.tags.joined(separator: " ")
                        let category = 1 // Default category, should be stored in record
                        let allowComments = true // Default, should be stored in record
                        let privacy = 0 // Default public, should be stored in record
                        let isShort = record.videoType == 1
                        
                        self.getPresignUrl(
                            title: record.title,
                            description: record.videoDescription,
                            isShort: isShort,
                            tags: tags,
                            category: category,
                            allowComments: allowComments,
                            privacy: privacy,
                            thumbnailLocation: URL(string: thumbnailDBURL)!,
                            duration: record.duration,
                            item: record,
                            completion: completion
                        )
                    } else {
                        self.postUploadMessage(recordId: record.id, message: "Upload failed while saving thumbnail.")
                        self.updateUploadStatus(recordId: record.id, status: .failToUpload)
                        completion(false)
                    }
                }
            } else {
                self.postUploadMessage(recordId: record.id, message: "Upload failed - could not start thumbnail upload.")
                self.updateUploadStatus(recordId: record.id, status: .failToUpload)
                completion(false)
            }
        }
    }
    
    // MARK: - Private Helper Methods

    private func postUploadMessage(recordId: Int, message: String) {
        NotificationCenter.default.post(
            name: .uploadProgressUpdated,
            object: nil,
            userInfo: ["recordId": recordId, "message": message]
        )
    }
    
    private func getFilePath(for record: MediaRecord) -> String? {
        // Try to get file path from record
        if !record.filePath.isEmpty {
            // Remove file:// prefix if present
            var path = record.filePath.replacingOccurrences(of: "file://", with: "")
            // Check if file exists
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
            // Try with file:// prefix
            if FileManager.default.fileExists(atPath: record.filePath) {
                return record.filePath
            }
        }
        return nil
    }
    
    private func getPresignUrlForThumbnail(title: String, thumbnailLocation: URL, currentItem: MediaRecord, completion: @escaping (String?) -> Void) {
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url/?file_type=image"
        
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(token)",
            "Content-Type": "application/json"
        ]
        
        AF.request(urlString, method: .get, headers: headers).responseData { [weak self] response in
            guard let self = self else { return }
            
            switch response.result {
            case .success(let data):
                let decoder = JSONDecoder()
                do {
                    let presignResponse = try decoder.decode(PresignApiResponse.self, from: data)
                    print("presignedURL for Thumbnail: \(presignResponse.presigned_url), urlForDB: \(presignResponse.url_for_db)")
                    
                    self.postUploadMessage(recordId: currentItem.id, message: "Uploading thumbnail...")
                    self.uploadFileToS3(
                        url: presignResponse.presigned_url,
                        path: thumbnailLocation.absoluteString,
                        recordId: currentItem.id,
                        progressCallback: { progress in
                            print("Thumbnail upload progress: \(progress)%")
                        },
                        completion: { success in
                            if success {
                                completion(presignResponse.url_for_db)
                            } else {
                                self.postUploadMessage(recordId: currentItem.id, message: "Thumbnail upload failed.")
                                completion(nil)
                            }
                        }
                    )
                } catch {
                    print("Error decoding presign response: \(error)")
                    self.postUploadMessage(recordId: currentItem.id, message: "Thumbnail upload failed.")
                    completion(nil)
                }
            case .failure(let error):
                print("Error getting presign URL: \(error)")
                self.postUploadMessage(recordId: currentItem.id, message: "Thumbnail upload failed.")
                completion(nil)
            }
        }
    }
    
    private func addImage(avatar: String, cover: String, recordId: Int, completion: @escaping (Bool) -> Void) {
        let parameters = [
            "avatar": avatar,
            "cover": cover
        ]
        
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(token)",
            "Content-Type": "application/x-www-form-urlencoded"
        ]
        
        AF.request(
            Constants().kBaseURL + "/avatar_cover_bucket",
            method: .post,
            parameters: parameters,
            encoding: URLEncoding.default,
            headers: headers
        ).responseData { response in
            switch response.result {
            case .success:
                print("Image uploaded successfully")
                completion(true)
            case .failure(let error):
                print("Error uploading image: \(error)")
                self.postUploadMessage(recordId: recordId, message: "Upload failed while saving thumbnail.")
                completion(false)
            }
        }
    }
    
    private func getPresignUrl(
        title: String,
        description: String,
        isShort: Bool,
        tags: String,
        category: Int,
        allowComments: Bool,
        privacy: Int,
        thumbnailLocation: URL,
        duration: Double,
        item: MediaRecord,
        completion: @escaping (Bool) -> Void
    ) {
        // Notify that we're initializing the upload
        NotificationCenter.default.post(
            name: .uploadProgressUpdated,
            object: nil,
            userInfo: ["recordId": item.id, "message": "Initializing upload..."]
        )
        
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url/?file_type=video"
        
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [
            "Authorization": "Bearer \(token)",
            "Content-Type": "application/json"
        ]
        
        AF.request(urlString, method: .get, headers: headers).responseData { [weak self] response in
            guard let self = self else { return }
            
            switch response.result {
            case .success(let data):
                let decoder = JSONDecoder()
                do {
                    let presignResponse = try decoder.decode(PresignApiResponse.self, from: data)
                    print("presignedURL: \(presignResponse.presigned_url), urlForDB: \(presignResponse.url_for_db)")
                    
                    // Get file path from record
                    guard let filePath = self.getFilePath(for: item) else {
                        self.postUploadMessage(recordId: item.id, message: "Upload failed - video file not found.")
                        self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                        completion(false)
                        return
                    }
                    
                    self.postUploadMessage(recordId: item.id, message: "Uploading video...")
                    self.uploadFileToS3(
                        url: presignResponse.presigned_url,
                        path: filePath,
                        recordId: item.id,
                        progressCallback: { progress in
                            print("Video upload progress: \(progress)%")
                            // Post notification for progress update
                            NotificationCenter.default.post(
                                name: .uploadProgressUpdated,
                                object: nil,
                                userInfo: ["recordId": item.id, "percentage": progress]
                            )
                        },
                        completion: { success in
                            if success {
                                // Notify that we're finalizing the upload
                                NotificationCenter.default.post(
                                    name: .uploadProgressUpdated,
                                    object: nil,
                                    userInfo: ["recordId": item.id, "message": "Finalizing upload..."]
                                )
                                self.addVideo(
                                    title: title,
                                    description: description,
                                    isShort: isShort,
                                    tag: tags,
                                    category: category,
                                    allowComments: allowComments,
                                    privacy: privacy,
                                    videoLocation: presignResponse.url_for_db,
                                    thumbnailLocation: thumbnailLocation.absoluteString,
                                    duration: "\(duration)",
                                    item: item,
                                    completion: completion
                                )
                            } else {
                                self.postUploadMessage(recordId: item.id, message: "Upload failed - connection issue.")
                                self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                                completion(false)
                            }
                        }
                    )
                } catch {
                    print("Error decoding presign response: \(error)")
                    self.postUploadMessage(recordId: item.id, message: "Upload failed - could not start upload.")
                    self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                    completion(false)
                }
            case .failure(let error):
                print("Error getting presign URL: \(error)")
                self.postUploadMessage(recordId: item.id, message: "Upload failed - could not start upload.")
                self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                completion(false)
            }
        }
    }
    
    func uploadFileToS3(url: String, path: String, recordId: Int, progressCallback: @escaping (Int) -> Void, completion: @escaping (Bool) -> Void) {
        // Handle different path formats
        var filePath = path
        if filePath.hasPrefix("file://") {
            filePath = String(filePath.dropFirst(7)) // Remove "file://" prefix
        }
        
        // Try to create URL from path
        var fileURL: URL
        if filePath.hasPrefix("/") {
            // Absolute path
            fileURL = URL(fileURLWithPath: filePath)
        } else {
            // Try as URL string first
            if let url = URL(string: path) {
                fileURL = url
            } else {
                fileURL = URL(fileURLWithPath: filePath)
            }
        }
        
        // Check if file exists
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            showError(message: "File does not exist at path: \(fileURL.path)")
            postUploadMessage(recordId: recordId, message: "Upload failed - file not found.")
            completion(false)
            return
        }
        
        // Create a custom URL session with a delegate to track progress
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = 300 // 5 minutes
        sessionConfig.timeoutIntervalForResource = 3600 // 1 hour for large files
        sessionConfig.allowsCellularAccess = true
        sessionConfig.urlCache = nil // Disable caching to save memory
        sessionConfig.requestCachePolicy = .reloadIgnoringLocalCacheData
        
        let uploadSession = URLSession(configuration: sessionConfig, delegate: self, delegateQueue: OperationQueue.main)
        
        // Store session to invalidate later
        uploadSessions[recordId] = uploadSession
        
        // Prepare the request
        guard let uploadURL = URL(string: url) else {
            showError(message: "Invalid URL.")
            completion(false)
            return
        }
        
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 3600 // 1 hour timeout
        
        // Store progress callback
        progressCallbacks[recordId] = progressCallback
        
        // Create the upload task using `upload(for:fromFile:)`
        let task = uploadSession.uploadTask(with: request, fromFile: fileURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            // Remove the task and callback from tracking when complete
            DispatchQueue.main.async {
                self.uploadTasks.removeValue(forKey: recordId)
                self.progressCallbacks.removeValue(forKey: recordId)
                // Invalidate and remove the session to free memory
                if let session = self.uploadSessions.removeValue(forKey: recordId) {
                    session.invalidateAndCancel()
                }
            }
            
            if let error = error {
                print("Upload Error: \(error)")
                self.showError(message: "Uploading Unsuccessful: \(error.localizedDescription)")
                completion(false)
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("Uploaded successfully.")
                completion(true)
            } else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                self.showError(message: "Upload failed with status code: \(statusCode).")
                completion(false)
            }
        }
        
        // Store the task for possible cancellation
        uploadTasks[recordId] = task
        task.resume()
    }
    
    private func addVideo(
        title: String,
        description: String,
        isShort: Bool,
        tag: String,
        category: Int,
        allowComments: Bool,
        privacy: Int,
        videoLocation: String,
        thumbnailLocation: String,
        duration: String,
        item: MediaRecord,
        completion: @escaping (Bool) -> Void
    ) {
        // Convert parameters to application/x-www-form-urlencoded format
        let parameters = """
        title=\(title)&description=\(description)&is_short=\(isShort ? "true" : "false")&tags=\(tag)&category=\(category)&allow_comments=\(allowComments ? "true" : "false")&privacy=\(privacy)&video_location=\(videoLocation)&thumbnail_location=\(thumbnailLocation)&duration=\(duration)&community_id=0
        """
        
        guard let postData = parameters.data(using: .utf8) else {
            print("Failed to encode parameters")
            completion(false)
            return
        }
        
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        var request = URLRequest(url: URL(string: Constants().kBaseURL + "/upload_bucket")!, timeoutInterval: 60)
        request.addValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpMethod = "POST"
        request.httpBody = postData
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Error: \(error.localizedDescription)")
                self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                completion(false)
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse {
                print("HTTP Status Code: \(httpResponse.statusCode)")
            }
            
            if let data = data {
                do {
                    if let jsonResponse = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                       let videoId = jsonResponse["ID"] as? Int {
                        print("Video ID from API response: \(videoId)")
                        
                        DispatchQueue.main.async {
                            self.updateUploadStatus(recordId: item.id, videoId: videoId, status: .uploaded)
                        }
                        completion(true)
                    } else {
                        print("Failed to parse response or missing 'ID'")
                        DispatchQueue.main.async {
                            self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                        }
                        completion(false)
                    }
                } catch {
                    print("Error parsing response: \(error)")
                    DispatchQueue.main.async {
                        self.updateUploadStatus(recordId: item.id, status: .failToUpload)
                    }
                    completion(false)
                }
            }
        }
        
        task.resume()
    }
    
    // MARK: - URLSessionTaskDelegate
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        let progress = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        let percentage = Int(progress * 100)
        
        // Find which task this belongs to by matching taskIdentifier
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
            if let callback = progressCallbacks[recordId] {
                DispatchQueue.main.async {
                    callback(percentage)
                }
            }
        } else {
            print("⚠️ Could not find recordId for task with identifier: \(taskIdentifier)")
            print("📋 Current uploadTasks: \(uploadTasks.keys)")
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            print("❌ Upload failed with error: \(error)")
        } else {
            print("✅ Upload completed successfully")
        }
    }
    
    // MARK: - Helper Methods
    
    private func updateUploadStatus(recordId: Int, videoId: Int = 0, status: UploadStatuses) {
        let realm = try! Realm()
        if let videoEntry = realm.object(ofType: MediaRecord.self, forPrimaryKey: recordId) {
            let title = videoEntry.title
            try! realm.write {
                videoEntry.serverId = videoId
                videoEntry.uploadStatus = status.rawValue
            }
            print("Video entry updated in local database.")
            
            if status == .uploaded {
                let message = title.isEmpty ? "Video uploaded successfully" : "\(title) uploaded successfully"
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: .uploadCompleted,
                        object: nil,
                        userInfo: ["message": message]
                    )
                }
            }
        }
    }
    
    func cancelUpload(for recordId: Int) {
        if let task = uploadTasks[recordId] {
            task.cancel()
            uploadTasks.removeValue(forKey: recordId)
            progressCallbacks.removeValue(forKey: recordId)
        }
        // Invalidate and remove the session
        if let session = uploadSessions.removeValue(forKey: recordId) {
            session.invalidateAndCancel()
        }
    }
    
    func cancelAllUploads() {
        // Cancel all tasks
        for (_, task) in uploadTasks {
            task.cancel()
        }
        uploadTasks.removeAll()
        progressCallbacks.removeAll()
        
        // Invalidate all sessions
        for (_, session) in uploadSessions {
            session.invalidateAndCancel()
        }
        uploadSessions.removeAll()
    }
    
    private func showError(message: String) {
        DispatchQueue.main.async {
            // Post notification for error display
            NotificationCenter.default.post(name: NSNotification.Name("UploadError"), object: nil, userInfo: ["message": message])
        }
    }
}

extension Notification.Name {
    static let uploadProgressUpdated = Notification.Name("uploadProgressUpdated")
    static let uploadCompleted = Notification.Name("uploadCompleted")
}

