//
//  VideoPlayerView.swift
//  Qabeela
//
//  Created by macbook pro on 27/11/2024.
//

import UIKit

class VideoPlayerView: UIView {

    var panGesture: UIPanGestureRecognizer!
    var originalPosition: CGPoint = .zero
    var minimizedPosition: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupGestures()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupGestures()
    }

    private func setupGestures() {
        panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePanGesture(_:)))
//        addGestureRecognizer(panGesture)
    }

    @objc private func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        let translation = gesture.translation(in: superview)
        switch gesture.state {
        case .began:
            originalPosition = center
        case .changed:
            center = CGPoint(x: originalPosition.x + translation.x, y: originalPosition.y + translation.y)
        case .ended:
            if frame.origin.y > UIScreen.main.bounds.height * 0.5 {
                // Snap to minimized position
                minimizeToCorner()
            } else {
                // Snap back to fullscreen position
                maximizeToFullscreen()
            }
        default:
            break
        }
    }

    func minimizeToCorner() {
        minimizedPosition = CGPoint(x: UIScreen.main.bounds.width - 160, y: UIScreen.main.bounds.height - 240)
        UIView.animate(withDuration: 0.3) {
            self.frame = CGRect(x: self.minimizedPosition.x, y: self.minimizedPosition.y, width: 150, height: 150)
        }
    }

    func maximizeToFullscreen() {
        UIView.animate(withDuration: 0.3) {
            self.frame = UIScreen.main.bounds
        }
    }
}
