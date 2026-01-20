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
        // Create a new UITextView as the text overlay
        let textOverlay: UITextView
        if overlayType == .text {
            textOverlay = UITextView(frame: CGRect(x: self.view.frame.midX, y: self.view.frame.midY, width: 200, height: 80))
        } else {
            // Offset position for multiple overlays to avoid stacking on top of each other
            let offsetX = CGFloat(textOverlays.count * 30)
            let offsetY = CGFloat(textOverlays.count * 30)
            textOverlay = UITextView(frame: CGRect(x: 50 + offsetX, y: 50 + offsetY, width: 200, height: 80))
        }
        
        textOverlay.backgroundColor = .clear //UIColor(white: 1, alpha: 0.5) // Semi-transparent background
        textOverlay.text = text
        textOverlay.textColor = .white // Explicitly set text color to white
        textOverlay.font = UIFont.systemFont(ofSize: 24)
        textOverlay.textAlignment = .center
            textOverlay.isUserInteractionEnabled = true
            textOverlay.isEditable = false // Disable editing
            textOverlay.isScrollEnabled = false
        
        // Add to video player view (not main view) so it's on top of video
        videoPlayerView.addSubview(textOverlay)
        
        // Add to array to track multiple overlays
        textOverlays.append(textOverlay)
        
        // Create corresponding overlay element for tracking
        let overlayElement = OverlayElement(
            text: text,
            position: textOverlay.frame.origin,
            size: textOverlay.frame.size
        )
        overlayElements.append(overlayElement)
        
        // Add gesture recognizers to allow dragging of the overlay
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
        textOverlay.addGestureRecognizer(panGesture)
        
        print("✅ Added text overlay #\(textOverlays.count): '\(text)'")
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
        // Use the actual video content rect inside the player view (letterboxed area),
        // not the full view bounds, to keep positions consistent.
        let previewBounds = videoPlayerView.bounds
        let contentRect: CGRect
        if let layer = playerLayer {
            contentRect = layer.videoRect
        } else {
            contentRect = previewBounds
        }
        guard contentRect.width > 0, contentRect.height > 0 else { return .zero }
        
        let scaleX = videoSize.width / contentRect.width
        let scaleY = videoSize.height / contentRect.height
        
        // Position of overlay inside the content rect (top-left origin)
        let originInContentX = overlayFrame.origin.x - contentRect.origin.x
        let originInContentY = overlayFrame.origin.y - contentRect.origin.y
        
        let scaledWidth = overlayFrame.size.width * scaleX
        let scaledHeight = overlayFrame.size.height * scaleY
        let x = originInContentX * scaleX
        // Flip from top-left (UIKit) to bottom-left (video composition)
        let y = (contentRect.height - originInContentY - overlayFrame.size.height) * scaleY
        
        return CGRect(x: x, y: y, width: scaledWidth, height: scaledHeight)
    }
    
    //MARK: - Add emoji.png overlay
    // Add emoji overlay to the preview view
    func addEmojiOverlay(to view: UIView, emojiImage: UIImage) {
        let emojiView = UIImageView(image: emojiImage)
        emojiView.isUserInteractionEnabled = true
        
        // Offset position for multiple overlays to avoid stacking on top of each other
        let offsetX = CGFloat(emojiViews.count * 40)
        let offsetY = CGFloat(emojiViews.count * 40)
        emojiView.frame = CGRect(
            x: view.bounds.width / 2 - 50 + offsetX,
            y: view.bounds.height / 2 - 50 + offsetY,
            width: 100,
            height: 100
        ) // Default size and position
        emojiView.contentMode = .scaleAspectFit

        // Add gestures
        let panGesture = UIPanGestureRecognizer(target: self, action: #selector(handleEmojiDrag(_:)))
        emojiView.addGestureRecognizer(panGesture)

        let pinchGesture = UIPinchGestureRecognizer(target: self, action: #selector(handleEmojiResize(_:)))
        emojiView.addGestureRecognizer(pinchGesture)

        // Add to array to track multiple emoji overlays
        // Store both the view (for tracking) and the image (for export)
        emojiViews.append((view: emojiView, image: emojiImage))

        // Add the emoji overlay to the preview
        view.addSubview(emojiView)
        
        print("✅ Added emoji/image overlay #\(emojiViews.count)")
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
    
    /// Convert emoji frame from its superview into the `videoPlayerView` coordinate space.
    /// This frame is then further converted to video pixels by `convertEmojiOverlayFrame`.
    /// Gets the actual visible bounds accounting for transforms.
    func getEmojiFrame(on videoPlayerView: UIView, emojiView: UIImageView) -> CGRect {
        // Get the actual visible bounds accounting for transforms
        // Use the layer's presentation bounds which accounts for transforms
        let bounds = emojiView.bounds
        let center = emojiView.center
        
        // Calculate actual size from transform if present
        let transform = emojiView.transform
        var actualSize = bounds.size
        
        if transform != .identity {
            // Extract scale from transform matrix
            let scaleX = sqrt(transform.a * transform.a + transform.c * transform.c)
            let scaleY = sqrt(transform.b * transform.b + transform.d * transform.d)
            
            // Scale the size
            actualSize = CGSize(width: bounds.width * scaleX, height: bounds.height * scaleY)
        }
        
        // Create frame centered at the view's center
        var frame = CGRect(
            x: center.x - actualSize.width / 2,
            y: center.y - actualSize.height / 2,
            width: actualSize.width,
            height: actualSize.height
        )
        
        // Convert to video player view coordinate space
        if let superview = emojiView.superview {
            frame = superview.convert(frame, to: videoPlayerView)
        }
        
        return frame
    }
}
