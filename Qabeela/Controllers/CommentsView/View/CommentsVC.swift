//
//  CommentsVC.swift
//  Qabeela
//
//  Created by macbook pro on 19/07/2024.
//

import UIKit
import Photos

protocol CommentsVCDelegate {
    func didSentComment(commentCount: Int, videoID: Int)
}

class CommentsVC: QabeelaBaseViewController, UIGestureRecognizerDelegate {
    
    @IBOutlet weak var popupContView: UIView!
    @IBOutlet weak var commentsTbl: UITableView!
    @IBOutlet weak var commentTextField: UITextField!
    @IBOutlet weak var totalComments: UILabel!
    @IBOutlet weak var noCommentsLbl: UILabel!
    @IBOutlet weak var chatBottomUserImg: UIImageView!
    @IBOutlet weak var sendBtnImg: UIImageView!
    @IBOutlet weak var mediaContVieW: UIView!
    @IBOutlet weak var pickedMediaImg: UIImageView!
    
    var comments: [Comment] = []
    var commentItems = [CommentItem]()
    var currentVideoId = 0
    
    var isReplying = false
    var replyToCommentID: Int?
    var selectedImage: UIImage?
    
    var uploadSession: URLSession?
    var selectedImagePath: String?
    var selectedVideoURL: URL?
    
    var currentUploadIndexPath: IndexPath?
    var progressCallback: ((Int) -> Void)?
    var currentUploadTask: URLSessionUploadTask?
    
    var commentsDelegate: CommentsVCDelegate?
    
    private var longPressRecognizer: UILongPressGestureRecognizer?
    
    private var loggedInUserId: Int {
        return UserDefaults.standard.value(forKey: Constants().kUserID) as? Int ?? 0
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set background to clear for transparent popup
        view.backgroundColor = .clear
        
        mediaContVieW.isHidden = true
        noCommentsLbl.isHidden = true
        commentTextField.delegate = self
        commentsTbl.delegate = self
        commentsTbl.dataSource = self
        commentsTbl.register(UINib(nibName: "CommentsVCTableVCell", bundle: .main), forCellReuseIdentifier: "CommentsVCTableVCell")
        configureGestureRecognizers()
        self.getComments(videoId: currentVideoId)
        
        if let avatarURL = UserDefaults.standard.value(forKey: Constants().kAvatar) as? String {
            let imgURL = URL(string: avatarURL)
            chatBottomUserImg.sd_setImage(with: imgURL, placeholderImage: UIImage(named: "profilePlaceholder"))
        }
        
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
        self.getComments(videoId: currentVideoId)
        
        if let avatarURL = UserDefaults.standard.value(forKey: Constants().kAvatar) as? String {
            let imgURL = URL(string: avatarURL)
            chatBottomUserImg.sd_setImage(with: imgURL, placeholderImage: UIImage(named: "profilePlaceholder"))
        }
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        self.comments.removeAll()
    }
    
