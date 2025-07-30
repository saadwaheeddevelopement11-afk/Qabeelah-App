//
//  Loader.swift
//  Qabeela
//
//  Created by macbook pro on 18/11/2024.
//

import UIKit
import Lottie

class Loader {
    static let shared = Loader()
    private var animationView: LottieAnimationView?
    private var overlayView: UIView?
    
    private init() {} // Private init for singleton
    
    /// Show the loader with a Lottie animation
    func showLoader(on view: UIView, lottieFileName: String = "anim_colorful_dots", loopMode: LottieLoopMode = .loop, viewSize: CGSize = CGSize(width: 200, height: 200)) {
        DispatchQueue.main.async {
            // Check if the loader is already displayed
            guard self.overlayView == nil else { return }
            
            // Create an overlay view
            let overlay = UIView(frame: view.bounds)
            overlay.backgroundColor = UIColor.black.withAlphaComponent(0.4)
            
            // Initialize Lottie AnimationView
            let animationView = LottieAnimationView(name: lottieFileName)
            animationView.frame = CGRect(x: 0, y: 0, width: viewSize.width, height: viewSize.height)
            animationView.center = overlay.center
            animationView.contentMode = .scaleAspectFit
            animationView.loopMode = loopMode
            animationView.play()
            
            // Add animationView to the overlay
            overlay.addSubview(animationView)
            view.addSubview(overlay)
            
            // Keep references
            self.animationView = animationView
            self.overlayView = overlay
        }
    }
    
    /// Hide the loader
    func hideLoader() {
        DispatchQueue.main.async {
            // Remove animation and overlay
            self.animationView?.stop()
            self.animationView?.removeFromSuperview()
            self.overlayView?.removeFromSuperview()
            
            // Clean up references
            self.animationView = nil
            self.overlayView = nil
        }
    }
}
