//
//  VideoPlayerTransitionAnimator.swift
//  Qabeela
//
//  Created by macbook pro on 28/02/2025.
//

import UIKit

class VideoPlayerTransitionAnimator: NSObject, UIViewControllerAnimatedTransitioning {
    var isPresenting: Bool = true
    var originFrame: CGRect = .zero
    
    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval {
        return 0.3
    }
    
    func animateTransition(using transitionContext: UIViewControllerContextTransitioning) {
        guard let toView = transitionContext.view(forKey: .to),
              let fromView = transitionContext.view(forKey: .from) else {
            transitionContext.completeTransition(false)
            return
        }
        
        let containerView = transitionContext.containerView
        
        if isPresenting {
            // Presenting animation (expand from thumbnail to fullscreen)
            
            toView.frame = originFrame
            toView.layer.cornerRadius = 12
            toView.clipsToBounds = true
            
            containerView.addSubview(toView)
            
            UIView.animate(withDuration: transitionDuration(using: transitionContext), animations: {
                toView.frame = containerView.bounds
                toView.layer.cornerRadius = 0
            }) { _ in
                transitionContext.completeTransition(true)
            }
            
        } else {
            // Dismissing animation (shrink back to thumbnail)
            
            UIView.animate(withDuration: transitionDuration(using: transitionContext), animations: {
                fromView.frame = self.originFrame
                fromView.layer.cornerRadius = 12
            }) { _ in
                fromView.removeFromSuperview()
                transitionContext.completeTransition(true)
            }
        }
    }
}