    func getComments(videoId: Int, showLoader: Bool = true) {
        Loader.shared.showLoader(on: self.popupContView)
        let urlString = "\(Constants().kBaseURL1)" + "/api/comments?video_id=\(videoId)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            do {
                self.comments = try JSONDecoder().decode([Comment].self, from: response)
                self.totalComments.text = self.formatNumbers(self.comments.count)
                if self.comments.count > 0 {
                    self.noCommentsLbl.isHidden = true
                } else {
                    self.noCommentsLbl.isHidden = false
                }
                DispatchQueue.main.async {
                    self.flattenComments(comments: self.comments)
                    self.commentsTbl.reloadData()
                }
                self.commentsDelegate?.didSentComment(commentCount: self.comments.count, videoID: videoId)
            } catch {
                print("Error decoding JSON: \(error)")
                self.noCommentsLbl.isHidden = false
            }
        }
    }
    
    func addAComment(videoId: Int, userId: Int, text: String, commentId: Int = 0, filePath: String?, atIndexPath: IndexPath, tempCommentsId: Int) {
        
        var urlString = ""
        if commentId == 0 {
            if selectedImage != nil {
                urlString = "\(Constants().kBaseURL1)" + "/api/comments?user_id=\(userId)&video_id=\(videoId)&text=\(text)&file_path=\(filePath ?? "")"
            } else {
                urlString = "\(Constants().kBaseURL1)" + "/api/comments?user_id=\(userId)&video_id=\(videoId)&text=\(text)"
            }
        } else {
            if selectedImage != nil {
                urlString = "\(Constants().kBaseURL1)" + "/api/comments?user_id=\(userId)&video_id=\(videoId)&text=\(text)&comment_id=\(commentId)&file_path=\(filePath ?? "")&comment_id=\(commentId)"
            } else {
                urlString = "\(Constants().kBaseURL1)" + "/api/comments?user_id=\(userId)&video_id=\(videoId)&text=\(text)&comment_id=\(commentId)"
            }
        }
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            print(response as Any)
            self.parseCommentsAPIResponse(jsonData: response, atIndexPath: atIndexPath, tempCommentsId: tempCommentsId, videoId: videoId)
        }
    }
    
    func parseCommentsAPIResponse(jsonData: Data, atIndexPath: IndexPath, tempCommentsId: Int, videoId: Int) {
        do {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            
            let topLevelResponse = try JSONSerialization.jsonObject(with: jsonData, options: []) as? [String: Any]
            
            if let isAbusive = topLevelResponse?["abusive"] as? Bool, isAbusive {
                let message = topLevelResponse?["message"] as? String ?? "Your comment contains abusive words and was not posted."
                
                DispatchQueue.main.async {
                    self.commentsTbl.performBatchUpdates({
                        self.commentItems.remove(at: atIndexPath.item)
                        self.commentsTbl.deleteRows(at: [atIndexPath], with: .automatic)
                    }, completion: { _ in  // Explicitly label the completion parameter
                        self.totalComments.text = self.formatNumbers(self.commentItems.count)
                    })
                    
                    self.showToast(message: message)
                }
                
                return
            }
            
            if let commentsList = topLevelResponse?["comments_list"] as? [[String: Any]] {
                let commentsData = try JSONSerialization.data(withJSONObject: commentsList, options: [])
                let newComments = try decoder.decode([Comment].self, from: commentsData)
                
                DispatchQueue.main.async {
                    // Update the specific comment/reply that was just posted
                    if let updatedComment = newComments.first(where: { $0.localId == tempCommentsId || ($0.text == self.commentItems[atIndexPath.row].comment.text && $0.userId == self.commentItems[atIndexPath.row].comment.userId) }) {
                        // Update in comments array
                        if let index = self.comments.firstIndex(where: { $0.localId == tempCommentsId }) {
                            self.comments[index] = updatedComment
                        } else {
                            self.comments = newComments
                        }
                        
                        // Update commentItems
                        if atIndexPath.row < self.commentItems.count {
                            if self.commentItems[atIndexPath.row].type == .comment {
                                self.commentItems[atIndexPath.row].comment = updatedComment
                            } else if let reply = self.commentItems[atIndexPath.row].reply,
                                      let updatedReply = updatedComment.replies?.first(where: { $0.localId == reply.localId }) {
                                self.commentItems[atIndexPath.row].reply = updatedReply
                            }
                            
                            // Animate the update
                            self.commentsTbl.performBatchUpdates({
                                self.commentsTbl.reloadRows(at: [atIndexPath], with: .fade)
                            }, completion: nil)
                        } else {
                            // Fallback to full reload if index is out of bounds
                            self.comments = newComments
                            self.flattenComments(comments: self.comments)
                            self.commentsTbl.reloadData()
                        }
                    } else {
                        // If we can't find the specific comment, do a full refresh
                        self.comments = newComments
                        self.flattenComments(comments: self.comments)
                        self.commentsTbl.reloadData()
                    }
                    
                    self.totalComments.text = self.formatNumbers(self.comments.count)
                    self.noCommentsLbl.isHidden = !self.comments.isEmpty
                }
                
                // Reset state
                self.isReplying = false
                self.replyToCommentID = nil
                self.mediaContVieW.isHidden = true
                self.selectedImage = nil
                
                commentsDelegate?.didSentComment(commentCount: self.comments.count, videoID: videoId)
            } else {
                handleFailedComment(at: atIndexPath)
            }
        } catch {
            self.handleDecodingError(error)
            handleFailedComment(at: atIndexPath)
        }
    }
    
    private func handleFailedComment(at indexPath: IndexPath) {
        if let cell = commentsTbl.cellForRow(at: indexPath) as? CommentsVCTableVCell {
            cell.timeLbl.text = "Failed to send"
            cell.timeLbl.textColor = .red
            cell.likesAndReplyCont.isHidden = true
        }
    }

    func flattenComments(comments: [Comment]) {
        commentItems.removeAll()
        for comment in comments {
            // Add the comment itself
            let commentItem = CommentItem(type: .comment, comment: comment, reply: nil)
            commentItems.append(commentItem)
            
            // Add each reply
            if let replies = comment.replies {
                for reply in replies {
                    let replyItem = CommentItem(type: .reply, comment: comment, reply: reply)
                    commentItems.append(replyItem)
                }
            }
        }
    }
    
    @IBAction func sendComment(_ sender: UIButton) {
        self.view.endEditing(true)
        guard let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int else { return }
        guard let text = commentTextField.text, !text.isEmpty else {
            showToast(message: "Please write something first")
            return
        }
        
        let tempCommentId = Int(Date().timeIntervalSince1970)
        let fileLink: String?
        let mediaType: String?
        
        if let image = selectedImage {
            fileLink = "pending-upload://image"
            mediaType = "image"
        } else if let videoURL = selectedVideoURL {
            if !isVideoFileSizeValid(videoURL: videoURL) {
                showToast(message: "Video size exceeds the maximum limit (50MB).")
                return
            }
            fileLink = "pending-upload://video"
            mediaType = "video"
        } else {
            fileLink = nil
            mediaType = nil
        }
        
        let tempCommentsID = Int(Date().timeIntervalSince1970)
        let indexPath: IndexPath
        
        if isReplying, let replyToCommentID = replyToCommentID {
            let newReply = Reply(
                localId: tempCommentsID,
                id: 0,
                userId: userId,
                videoId: currentVideoId,
                postId: 0,
                text: text,
                time: String(Int(Date().timeIntervalSince1970)),
                commentId: replyToCommentID,
                fileLink: fileLink,
                username: UserDefaults.standard.string(forKey: Constants().kUserName) ?? "",
                avatar: UserDefaults.standard.string(forKey: Constants().kAvatar) ?? "",
                isLiked: 0
            )
            addReply(newReply, toCommentWithId: replyToCommentID)
            
            if let insertIndex = commentItems.firstIndex(where: { $0.reply?.localId == newReply.localId }) {
                indexPath = IndexPath(row: insertIndex, section: 0)
            } else {
                indexPath = IndexPath(row: commentItems.count - 1, section: 0)
            }
        } else {
            let newComment = Comment(
                localId: tempCommentsID,
                id: 0,
                userId: userId,
                videoId: currentVideoId,
                postId: 0,
                activityId: 0,
                text: text,
                time: Int(Date().timeIntervalSince1970),
                likes: 0,
                dislikes: 0,
                fileLink: fileLink,
                username: UserDefaults.standard.string(forKey: Constants().kUserName) ?? "",
                avatar: UserDefaults.standard.string(forKey: Constants().kAvatar) ?? "",
                isLiked: 0,
                isDisliked: 0,
                replies: []
            )
            addComment(newComment)
            indexPath = IndexPath(row: commentItems.count - 1, section: 0)
        }
        
        if let mediaType = mediaType {
            uploadMediaAndPostComment(mediaType: mediaType,
                                      tempCommentId: tempCommentId,
                                      text: text,
                                      replyTo: replyToCommentID,
                                      userId: userId,
                                      atIndexPath: indexPath)
        } else {
            addAComment(videoId: currentVideoId,
                        userId: userId,
                        text: text,
                        commentId: replyToCommentID ?? 0,
                        filePath: fileLink,
                        atIndexPath: indexPath,
                        tempCommentsId: tempCommentId)
        }
        commentTextField.text = ""
    }
    
    func uploadMediaAndPostComment(mediaType: String, tempCommentId: Int, text: String, replyTo: Int?, userId: Int, atIndexPath: IndexPath) {
        getPresignUrl(type: mediaType, commentID: replyTo ?? 0, userId: userId, text: text, atIndexPath: atIndexPath, tempCommentsId: tempCommentId)
    }
    
    func addReply(_ reply: Reply, toCommentWithId parentCommentId: Int) {
        // Find parent comment
        guard let parentIndex = comments.firstIndex(where: { $0.id == parentCommentId }) else { return }

        // Add reply to the parent comment's replies array
        if comments[parentIndex].replies == nil {
            comments[parentIndex].replies = []
        }
        comments[parentIndex].replies?.append(reply)

        // Find the correct position to insert reply in `commentItems`
        // Find the last reply for this comment, or insert right after the comment
        var insertIndex = -1
        var foundParentComment = false
        
        for (index, item) in commentItems.enumerated() {
            if item.type == .comment && item.comment.id == parentCommentId {
                foundParentComment = true
                // Start looking for the last reply after this comment
                insertIndex = index + 1
            } else if foundParentComment && item.type == .reply && item.reply?.commentId == parentCommentId {
                // Update insert index to be after this reply
                insertIndex = index + 1
            } else if foundParentComment && item.type == .comment {
                // We've passed all replies for this comment, stop here
                break
            }
        }
        
        // If parent comment not found, append at end
        if insertIndex == -1 {
            insertIndex = commentItems.count
        }

        // Update flattened array with reply
        let replyItem = CommentItem(type: .reply, comment: comments[parentIndex], reply: reply)
        let indexPath = IndexPath(row: insertIndex, section: 0)
        
        // Animate insertion
        UIView.animate(withDuration: 0.2, animations: {
            self.commentsTbl.performBatchUpdates({
                self.commentItems.insert(replyItem, at: insertIndex)
                self.commentsTbl.insertRows(at: [indexPath], with: .fade)
            }, completion: { [weak self] _ in
                guard let self else { return }
                // Scroll to show new reply with smooth animation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.scrollToBottom(animated: true)
                }
            })
        })
    }
    
    func addComment(_ comment: Comment) {
        // Add to main comments array
        comments.append(comment)

        // Flatten into commentItems array
        let commentItem = CommentItem(type: .comment, comment: comment, reply: nil)
        let insertIndex = commentItems.count
        commentItems.append(commentItem)

        // Animate insertion
        let indexPath = IndexPath(row: insertIndex, section: 0)
        UIView.animate(withDuration: 0.3, animations: {
            self.commentsTbl.performBatchUpdates({
                self.commentsTbl.insertRows(at: [indexPath], with: .fade)
            }, completion: { [weak self] _ in
                guard let self else { return }
                // Scroll to bottom with smooth animation
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.scrollToBottom(animated: true)
                }
            })
        })
    }
    
    // Helper to check video file size
    func isVideoFileSizeValid(videoURL: URL) -> Bool {
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: videoURL.path)[.size] as? Int64) ?? 0
        let fileSizeMB = Double(fileSize) / (1024 * 1024)
        return fileSizeMB <= 50 // 50MB limit
    }

    // Helper to generate thumbnail for video
    func generateThumbnailForVideo(url: URL) -> UIImage? {
        let asset = AVAsset(url: url)
        let assetImgGenerate = AVAssetImageGenerator(asset: asset)
        assetImgGenerate.appliesPreferredTrackTransform = true
        let time = CMTime(seconds: 1, preferredTimescale: 30)
        if let cgImage = try? assetImgGenerate.copyCGImage(at: time, actualTime: nil) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }
    
    func getPresignUrl(type: String, commentID: Int, userId: Int, text: String, atIndexPath: IndexPath, tempCommentsId: Int) {
        
        let urlString = Constants().kBaseURL1 + "/generate-presigned-url?file_type=\(type)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            let decoder = JSONDecoder()
            do {
                let response = try decoder.decode(PresignApiResponse.self, from: response)
                print("presignedURL: \(response.presigned_url), urlForDB: \(response.url_for_db)")
                self.processSuccessfulUpload(response.presigned_url, atIndexPath: atIndexPath) { success in
                    if success {
                        self.addCommentsBucket(userId: userId, videoId: self.currentVideoId, text: text, filePath: response.url_for_db, commentId: commentID, atIndexPath: atIndexPath, tempCommentsId: tempCommentsId)
                    } else {
                        print("Failed to upload.")
                        DispatchQueue.main.async {
                            // Update the label to show "Sending..."
                            if let cell = self.commentsTbl.cellForRow(at: atIndexPath) as? CommentsVCTableVCell {
                                cell.timeLbl.text = "Failed to send"
                                cell.timeLbl.textColor = .red
                                cell.likesAndReplyCont.isHidden = true
                            }
                        }
                    }
                }
            } catch {
                print("Failed to parse API response: \(error.localizedDescription)")
                DispatchQueue.main.async {
                // Update the label to show "Sending..."
                    if let cell = self.commentsTbl.cellForRow(at: atIndexPath) as? CommentsVCTableVCell {
                        cell.timeLbl.text = "Failed to send"
                        cell.timeLbl.textColor = .red
                        cell.likesAndReplyCont.isHidden = true
                    }
                }
            }
        }
    }
    
    func addCommentsBucket(userId: Int, videoId: Int, text: String, filePath: String, commentId: Int, atIndexPath: IndexPath, tempCommentsId: Int) {
        
        var urlString = ""
        if isReplying {
            urlString = Constants().kBaseURL1 + "/api/comments_bucket?user_id=\(userId)&video_id=\(videoId)&text=\(text)&file_path=\(filePath)&comment_id=\(commentId)"
        } else {
            urlString = Constants().kBaseURL1 + "/api/comments_bucket?user_id=\(userId)&video_id=\(videoId)&text=\(text)&file_path=\(filePath)"
        }
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent()) { response in
            print(response as Any)
            
            self.parseCommentsAPIResponse(jsonData: response, atIndexPath: atIndexPath, tempCommentsId: tempCommentsId, videoId: videoId)
        }
    }
    
    @IBAction func addMediaAction(_ sender: UIButton) {
        pickAvatarImage()
    }
    
    @IBAction func removeSelectedMedia(_ sender: UIButton) {
        selectedImage = nil
        mediaContVieW.isHidden = true
    }
    
    func pickAvatarImage() {
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.sourceType = .photoLibrary
        imagePicker.allowsEditing = true
        imagePicker.mediaTypes = ["public.image", "public.movie"]
        present(imagePicker, animated: true, completion: nil)
    }
    
    @IBAction func closeBtn(_ sender: UIButton) {
        self.dismiss(animated: true)
    }
    
    //Helper function to get the current time as a String
    func getCurrentTime() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: Date())
    }
    
    func scrollToBottom(animated: Bool) {
        let indexPath = IndexPath(row: commentItems.count - 1, section: 0)
        commentsTbl.scrollToRow(at: indexPath, at: .bottom, animated: animated)
    }
    
    private func configureGestureRecognizers() {
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleCommentLongPress(_:)))
        longPress.minimumPressDuration = 0.4
        longPress.delaysTouchesBegan = false
        longPress.cancelsTouchesInView = false
        // Allow long press to work alongside table view scrolling
        longPress.delegate = self
        commentsTbl.addGestureRecognizer(longPress)
        longPressRecognizer = longPress
    }
    
    // MARK: - UIGestureRecognizerDelegate
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Allow long press to work alongside table view pan gesture
        return true
    }
    
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        // Don't require failure of other gestures
        return false
    }
    
    @objc private func handleCommentLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        
        let location = gesture.location(in: commentsTbl)
        guard let indexPath = commentsTbl.indexPathForRow(at: location) else { return }
        
        guard indexPath.row >= 0 && indexPath.row < commentItems.count else { return }
        
        let item = commentItems[indexPath.row]
        guard canDelete(item: item) else { return }
        
        // Provide haptic feedback
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        // Present alert with slight delay to ensure gesture completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.presentDeletionActionSheet(for: indexPath.row)
        }
    }
    
    func canDelete(item: CommentItem) -> Bool {
        let currentUser = loggedInUserId
        guard currentUser > 0 else { return false } // Ensure user is logged in
        
        switch item.type {
        case .comment:
            let canDeleteComment = item.comment.userId == currentUser
            if !canDeleteComment {
                print("⚠️ Cannot delete comment: userId mismatch. Comment userId: \(item.comment.userId ?? 0), Current user: \(currentUser)")
            }
            return canDeleteComment
        case .reply:
            guard let reply = item.reply else { return false }
            let canDeleteReply = reply.userId == currentUser
            if !canDeleteReply {
                print("⚠️ Cannot delete reply: userId mismatch. Reply userId: \(reply.userId ?? 0), Current user: \(currentUser)")
            }
            return canDeleteReply
        }
    }
    
    func presentDeletionActionSheet(for index: Int) {
        // Ensure we're on the main thread and validate index
        guard Thread.isMainThread else {
            DispatchQueue.main.async { [weak self] in
                self?.presentDeletionActionSheet(for: index)
            }
            return
        }
        
        guard index >= 0 && index < commentItems.count else {
            print("⚠️ Invalid index for deletion: \(index), count: \(commentItems.count)")
            return
        }
        
        let item = commentItems[index]
        
        // Double-check that the item can be deleted
        guard canDelete(item: item) else {
            print("⚠️ Item at index \(index) cannot be deleted")
            return
        }
        
        let title = item.type == .comment ? "Delete Comment" : "Delete Reply"
        let message = "Are you sure you want to delete this \(item.type == .comment ? "comment" : "reply")?"
        
        let alert = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { [weak self] _ in
            guard let self = self, index < self.commentItems.count else { return }
            self.performDeletion(for: index)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        // Configure popover for iPad
        if let popover = alert.popoverPresentationController {
            popover.sourceView = self.view
            popover.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        
        // Ensure we're presenting from the current view controller
        if presentedViewController == nil {
            present(alert, animated: true)
        } else {
            // If another alert is already showing, dismiss it first
            presentedViewController?.dismiss(animated: false) { [weak self] in
                self?.present(alert, animated: true)
            }
        }
    }
    
    private var deletionBackup: (item: CommentItem, index: Int, comment: Comment?, reply: Reply?)?
    
    private func performDeletion(for index: Int) {
        guard index < commentItems.count else { return }
        let item = commentItems[index]
        
        // Store backup for potential restoration
        let backupComment = item.type == .comment ? item.comment : nil
        let backupReply = item.type == .reply ? item.reply : nil
        deletionBackup = (item: item, index: index, comment: backupComment, reply: backupReply)
        
        // Optimistically remove from UI immediately with animation
        let indexPath = IndexPath(row: index, section: 0)
        commentsTbl.performBatchUpdates({
            commentItems.remove(at: index)
            commentsTbl.deleteRows(at: [indexPath], with: .fade)
        }, completion: { [weak self] _ in
            guard let self else { return }
            self.updateCommentCounts()
        })
        
        switch item.type {
        case .comment:
            guard let commentId = resolveCommentId(for: item) else {
                restoreDeletedItem()
                showToast(message: "Unable to delete comment.")
                return
            }
            deleteComment(commentId: commentId) { [weak self] success in
                guard let self else { return }
                if success {
                    self.removeCommentFromData(commentId: commentId, fallbackItem: item)
                    self.deletionBackup = nil
                } else {
                    self.restoreDeletedItem()
                    self.showToast(message: "Failed to delete comment. Please try again.")
                }
            }
        case .reply:
            guard let replyId = resolveReplyId(for: item) else {
                restoreDeletedItem()
                showToast(message: "Unable to delete reply.")
                return
            }
            deleteReply(replyId: replyId) { [weak self] success in
                guard let self else { return }
                if success {
                    self.removeReplyFromData(replyId: replyId, fallbackItem: item)
                    self.deletionBackup = nil
                } else {
                    self.restoreDeletedItem()
                    self.showToast(message: "Failed to delete reply. Please try again.")
                }
            }
        }
    }
    
    private func restoreDeletedItem() {
        guard let backup = deletionBackup else { return }
        let indexPath = IndexPath(row: backup.index, section: 0)
        
        commentsTbl.performBatchUpdates({
            commentItems.insert(backup.item, at: backup.index)
            commentsTbl.insertRows(at: [indexPath], with: .fade)
        }, completion: { [weak self] _ in
            guard let self else { return }
            self.updateCommentCounts()
        })
        
        deletionBackup = nil
    }
    
    private func updateCommentCounts() {
        let commentCount = comments.filter { $0.id != nil && $0.id != 0 }.count
        totalComments.text = formatNumbers(commentCount)
        noCommentsLbl.isHidden = !commentItems.isEmpty
        commentsDelegate?.didSentComment(commentCount: commentCount, videoID: currentVideoId)
    }
    
    private func deleteComment(commentId: Int, completion: @escaping (Bool) -> Void) {
        let urlString = Constants().kBaseURL1 + "/api/comment_delete?comment_id=\(commentId)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            completion(self.isDeleteRequestSuccessful(response: response))
        }
    }
    
    private func deleteReply(replyId: Int, completion: @escaping (Bool) -> Void) {
        let urlString = Constants().kBaseURL1 + "/api/comment_reply_delete?comment_reply_id=\(replyId)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            completion(self.isDeleteRequestSuccessful(response: response))
        }
    }
    
    private func isDeleteRequestSuccessful(response: Data) -> Bool {
        if let json = try? JSONSerialization.jsonObject(with: response, options: []) as? [String: Any] {
            if let status = json["status"] as? Bool {
                return status
            }
            if let statusCode = json["status_code"] as? Int {
                return statusCode == 200 || statusCode == 1
            }
        }
        return true
    }
    
    private func removeCommentFromData(commentId: Int, fallbackItem: CommentItem?) {
        var didRemove = false
        
        // Remove from comments array
        comments.removeAll { comment in
            if comment.id == commentId && commentId != 0 {
                didRemove = true
                return true
            }
            return false
        }
        
        // Remove from commentItems (already removed from UI, just clean up data)
        if !didRemove, let fallbackComment = fallbackItem?.comment {
            if let localId = fallbackComment.localId {
                comments.removeAll { $0.localId == localId }
            } else {
                comments.removeAll { ($0.text ?? "") == (fallbackComment.text ?? "") && ($0.time ?? 0) == (fallbackComment.time ?? 0) }
            }
        }
        
        // Remove all replies associated with this comment
        commentItems.removeAll { item in
            switch item.type {
            case .comment:
                return item.comment.id == commentId && commentId != 0
            case .reply:
                return item.reply?.commentId == commentId && commentId != 0
            }
        }
    }
    
    private func removeReplyFromData(replyId: Int, fallbackItem: CommentItem?) {
        // Remove from comments array's replies
        for index in comments.indices {
            comments[index].replies?.removeAll(where: { $0.id == replyId && replyId != 0 })
        }
        
        // If not found by ID, try fallback
        if let fallbackReply = fallbackItem?.reply {
            if let localId = fallbackReply.localId {
                for index in comments.indices {
                    comments[index].replies?.removeAll(where: { $0.localId == localId })
                }
            } else {
                for index in comments.indices {
                    comments[index].replies?.removeAll(where: { ($0.text ?? "") == (fallbackReply.text ?? "") && ($0.time ?? "") == (fallbackReply.time ?? "") })
                }
            }
        }
    }
    
    private func compareCommentItem(_ item: CommentItem, localId: Int) -> Bool {
        switch item.type {
        case .comment:
            return item.comment.localId == localId
        case .reply:
            return item.reply?.commentId == nil && item.comment.localId == localId
        }
    }
    
    private func compareCommentItem(_ item: CommentItem, text: String?, time: Int?) -> Bool {
        switch item.type {
        case .comment:
            return item.comment.text == text && item.comment.time == time
        case .reply:
            return item.reply?.commentId == nil && item.comment.text == text && item.comment.time == time
        }
    }
    
    private func compareReplyItem(_ item: CommentItem, localId: Int) -> Bool {
        guard case .reply = item.type else { return false }
        return item.reply?.localId == localId
    }
    
    private func compareReplyItem(_ item: CommentItem, text: String?, time: String?) -> Bool {
        guard case .reply = item.type else { return false }
        return item.reply?.text == text && item.reply?.time == time
    }

    private func resolveCommentId(for item: CommentItem) -> Int? {
        if let existingId = item.comment.id, existingId != 0 {
            return existingId
        }
        
        let text = item.comment.text ?? ""
        return comments.first(where: { ($0.id ?? 0) != 0 && $0.text == text })?.id
    }
    
    private func resolveReplyId(for item: CommentItem) -> Int? {
        guard let reply = item.reply else { return nil }
        if let existingId = reply.id, existingId != 0 {
            return existingId
        }
        
        let text = reply.text ?? ""
        for comment in comments {
            if let matchedReply = comment.replies?.first(where: { ($0.id ?? 0) != 0 && $0.text == text }) {
                return matchedReply.id
            }
        }
        return nil
    }
    
    @objc func handleLikeTapped(_ sender: UIButton) {
        guard sender.tag < commentItems.count else { return } // Prevent out-of-range crash

        var type = 1
        let commentItem = commentItems[sender.tag]
        var isReply = false
        var commentId: Int? = commentItem.comment.id
        var replyId: Int?

        if let reply = commentItem.reply {
            isReply = true
            commentId = reply.commentId
            replyId = reply.id
            type = reply.isLiked == 1 ? 2 : 1
        } else {
            type = commentItem.comment.isLiked == 1 ? 2 : 1
        }

        // 🔄 Optimistic UI Update (Update like status immediately)
        if isReply {
            commentItems[sender.tag].reply?.isLiked = (type == 1) ? 1 : 0
        } else {
            commentItems[sender.tag].comment.isLiked = (type == 1) ? 1 : 0
            commentItems[sender.tag].comment.likes = (type == 1) ? (commentItems[sender.tag].comment.likes ?? 0) + 1 : max(0, (commentItems[sender.tag].comment.likes ?? 0) - 1)
        }

        DispatchQueue.main.async {
            self.commentsTbl.reloadRows(at: [IndexPath(row: sender.tag, section: 0)], with: .none)
        }

        print("Like button tapped for index: \(sender.tag)")

        let params: [String: Any] = [
            "comment_id": commentId ?? 0,
            "reply_id": replyId ?? 0,
            "video_id": currentVideoId,
            "type": type
        ]

        getAPIResponse(api: .commentLikes, querUrl: nil, parameter: params, urlEncoding: nil, jsonEncoding: .default, method: .post, header: getHeaderContent(), withSlashApi: false) { response in
            Loader.shared.hideLoader()
            do {
                let jsonData = try JSONSerialization.jsonObject(with: response, options: []) as? [[String: Any]]
                guard let firstObject = jsonData?.first else { return }

                if let updatedCommentData = try? JSONSerialization.data(withJSONObject: firstObject, options: []) {
                    if replyId != nil {
                        let updatedReply = try JSONDecoder().decode(Reply.self, from: updatedCommentData)
                        DispatchQueue.main.async {
                            if let index = self.commentItems.firstIndex(where: { $0.reply?.id == updatedReply.id }) {
                                self.commentItems[index].reply = updatedReply
                                self.commentsTbl.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                            }
                        }
                    } else {
                        let updatedComment = try JSONDecoder().decode(Comment.self, from: updatedCommentData)
                        DispatchQueue.main.async {
                            if let index = self.commentItems.firstIndex(where: { $0.comment.id == updatedComment.id }) {
                                self.commentItems[index].comment = updatedComment
                                self.commentsTbl.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                            }
                        }
                    }
                }
            } catch {
                self.handleDecodingError(error)
            }
        }
    }
    
    @objc func handlePlayMediaTapped(_ sender: UIButton) {
        print("Play Media Tapped")
        let item = commentItems[sender.tag]
        if let fileLink = item.comment.fileLink ?? item.reply?.fileLink {
            let cleanedLink = fileLink.components(separatedBy: "?").first?.lowercased() ?? fileLink.lowercased()
            if cleanedLink.lowercased().hasSuffix(".mp4") {
                playVideo(url: fileLink)
            }
        }
    }
    
    @objc func replyBtnAction(_ sender: UIButton) {
        commentTextField.becomeFirstResponder()
        isReplying = true
        replyToCommentID = commentItems[sender.tag].comment.id ?? 0
    }
    
    //MARK: - Uploading Stuff
    func processSuccessfulUpload(_ apiResponse: String, atIndexPath: IndexPath, completion: @escaping (Bool) -> Void) {
        print("Selected Image Path: \(selectedImagePath ?? "")")
        uploadFileToS3(url: apiResponse, path: selectedImagePath ?? "", atIndexPath: atIndexPath) { progress in
            DispatchQueue.main.async {
                if let cell = self.commentsTbl.cellForRow(at: atIndexPath) as? CommentsVCTableVCell {
                    cell.timeLbl.text = "\(progress)%"
                    cell.timeLbl.isHidden = false
                    
                    print("Upload Progress")
                }
            }
        } completion: { success in
            DispatchQueue.main.async {
                if let cell = self.commentsTbl.cellForRow(at: atIndexPath) as? CommentsVCTableVCell {
                    cell.timeLbl.isHidden = true // Hide progress label once done
                }
            }
            completion(success)
        }
    }
    
    func uploadFileToS3(url: String, path: String, atIndexPath: IndexPath, progressCallback: @escaping (Int) -> Void, completion: @escaping (Bool) -> Void) {
        let fileURL = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            showToast(message: "File does not exist.")
            completion(false)
            return
        }
        
        guard let uploadURL = URL(string: url) else {
            showToast(message: "Invalid URL.")
            completion(false)
            return
        }

        self.currentUploadIndexPath = atIndexPath // Store so delegate can use it
        
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        
        let uploadSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
        
        let task = uploadSession.uploadTask(with: request, fromFile: fileURL) { data, response, error in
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
        self.currentUploadTask = task
        self.progressCallback = progressCallback // Store the callback to call from delegate
        task.resume()
    }
}

