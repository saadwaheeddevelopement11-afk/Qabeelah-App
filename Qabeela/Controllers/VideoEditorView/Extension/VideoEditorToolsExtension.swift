//
//  VideoEditorToolsExtension.swift
//  Qabeela
//
//  Created by macbook pro on 03/02/2025.
//

import AVFoundation
import UIKit

extension VideoEditorVC {
    
    //MARK: - Add text to Video
    func addTextOverlay(text: String) {
        // Create a UITextView as the text overlay
        if overlayType == .text {
            textOverlay = UITextView(frame: CGRect(x: self.view.frame.midX, y: self.view.frame.midY, width: 200, height: 80))
        } else {
            textOverlay = UITextView(frame: CGRect(x: 50, y: 50, width: 60, height: 60))
        }
        textOverlay?.backgroundColor = .clear //UIColor(white: 1, alpha: 0.5) // Semi-transparent background
        textOverlay?.text = text
        textOverlay?.font = UIFont.systemFont(ofSize: 24)
        textOverlay?.textAlignment = .center
        
        if let textOverlay = textOverlay {
            textOverlay.isUserInteractionEnabled = true
            textOverlay.isEditable = false // Disable editing
            textOverlay.isScrollEnabled = false
            view.addSubview(textOverlay)
        }
        
        // Add gesture recognizers to allow dragging of the overlay
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        textOverlay?.addGestureRecognizer(panGesture)
    }
    
    func fixedVideoSize(for track: AVAssetTrack) -> CGSize {
        let naturalSize = track.naturalSize
        let transform = track.preferredTransform

        // Handle video orientation
        if (transform.a == 0 && transform.b == 1.0 && transform.c == -1.0 && transform.d == 0) ||
           (transform.a == 0 && transform.b == -1.0 && transform.c == 1.0 && transform.d == 0) {
            // Portrait orientation
            return CGSize(width: naturalSize.height, height: naturalSize.width)
        } else {
            // Landscape orientation
            return naturalSize
        }
    }
    
    func convertOverlayFrame(from overlayFrame: CGRect, toVideoSize videoSize: CGSize) -> CGRect {
        let scaleX = videoSize.width / UIScreen.main.bounds.width
        let scaleY = videoSize.height / UIScreen.main.bounds.height
        return CGRect(x: overlayFrame.origin.x * scaleX,
                      y: overlayFrame.origin.y * scaleY,
                      width: overlayFrame.size.width * scaleX,
                      height: overlayFrame.size.height * scaleY)
    }
    
    //MARK: - Add emoji.png overlay
    // Add emoji overlay to the preview view
    func addEmojiOverlay(to view: UIView, emojiImage: UIImage) {
        let emojiView = UIImageView(image: emojiImage)
        emojiView.isUserInteractionEnabled = true
        emojiView.frame = CGRect(x: view.bounds.width / 2 - 50, y: view.bounds.height / 2 - 50, width: 100, height: 100) // Default size and position
        emojiView.contentMode = .scaleAspectFit

        // Add gestures
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handleEmojiDrag(_:)))
        emojiView.addGestureRecognizer(panGesture)

        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handleEmojiResize(_:)))
        emojiView.addGestureRecognizer(pinchGesture)

        // Keep track of the current emoji view
        self.currentEmojiView = emojiView

        // Add the emoji overlay to the preview
        view.addSubview(emojiView)
    }
    
    @objc func handleEmojiDrag(_ gesture: UIPanGestureRecognizer) {
        guard let emojiView = gesture.view else { return }
        let translation = gesture.translation(in: emojiView.superview)
        emojiView.center = CGPoint(x: emojiView.center.x + translation.x, y: emojiView.center.y + translation.y)
        gesture.setTranslation(.zero, in: emojiView.superview)
    }

    @objc func handleEmojiResize(_ gesture: UIPinchGestureRecognizer) {
        guard let emojiView = gesture.view else { return }
        emojiView.transform = emojiView.transform.scaledBy(x: gesture.scale, y: gesture.scale)
        gesture.scale = 1.0
    }
    
    // Convert emoji frame to video coordinates
    func getEmojiFrame(on videoPlayerView: UIView, emojiView: UIImageView) -> CGRect {
        let scaleX = videoPlayerView.bounds.width / videoPlayerView.bounds.width
        let scaleY = videoPlayerView.bounds.height / videoPlayerView.bounds.height
        return CGRect(x: emojiView.frame.origin.x * scaleX,
                      y: emojiView.frame.origin.y * scaleY,
                      width: emojiView.frame.width * scaleX,
                      height: emojiView.frame.height * scaleY)
    }
}
