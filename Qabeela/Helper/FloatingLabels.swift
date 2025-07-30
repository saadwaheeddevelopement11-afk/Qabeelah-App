//
//  FloatingLabels.swift
//  Qabeela
//
//  Created by macbook pro on 22/07/2024.
//

import Foundation
import UIKit

class FloatingLabelTextField: UITextField {
    
    var floatingLabel: UILabel?
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setup()
    }
    
    private func setup() {
        addTarget(self, action: #selector(textFieldDidBeginEditing), for: .editingDidBegin)
        addTarget(self, action: #selector(textFieldDidEndEditing), for: .editingDidEnd)
        addTarget(self, action: #selector(textFieldDidChange), for: .editingChanged)
        self.textColor = .white
    }
    
    @objc private func textFieldDidBeginEditing() {
        if text == "" {
            animateFloatingLabel(up: true)
        }
    }
    
    @objc private func textFieldDidEndEditing() {
        if text == "" {
            animateFloatingLabel(up: false)
        }
    }
    
    @objc private func textFieldDidChange() {
        guard let floatingLabel = floatingLabel else { return }
        if text != "" {
            floatingLabel.alpha = 1.0
        }
    }
    
    func animateFloatingLabel(up: Bool, withConstant: CGFloat = 10.0) {
        guard let floatingLabel = floatingLabel else { return }
        let alpha: CGFloat = up ? 1.0 : 1.0
        let yOffset: CGFloat = up ? -withConstant : withConstant
        
        UIView.animate(withDuration: 0.3) {
            floatingLabel.alpha = alpha
            floatingLabel.frame.origin.y += yOffset
        }
    }
}