extension CommentsVC: URLSessionTaskDelegate {
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return } // Prevent division by zero
        let progress = Int((Double(totalBytesSent) / Double(totalBytesExpectedToSend)) * 100)
        print("Upload Progress: \(progress)%")
    }
}

extension CommentsVC: UITextFieldDelegate {
    
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        // Calculate the new text count
        guard let currentText = textField.text as NSString? else {
            return true
        }
        
        let newText = currentText.replacingCharacters(in: range, with: string)
        let newTextCount = newText.count
        
        print("text changed with # \(string.count), range: \(range), total: \(newTextCount)")
        
        if newTextCount == 0 {
            sendBtnImg.image = UIImage(named: "sendComment")
        } else {
            sendBtnImg.image = UIImage(named: "sendCommentRed")
        }
        return true
    }
}

extension CommentsVC: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {

        let maxImageSizeMB = 10.0 // 10 MB for images
        let maxVideoSizeMB = 20.0 // 20 MB for videos
        
        if let mediaType = info[.mediaType] as? String {
            if mediaType == "public.image" {
                // Handle Image
                if let selectedImage = info[.originalImage] as? UIImage {
                    pickedMediaImg.image = selectedImage
                    self.selectedImage = selectedImage
                    self.selectedImagePath = nil

                    if let imageUrl = info[.imageURL] as? URL {
                        let fileSizeMB = getFileSizeInMB(for: imageUrl)
                        
                        print("Selected Image Size: \(fileSizeMB)")
                        if fileSizeMB > maxImageSizeMB {
                            showSizeLimitAlert(fileType: "Image", maxSize: maxImageSizeMB)
                            picker.dismiss(animated: true, completion: nil)
                            return
                        }
                        self.selectedImagePath = imageUrl.path
                    } else if let asset = info[.phAsset] as? PHAsset {
                        fetchImagePathFromAsset(asset: asset) { path in
                            if let path = path, let fileUrl = URL(string: "file://" + path) {
                                let fileSizeMB = self.getFileSizeInMB(for: fileUrl)
                                print("Selected Image Size: \(fileSizeMB)")
                                if fileSizeMB > maxImageSizeMB {
                                    self.showSizeLimitAlert(fileType: "Image", maxSize: maxImageSizeMB)
                                    return
                                }
                                self.selectedImagePath = path
                                print("Image Path: \(path)")
                            }
                        }
                    }
                    mediaContVieW.isHidden = false
                }

            } else if mediaType == "public.movie" {
                // Handle Video
                if let videoUrl = info[.mediaURL] as? URL {
                    let fileSizeMB = getFileSizeInMB(for: videoUrl)
                    print("Selected Video Size: \(fileSizeMB)")
                    if fileSizeMB > maxVideoSizeMB {
                        showSizeLimitAlert(fileType: "Video", maxSize: maxVideoSizeMB)
                        picker.dismiss(animated: true, completion: nil)
                        return
                    }

                    print("Picked Video URL: \(videoUrl.path)")
                    self.selectedImage = nil
                    self.selectedVideoURL = videoUrl
                    self.selectedImagePath = videoUrl.path
                    pickedMediaImg.image = generateThumbnail(for: videoUrl)
                    mediaContVieW.isHidden = false
                }
            }
        }
        
