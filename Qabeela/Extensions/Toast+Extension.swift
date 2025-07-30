//
//  Toast+Extension.swift
//  Garaj
//
//  Created by macbook pro on 12/07/2024.
//

import Foundation
import UIKit

extension UIViewController {
    
    private static var toastQueue = [String]()
    private static var isShowingToast = false
    
    func showToast(message: String, font: UIFont = UIFont.systemFont(ofSize: 14)) {
        UIViewController.toastQueue.append(message)
        DispatchQueue.main.async {
            self.displayNextToast(font: font)
        }
    }
    
    private func displayNextToast(font: UIFont) {
        guard !UIViewController.isShowingToast, !UIViewController.toastQueue.isEmpty else { return }
        
        UIViewController.isShowingToast = true
        let message = UIViewController.toastQueue.removeFirst()
        
        let toastLabel = UILabel()
        toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        toastLabel.textColor = UIColor.white
        toastLabel.font = font
        toastLabel.textAlignment = .center
        toastLabel.text = message
        toastLabel.numberOfLines = 0
        toastLabel.sizeToFit()
        
        let maxWidth = self.view.frame.size.width - 100
        let width = min(maxWidth, toastLabel.frame.size.width)
        toastLabel.frame = CGRect(x: (self.view.frame.size.width / 2) - width / 2, y: self.view.frame.size.height - 150, width: width + 20, height: 35)
        toastLabel.layer.cornerRadius = 10
        toastLabel.clipsToBounds = true
        toastLabel.alpha = 0
        
        self.view.addSubview(toastLabel)
        
        UIView.animate(withDuration: 0.5, delay: 0, options: .curveEaseIn, animations: {
            toastLabel.alpha = 1.0
        }, completion: { _ in
            UIView.animate(withDuration: 3.0, delay: 1, options: .curveEaseOut, animations: {
                toastLabel.alpha = 0.0
            }, completion: { _ in
                toastLabel.removeFromSuperview()
                UIViewController.isShowingToast = false
                self.displayNextToast(font: font)
            })
        })
    }
}
