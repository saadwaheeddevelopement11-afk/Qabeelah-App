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

class CommentsVC: QabeelaBaseViewController {
    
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
                
                // Correct usage of DispatchQueue.main.async
//                DispatchQueue.main.async {
//                    // Find current index dynamically
//                    guard let index = self.commentItems.firstIndex(where: { item in
//                        switch item.type {
//                        case .comment(let comment):
//                            return comment.localId == tempCommentsId
//                        case .reply:
//                            return false
//                        }
//                    }) else {
//                        self.commentsTbl.reloadData()
//                        self.totalComments.text = self.formatNumbers(self.commentItems.count)
//                        self.showToast(message: message)
//                        return
//                    }
//                    
//                    // Perform data source and UI updates together
//                    self.commentsTbl.performBatchUpdates({
//                        self.commentItems.remove(at: index)
//                        self.commentsTbl.deleteRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
//                    }, completion: { _ in
//                        self.totalComments.text = self.formatNumbers(self.commentItems.count)
//                    })
//                    
//                    self.showToast(message: message)
//                }
                return
            }
            
            if let commentsList = topLevelResponse?["comments_list"] as? [[String: Any]] {
                let commentsData = try JSONSerialization.data(withJSONObject: commentsList, options: [])
                let newComments = try decoder.decode([Comment].self, from: commentsData)
                
                DispatchQueue.main.async {
                    self.comments = newComments
                    self.commentsTbl.reloadData()
                    self.totalComments.text = self.formatNumbers(self.comments.count)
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
    
//    func parseCommentsAPIResponse(jsonData: Data, atIndexPath: IndexPath, tempCommentsId: Int, videoId: Int) {
//        do {
//            let decoder = JSONDecoder()
//            decoder.keyDecodingStrategy = .convertFromSnakeCase
//            
//            // Decode the top-level response
//            let topLevelResponse = try JSONSerialization.jsonObject(with: jsonData, options: []) as? [String: Any]
//            
//            // Check if the comment is abusive
//            if let isAbusive = topLevelResponse?["abusive"] as? Bool, isAbusive {
//                // Remove the temporary comment from the data source
//                self.commentItems.removeAll { $0.localId == tempCommentsId }
//                
//                // Update the table view on the main thread
//                DispatchQueue.main.async {
//                    // Assuming 'comments' is your data source array
////                    self.commentsTbl.reloadData()
//                    self.commentsTbl.beginUpdates()
//                    self.commentItems.remove(at: atIndexPath.item) // Update data source
//                    self.commentsTbl.deleteRows(at: [atIndexPath], with: .automatic) // Update table view
//                    self.commentsTbl.endUpdates()
//                    
////                    if atIndexPath.row < self.comments.count {
////                        self.comments.remove(at: atIndexPath.row)
////                        self.commentsTbl.deleteRows(at: [atIndexPath], with: .automatic)
////                    } else {
////                        // Handle the case where the index is out of bounds
////                        print("Index out of bounds")
////                    }
//                    self.totalComments.text = self.formatNumbers(self.comments.count)
//                }
//                
//                // Optionally, show a message to the user
//                showToast(message: "Your comment contains abusive words and was not posted.")
//                return
//            }
//            
//            // Proceed with parsing and updating comments if not abusive
//            if let commentsList = topLevelResponse?["comments_list"] as? [[String: Any]] {
//                let commentsData = try JSONSerialization.data(withJSONObject: commentsList, options: [])
//                
//                // Decode fresh comments list
//                let newComments = try decoder.decode([Comment].self, from: commentsData)
//                
//                // Replace current comments with fresh list
//                self.comments = newComments
//                
//                // Update UI on the main thread
//                DispatchQueue.main.async {
//                    self.commentsTbl.reloadData()
//                    self.totalComments.text = self.formatNumbers(self.comments.count)
//                }
//                
//                self.isReplying = false
//                self.replyToCommentID = nil
//                self.mediaContVieW.isHidden = true
//                self.selectedImage = nil
//                
//                commentsDelegate?.didSentComment(commentCount: self.comments.count, videoID: videoId)
//            } else {
//                handleFailedComment(at: atIndexPath)
//            }
//        } catch {
//            self.handleDecodingError(error)
//            handleFailedComment(at: atIndexPath)
//        }
//    }
    
//    func parseCommentsAPIResponse(jsonData: Data, atIndexPath: IndexPath, tempCommentsId: Int, videoId: Int) {
//        do {
//            let decoder = JSONDecoder()
//            decoder.keyDecodingStrategy = .convertFromSnakeCase
//
//            let topLevelResponse = try JSONSerialization.jsonObject(with: jsonData, options: []) as? [String: Any]
//
//            if let commentsList = topLevelResponse?["comments_list"] as? [[String: Any]] {
//                let commentsData = try JSONSerialization.data(withJSONObject: commentsList, options: [])
//
//                // Decode fresh comments list
//                let newComments = try decoder.decode([Comment].self, from: commentsData)
//
//                // Replace current comments with fresh list
//                self.comments = newComments
//
//                // OPTIONAL: If you want to replace just the temp comment at the specific index with the new comment, you could do:
//                if let updatedComment = newComments.first(where: { $0.id == tempCommentsId }) {
//                    self.comments[atIndexPath.row] = updatedComment
//                }
//
//                // Update UI
//                commentsTbl.reloadRows(at: [atIndexPath], with: .none)
//                self.totalComments.text = self.formatNumbers(self.comments.count)
//
//                self.isReplying = false
//                self.replyToCommentID = nil
//                self.mediaContVieW.isHidden = true
//                self.selectedImage = nil
//
//                commentsDelegate?.didSentComment(commentCount: self.comments.count, videoID: videoId)
//
//            } else {
//                handleFailedComment(at: atIndexPath)
//            }
//        } catch {
//            self.handleDecodingError(error)
//            handleFailedComment(at: atIndexPath)
//        }
//    }

//    private func handleFailedComment(at indexPath: IndexPath) {
//        if let cell = self.commentsTbl.cellForRow(at: indexPath) as? CommentsVCTableVCell {
//            cell.timeLbl.text = "Failed to send"
//            cell.timeLbl.textColor = .red
//            cell.likesAndReplyCont.isHidden = true
//            // Optionally add a retry button
//        }
//    }
    
    private func handleFailedComment(at indexPath: IndexPath) {
        if let cell = commentsTbl.cellForRow(at: indexPath) as? CommentsVCTableVCell {
            cell.timeLbl.text = "Failed to send"
            cell.timeLbl.textColor = .red
            cell.likesAndReplyCont.isHidden = true
//            cell.retryButton.isHidden = false
//            cell.retryButton.addTarget(self, action: #selector(retryCommentTapped(_:)), for: .touchUpInside)
//            cell.retryButton.tag = indexPath.row
        }
    }
    
//    @objc private func retryCommentTapped(_ sender: UIButton) {
//        let index = sender.tag
//        guard index < commentItems.count else { return }
//        let item = commentItems[index]
//        resendCommentOrReply(item: item, atIndexPath: IndexPath(row: index, section: 0))
//    }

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
    
//    @IBAction func sendComment(_ sender: UIButton) {
//
//        self.view.endEditing(true)
//        guard let userId = UserDefaults.standard.value(forKey: Constants().kUserID) as? Int else { return }
//        guard let text = commentTextField.text, !text.isEmpty else {
//            showToast(message: "Please write something first")
//            return
//        }
//
//        // Media Type Check - Image or Video
//        var fileLink: String? = nil
//        var mediaType: String? = nil
//
//        if selectedImage != nil {
//            fileLink = "pending-upload://image"
//            mediaType = "image"
//        } else if let videoURL = selectedVideoURL {
//            // Check video size limit
//            if !isVideoFileSizeValid(videoURL: videoURL) {
//                showToast(message: "Video size exceeds the maximum limit (50MB). Please select a smaller video.")
//                return
//            }
//            fileLink = "pending-upload://video"
//            mediaType = "video"
//        }
//        
//        let tempCommentsID = Int(Date().timeIntervalSince1970)
//        if isReplying, let replyToCommentID = replyToCommentID {
//            let newReply = Reply(
//                localId: tempCommentsID,
//                id: 0,
//                userId: userId,
//                videoId: currentVideoId,
//                postId: 0,
//                text: text,
//                time: String(Int(Date().timeIntervalSince1970)),
//                commentId: replyToCommentID,
//                fileLink: fileLink,
//                username: UserDefaults.standard.string(forKey: Constants().kUserName) ?? "",
//                avatar: UserDefaults.standard.string(forKey: Constants().kAvatar) ?? "",
//                isLiked: 0
//            )
//            
//            // Find the parent comment and append the reply to it
//            if let commentIndex = comments.firstIndex(where: { $0.id == replyToCommentID }) {
//                comments[commentIndex].replies?.append(newReply)
//                
//                // Directly flatten only this reply into `commentItems`
//                let flattenedReplies = flattenReplies(for: comments[commentIndex])
//                
//                if let lastReply = flattenedReplies.last {
//                    commentItems.append(lastReply) // Append only the new reply to commentItems
//                    let indexPath = IndexPath(row: commentItems.count - 1, section: 0)
//                    
//                    commentsTbl.beginUpdates()
//                    commentsTbl.insertRows(at: [indexPath], with: .bottom)
//                    commentsTbl.endUpdates()
//                    
//                    scrollToBottom(animated: true)
//
//                    // Upload logic remains the same
//                    if let mediaType = mediaType {
//                        getPresignUrl(type: mediaType, commentID: replyToCommentID, userId: userId, text: text, atIndexPath: indexPath, tempCommentsId: tempCommentsID)
//                    } else {
//                        addAComment(videoId: currentVideoId, userId: userId, text: text, commentId: replyToCommentID, filePath: "", atIndexPath: indexPath, tempCommentsId: tempCommentsID)
//                    }
//                }
//            }
//        } else {
//            // Comment creation logic
//            let newComment = Comment(
//                localId: tempCommentsID,
//                id: 0,
//                userId: userId,
//                videoId: currentVideoId,
//                postId: 0,
//                activityId: 0,
//                text: text,
//                time: Int(Date().timeIntervalSince1970),
//                likes: 0,
//                dislikes: 0,
//                fileLink: fileLink,
//                username: UserDefaults.standard.string(forKey: Constants().kUserName) ?? "",
//                avatar: UserDefaults.standard.string(forKey: Constants().kAvatar) ?? "",
//                isLiked: 0,
//                isDisliked: 0,
//                replies: []
//            )
//            
//            comments.append(newComment)
//            addCommentAndInsertRow(comment: newComment)
//            
//            let indexPath = IndexPath(row: commentItems.count - 1, section: 0)
//            updateCellForSending(at: indexPath)
//            
//            if let mediaType = mediaType {
//                getPresignUrl(type: mediaType, commentID: replyToCommentID ?? 0, userId: userId, text: text, atIndexPath: indexPath, tempCommentsId: tempCommentsID)
//            } else {
//                addAComment(videoId: currentVideoId, userId: userId, text: text, filePath: fileLink, atIndexPath: indexPath, tempCommentsId: tempCommentsID)
//            }
//        }
//
//        commentTextField.text = ""
//        sendBtnImg.image = UIImage(named: "sendComment")
//        isReplying = false
//        replyToCommentID = nil
//    }
    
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
        var insertIndex = -1
        for (index, item) in commentItems.enumerated().reversed() {
            if item.comment.id == parentCommentId {
                insertIndex = index + 1 // Insert directly after the parent comment or last reply
                break
            }
        }

        // Update flattened array with reply
        if insertIndex != -1 {
            let replyItem = CommentItem(type: .reply, comment: comments[parentIndex], reply: reply)
            commentItems.insert(replyItem, at: insertIndex)

            // Insert row in tableView
            let indexPath = IndexPath(row: insertIndex, section: 0)
            commentsTbl.beginUpdates()
            commentsTbl.insertRows(at: [indexPath], with: .automatic)
            commentsTbl.endUpdates()

            // Scroll to bottom to show new reply
            DispatchQueue.main.async {
                self.scrollToBottom(animated: true)
            }
        }
    }
    
    func addComment(_ comment: Comment) {
        // Add to main comments array
        comments.append(comment)

        // Flatten into commentItems array
        let commentItem = CommentItem(type: .comment, comment: comment, reply: nil)
        commentItems.append(commentItem)

        // Update tableView
        let indexPath = IndexPath(row: commentItems.count - 1, section: 0)
        commentsTbl.beginUpdates()
        commentsTbl.insertRows(at: [indexPath], with: .automatic)
        commentsTbl.endUpdates()

        // Scroll to bottom to show new comment
        scrollToBottom(animated: true)
    }
    
    func flattenReplies(for comment: Comment) -> [CommentItem] {
        var items: [CommentItem] = [CommentItem(type: .comment, comment: comment)]
        if let replies = comment.replies {
            for reply in replies {
                items.append(CommentItem(type: .reply, comment: comment, reply: reply))
            }
        }
        return items
    }

    // Helper to check video file size
    func isVideoFileSizeValid(videoURL: URL) -> Bool {
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: videoURL.path)[.size] as? Int64) ?? 0
        let fileSizeMB = Double(fileSize) / (1024 * 1024)
        return fileSizeMB <= 50 // 50MB limit
    }

    // Helper to refresh UI after adding comment/reply
    func addCommentAndInsertRow(comment: Comment) {
        comments.append(comment)
        let newIndex = commentItems.count // Add at end
        commentItems.append(CommentItem(type: .comment, comment: comment)) // Assuming you have a flattened CommentItem

        let indexPath = IndexPath(row: newIndex, section: 0)
        commentsTbl.beginUpdates()
        commentsTbl.insertRows(at: [indexPath], with: .automatic)
        commentsTbl.endUpdates()
        scrollToBottom(animated: true)
    }

    func refreshAndInsertReply() {
        commentItems.removeAll()
        flattenComments(comments: comments)

        let indexPath = IndexPath(row: commentItems.count - 1, section: 0)
        commentsTbl.beginUpdates()
        commentsTbl.insertRows(at: [indexPath], with: .bottom)
        commentsTbl.endUpdates()

        scrollToBottom(animated: true)
        noCommentsLbl.isHidden = comments.count > 0
    }

    // Helper to update cell while sending
    func updateCellForSending(at indexPath: IndexPath) {
        if let cell = commentsTbl.cellForRow(at: indexPath) as? CommentsVCTableVCell {
            cell.timeLbl.text = "Sending..."
            cell.mdiaImageview.image = selectedImage
            cell.likesAndReplyCont.isHidden = true
            if let videoURL = selectedVideoURL {
                cell.mdiaImageview.image = generateThumbnailForVideo(url: videoURL)
            }
        }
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
        commentsTbl.addGestureRecognizer(longPress)
        longPressRecognizer = longPress
    }
    
    @objc private func handleCommentLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        let location = gesture.location(in: commentsTbl)
        guard let indexPath = commentsTbl.indexPathForRow(at: location) else { return }
        let item = commentItems[indexPath.row]
        guard canDelete(item: item) else { return }
        presentDeletionActionSheet(for: indexPath.row)
    }
    
    func canDelete(item: CommentItem) -> Bool {
        let currentUser = loggedInUserId
        switch item.type {
        case .comment:
            return item.comment.userId == currentUser
        case .reply:
            return item.reply?.userId == currentUser
        }
    }
    
    func presentDeletionActionSheet(for index: Int) {
        guard index < commentItems.count else { return }
        let item = commentItems[index]
        let title = item.type == .comment ? "Delete Comment" : "Delete Reply"
        let message = "Are you sure you want to delete this \(item.type == .comment ? "comment" : "reply")?"
        
        let alert = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive, handler: { [weak self] _ in
            self?.performDeletion(for: index)
        }))
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        if let popover = alert.popoverPresentationController {
            popover.sourceView = self.view
            popover.sourceRect = CGRect(x: self.view.bounds.midX, y: self.view.bounds.midY, width: 1, height: 1)
        }
        
        present(alert, animated: true)
    }
    
    private func performDeletion(for index: Int) {
        guard index < commentItems.count else { return }
        let item = commentItems[index]
        
        switch item.type {
        case .comment:
            guard let commentId = resolveCommentId(for: item) else {
                showToast(message: "Unable to delete comment.")
                return
            }
            Loader.shared.showLoader(on: popupContView)
            deleteComment(commentId: commentId) { [weak self] success in
                guard let self else { return }
                Loader.shared.hideLoader()
                if success {
                    self.removeCommentLocally(commentId: commentId, fallbackItem: item)
                } else {
                    self.showToast(message: "Failed to delete comment.")
                }
            }
        case .reply:
            guard let replyId = resolveReplyId(for: item) else {
                showToast(message: "Unable to delete reply.")
                return
            }
            Loader.shared.showLoader(on: popupContView)
            deleteReply(replyId: replyId) { [weak self] success in
                guard let self else { return }
                Loader.shared.hideLoader()
                if success {
                    self.removeReplyLocally(replyId: replyId, fallbackItem: item)
                } else {
                    self.showToast(message: "Failed to delete reply.")
                }
            }
        }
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
    
    private func removeCommentLocally(commentId: Int, fallbackItem: CommentItem?) {
        var didRemove = false
        comments.removeAll { comment in
            if comment.id == commentId && commentId != 0 {
                didRemove = true
                return true
            }
            return false
        }
        commentItems.removeAll { item in
            switch item.type {
            case .comment:
                if item.comment.id == commentId && commentId != 0 {
                    didRemove = true
                    return true
                }
                return false
            case .reply:
                if item.reply?.commentId == commentId && commentId != 0 {
                    didRemove = true
                    return true
                }
                return false
            }
        }
        
        if !didRemove, let fallbackComment = fallbackItem?.comment {
            if let localId = fallbackComment.localId {
                comments.removeAll { $0.localId == localId }
                commentItems.removeAll { compareCommentItem($0, localId: localId) }
            } else {
                comments.removeAll { ($0.text ?? "") == (fallbackComment.text ?? "") && ($0.time ?? 0) == (fallbackComment.time ?? 0) }
                commentItems.removeAll { compareCommentItem($0, text: fallbackComment.text, time: fallbackComment.time) }
            }
        }
        
        DispatchQueue.main.async {
            self.commentsTbl.reloadData()
            self.totalComments.text = self.formatNumbers(self.comments.count)
            self.noCommentsLbl.isHidden = !self.comments.isEmpty
            self.commentsDelegate?.didSentComment(commentCount: self.comments.count, videoID: self.currentVideoId)
        }
    }
    
    private func removeReplyLocally(replyId: Int, fallbackItem: CommentItem?) {
        var didRemove = false
        for index in comments.indices {
            let originalCount = comments[index].replies?.count ?? 0
            comments[index].replies?.removeAll(where: { $0.id == replyId && replyId != 0 })
            if (comments[index].replies?.count ?? 0) != originalCount {
                didRemove = true
            }
        }
        commentItems.removeAll {
            if $0.reply?.id == replyId && replyId != 0 {
                didRemove = true
                return true
            }
            return false
        }
        
        if !didRemove, let fallbackReply = fallbackItem?.reply {
            if let localId = fallbackReply.localId {
                for index in comments.indices {
                    comments[index].replies?.removeAll(where: { $0.localId == localId })
                }
                commentItems.removeAll { compareReplyItem($0, localId: localId) }
            } else {
                for index in comments.indices {
                    comments[index].replies?.removeAll(where: { ($0.text ?? "") == (fallbackReply.text ?? "") && ($0.time ?? "") == (fallbackReply.time ?? "") })
                }
                commentItems.removeAll { compareReplyItem($0, text: fallbackReply.text, time: fallbackReply.time) }
            }
        }
        
        DispatchQueue.main.async {
            self.commentsTbl.reloadData()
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
            //commentItems[sender.tag].reply?.likes = (type == 1) ? (commentItems[sender.tag].reply?.likes ?? 0) + 1 : max(0, (commentItems[sender.tag].reply?.likes ?? 0) - 1)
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