        picker.dismiss(animated: true, completion: nil)
    }

    func getFileSizeInMB(for url: URL) -> Double {
        do {
            let fileSize = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64 ?? 0
            return Double(fileSize) / (1024 * 1024) // Convert to MB
        } catch {
            print("Failed to get file size for \(url): \(error.localizedDescription)")
            return 0
        }
    }

    func showSizeLimitAlert(fileType: String, maxSize: Double) {
        let alert = UIAlertController(
            title: "File Too Large",
            message: "\(fileType) size exceeds \(Int(maxSize)) MB limit. Please select a smaller file.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
        self.present(alert, animated: true)
    }

    // Same fetchImagePathFromAsset method (already in your code)
    func fetchImagePathFromAsset(asset: PHAsset, completion: @escaping (String?) -> Void) {
        let options = PHContentEditingInputRequestOptions()
        asset.requestContentEditingInput(with: options) { (contentEditingInput, _) in
            let fileUrl = contentEditingInput?.fullSizeImageURL
            completion(fileUrl?.path)
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        mediaContVieW.isHidden = true
        picker.dismiss(animated: true, completion: nil)
    }

    func generateThumbnail(for url: URL) -> UIImage? {
        let asset = AVAsset(url: url)
        let assetImageGenerator = AVAssetImageGenerator(asset: asset)
        assetImageGenerator.appliesPreferredTrackTransform = true

        let time = CMTime(seconds: 1, preferredTimescale: 60)
        do {
            let imageRef = try assetImageGenerator.copyCGImage(at: time, actualTime: nil)
            return UIImage(cgImage: imageRef)
        } catch {
            print("Error generating thumbnail: \(error.localizedDescription)")
            return nil
        }
    }
}

