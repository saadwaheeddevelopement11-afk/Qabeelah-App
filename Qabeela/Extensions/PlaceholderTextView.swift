//
//  PlaceholderTextView.swift
//  Qabeela
//
//  Created by macbook pro on 17/12/2024.
//

import UIKit

class PlaceholderTextView: UITextView {
    
    private var placeholderLabel: UILabel!
    
    @IBInspectable var placeholder: String = "" {
        didSet {
            placeholderLabel.text = placeholder
        }
    }
    
    @IBInspectable var placeholderColor: UIColor = .darkGray {
        didSet {
            placeholderLabel.textColor = placeholderColor.withAlphaComponent(0.8)
        }
    }
    
    override var text: String! {
        didSet {
            checkPlaceholderVisibility()
        }
    }
    
    override var font: UIFont? {
        didSet {
            placeholderLabel.font = font
        }
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupPlaceholder()
    }
    
    private func setupPlaceholder() {
        placeholderLabel = UILabel()
        placeholderLabel.text = placeholder
        placeholderLabel.font = font ?? UIFont.systemFont(ofSize: 14)
        placeholderLabel.textColor = placeholderColor
        placeholderLabel.numberOfLines = 0
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(placeholderLabel)
        
        // Set constraints for placeholder
        NSLayoutConstraint.activate([
            placeholderLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 5),
            placeholderLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -5),
            placeholderLabel.topAnchor.constraint(equalTo: topAnchor, constant: 8)
        ])
        
        delegate = self
        checkPlaceholderVisibility()
    }
    
    private func checkPlaceholderVisibility() {
        placeholderLabel.isHidden = !text.isEmpty
    }
}

extension PlaceholderTextView: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        checkPlaceholderVisibility()
    }
}
