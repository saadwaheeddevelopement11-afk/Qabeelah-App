//
//  CommentsVCTblVDelegates.swift
//  Qabeela
//
//  Created by macbook pro on 03/12/2024.
//

import UIKit
import AVFoundation
import AVKit

extension CommentsVC: UITableViewDelegate, UITableViewDataSource {
    
    // MARK: - UITableViewDataSource
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return commentItems.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let item = commentItems[indexPath.row]
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CommentsVCTableVCell", for: indexPath) as? CommentsVCTableVCell else { return UITableViewCell() }
        
        switch item.type {
        case .comment:
            configureCommentCell(cell, with: item.comment)
            
        case .reply:
            if let reply = item.reply {
                configureReplyCell(cell, with: reply)
            }
        }
        
        cell.replyBtn.tag = indexPath.row
        cell.replyBtn.addTarget(self, action: #selector(replyBtnAction(_:)), for: .touchUpInside)
        
        cell.likeBtn.tag = indexPath.row
        cell.likeBtn.addTarget(self, action: #selector(handleLikeTapped(_:)), for: .touchUpInside)
        
        cell.playMediaBtn.tag = indexPath.row
        cell.playMediaBtn.addTarget(self, action: #selector(handlePlayMediaTapped(_:)), for: .touchUpInside)

        return cell
    }

    // MARK: - Cell Configuration Helpers
    func configureCommentCell(_ cell: CommentsVCTableVCell, with comment: Comment) {
        cell.commentLbl.text = comment.text
        cell.userName.text = "@\(comment.username ?? "")"
        let imgUrl = URL(string: comment.avatar ?? "")
        cell.userImg.sd_setImage(with: imgUrl, placeholderImage: UIImage(named: "profilePlaceholder"))
        cell.timeLbl.text = self.timeAgo(from: comment.time ?? 0)

        cell.leftMarginConstraint.constant = 6
        cell.replyImgWidthConstraint.constant = 0
        cell.userName.font = UIFont(name: "Mulish-Bold", size: 13)
        cell.timeLbl.font = UIFont(name: "Lexend-Regular", size: 11)
        cell.commentLbl.font = UIFont(name: "Lexend-Regular", size: 13)
        cell.userImgWidthConstraint.constant = 35
        cell.userImg.layer.cornerRadius = 16.5
        cell.replyContView.isHidden = false
        cell.likesLbl.text = self.formatNumbers(comment.likes ?? 0)
        cell.likeImg.image = comment.isLiked == 1 ? UIImage(named: "likedReel") : UIImage(named: "unLikedReel")

        handleMedia(for: cell, fileLink: comment.fileLink)
    }

    func configureReplyCell(_ cell: CommentsVCTableVCell, with reply: Reply) {
        cell.commentLbl.text = reply.text
        cell.userName.text = "@\(reply.username ?? "")"
        let imgUrl = URL(string: reply.avatar ?? "")
        cell.userImg.sd_setImage(with: imgUrl, placeholderImage: UIImage(named: "profilePlaceholder"))
        cell.timeLbl.text = self.timeAgo(from: Int(reply.time ?? "") ?? 0)

        cell.leftMarginConstraint.constant = 26
        cell.replyImgWidthConstraint.constant = 20
        cell.userName.font = UIFont(name: "Mulish-Bold", size: 12)
        cell.timeLbl.font = UIFont(name: "Lexend-Regular", size: 10)
        cell.commentLbl.font = UIFont(name: "Lexend-Regular", size: 12)
        cell.userImgWidthConstraint.constant = 30
        cell.userImg.layer.cornerRadius = 14.5
        cell.replyContView.isHidden = true
        cell.likesLbl.text = "0"
        cell.likeImg.image = reply.isLiked == 1 ? UIImage(named: "likedReel") : UIImage(named: "unLikedReel")

        handleMedia(for: cell, fileLink: reply.fileLink)
    }

    // MARK: - Media Handling
    func handleMedia(for cell: CommentsVCTableVCell, fileLink: String?) {
        
        // Reset the image and media view before configuring
        cell.mdiaImageview.image = nil
        cell.mdiaViewHeight.constant = 0
        cell.videoMediaIcon.isHidden = true
        cell.playMediaBtn.isHidden = true
        
        guard let fileLink = fileLink, !fileLink.isEmpty else {
            cell.mdiaViewHeight.constant = 0
            cell.videoMediaIcon.isHidden = true
            return
        }
        
        if fileLink.starts(with: "pending-upload://") {
            // Show placeholder for media while uploading
            cell.mdiaViewHeight.constant = 200
            cell.videoMediaIcon.isHidden = fileLink.contains("video")
            cell.playMediaBtn.isHidden = fileLink.contains("video")
            cell.mdiaImageview.image = selectedImage //UIImage(named: "placeholder_uploading")  // Show uploading placeholder
            return
        }

        let cleanedLink = fileLink.components(separatedBy: "?").first?.lowercased() ?? fileLink.lowercased()

        if cleanedLink.hasSuffix(".jpg") || cleanedLink.hasSuffix(".jpeg") || cleanedLink.hasSuffix(".png") {
            // It's an image
            cell.mdiaViewHeight.constant = 200
            cell.videoMediaIcon.isHidden = true
            cell.mdiaImageview.sd_setImage(with: URL(string: fileLink))
        } else if cleanedLink.hasSuffix(".mp4") || cleanedLink.hasSuffix(".mov") || cleanedLink.hasSuffix(".avi") {
            // It's a video
            cell.mdiaViewHeight.constant = 200
            cell.videoMediaIcon.isHidden = false
            
            if let videoURL = URL(string: fileLink) {
                cell.tag = videoURL.absoluteString.hashValue  // Assign tag based on URL

                generateThumbnail(from: videoURL) { thumbnail in
                    if cell.tag == videoURL.absoluteString.hashValue {
                        cell.mdiaImageview.image = thumbnail
                    }
                }
            }

            //cell.mdiaImageview.sd_setImage(with: URL(string: generateVideoThumbnailURL(from: fileLink)))
        } else {
            // Unknown type
            cell.mdiaViewHeight.constant = 0
            cell.videoMediaIcon.isHidden = true
        }
    }

    func generateThumbnail(from url: URL, completion: @escaping (UIImage?) -> Void) {
        DispatchQueue.global().async {
            let asset = AVAsset(url: url)
            let imageGenerator = AVAssetImageGenerator(asset: asset)
            imageGenerator.appliesPreferredTrackTransform = true
            
            let time = CMTime(seconds: 1, preferredTimescale: 600) // Get frame at 1 second mark
            
            do {
                let cgImage = try imageGenerator.copyCGImage(at: time, actualTime: nil)
                let thumbnail = UIImage(cgImage: cgImage)
                DispatchQueue.main.async {
                    completion(thumbnail)
                }
            } catch {
                print("Failed to generate thumbnail: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    completion(nil)
                }
            }
        }
    }

    func playVideo(url: String) {
        if let videoURL = URL(string: url) {
            let playerVC = AVPlayerViewController()
            playerVC.player = AVPlayer(url: videoURL)
            present(playerVC, animated: true) {
                playerVC.player?.play()
            }
        }
    }
    
    // MARK: - UITableViewDelegate
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return UITableView.automaticDimension
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        // Add fade-in animation for cells appearing
        cell.alpha = 0
        cell.transform = CGAffineTransform(translationX: 0, y: 20)
        
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseOut], animations: {
            cell.alpha = 1
            cell.transform = .identity
        }, completion: nil)
    }
    
    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let item = commentItems[indexPath.row]
        guard canDelete(item: item) else { return nil }
        
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            // Delay alert presentation to ensure swipe action completes first
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self?.presentDeletionActionSheet(for: indexPath.row)
            }
            completion(true)
        }
        deleteAction.backgroundColor = .systemRed
        deleteAction.image = UIImage(systemName: "trash")
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
}
