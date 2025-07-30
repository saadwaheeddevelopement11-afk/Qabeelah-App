//
//  CustomFontView.swift
//  Qabeela
//
//  Created by macbook pro on 20/02/2025.
//

import UIKit

/// Protocol to apply custom fonts to UI components
protocol CustomFontApplicable {
    func applyFont()
}

/// Enum for available fonts
enum FontType: String {
    case regular = "Roboto-Regular"
    case bold = "Roboto-Bold"
    case semibold = "Roboto-SemiBold"
    case medium = "Roboto-Medium"
}

@IBDesignable
class CustomLabel: UILabel, CustomFontApplicable {

    @IBInspectable var fontType: String = "regular" {
        didSet { applyFont() }
    }

    @IBInspectable var customFontSize: CGFloat = 0 {
        didSet { applyFont() }
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        applyFont()
    }

    override func prepareForInterfaceBuilder() {
        super.prepareForInterfaceBuilder()
        applyFont()
    }
    
    func applyFont() {
        guard let fontName = FontType(rawValue: fontType.lowercased())?.rawValue else {return}// Change based on need
        print("🔍 Trying to apply font: \(fontName)")

        guard let customFont = UIFont(name: fontName, size: self.font?.pointSize ?? 17) else {
            print("⚠️ Invalid font type: \(fontName). Using system font.")
            return
        }
        self.font = customFont
        print("✅ Applied font: \(customFont.fontName)")
        
        if let testFont = UIFont(name: "Roboto-Bold", size: 17) {
            print("✅ UIFont loaded manually: \(testFont.fontName)")
        } else {
            print("❌ UIFont failed to load manually.")
        }
    }
}

@IBDesignable
class CustomButton: UIButton, CustomFontApplicable {

    @IBInspectable var fontType: String = "regular" {
        didSet { applyFont() }
    }

    @IBInspectable var customFontSize: CGFloat = 0 {
        didSet { applyFont() }
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        applyFont()
    }

    override func prepareForInterfaceBuilder() {
        super.prepareForInterfaceBuilder()
        applyFont()
    }

    func applyFont() {
        guard let selectedFont = FontType(rawValue: fontType.lowercased())?.rawValue else {
            print("⚠️ Invalid font type: \(fontType). Using system font.")
            return
        }

        let fontSize = customFontSize > 0 ? customFontSize : titleLabel?.font.pointSize ?? 17
        titleLabel?.font = UIFont(name: selectedFont, size: fontSize) ?? UIFont.systemFont(ofSize: fontSize)
    }
}

@IBDesignable
class CustomTextField: UITextField, CustomFontApplicable {

    @IBInspectable var fontType: String = "regular" {
        didSet { applyFont() }
    }

    @IBInspectable var customFontSize: CGFloat = 0 {
        didSet { applyFont() }
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        applyFont()
    }

    override func prepareForInterfaceBuilder() {
        super.prepareForInterfaceBuilder()
        applyFont()
    }
    
    func applyFont() {
        let fontName = FontType.regular.rawValue // Change based on need
        guard let customFont = UIFont(name: fontName, size: self.font?.pointSize ?? 17) else {
            print("⚠️ Invalid font type: \(fontName). Using system font.")
            return
        }
        self.font = customFont
        print("✅ Applied font: \(customFont.fontName)")
    }

//    func applyFont() {
//        guard let selectedFont = FontType(rawValue: fontType.lowercased())?.rawValue else {
//            print("⚠️ Font type '\(fontType)' not found. Available fonts: \(UIFont.familyNames)")
//            return
//        }
//
//        let fontSize = customFontSize > 0 ? customFontSize : font?.pointSize ?? 17
//        font = UIFont(name: selectedFont, size: fontSize) ?? UIFont.systemFont(ofSize: fontSize)
//    }
}

@IBDesignable
class CustomTextView: UITextView, CustomFontApplicable {

    @IBInspectable var fontType: String = "regular" {
        didSet { applyFont() }
    }

    @IBInspectable var customFontSize: CGFloat = 0 {
        didSet { applyFont() }
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        applyFont()
    }

    override func prepareForInterfaceBuilder() {
        super.prepareForInterfaceBuilder()
        applyFont()
    }

    func applyFont() {
        guard let selectedFont = FontType(rawValue: fontType.lowercased())?.rawValue else {
            print("⚠️ Invalid font type: \(fontType). Using system font.")
            return
        }

        let fontSize = customFontSize > 0 ? customFontSize : font?.pointSize ?? 17
        font = UIFont(name: selectedFont, size: fontSize) ?? UIFont.systemFont(ofSize: fontSize)
    }
}

