//
//  LoginVCExtension.swift
//  Qabeela
//
//  Created by macbook pro on 22/07/2024.
//

import Foundation

extension LoginVC {
    
    /// Validate phone number or email for signup
    func validateSignup(input: String?) -> String {
        guard let input = input, !input.isEmpty else {
            return "Please enter phone number or email"
        }

        // Check if input is a phone number
        if isValidPhone(phone: input) {
            return "phone"
        }
        
        // Check if input is a valid email
        if isValidEmail(email: input) {
            return "email"
        }
        
        return "Please enter a valid phone number or email"
    }
    
    /// Validate phone number using regex for Pakistani numbers (starting with 92 or 0, followed by 10 digits)
    private func isValidPhone(phone: String) -> Bool {
        var number = phone.replacingOccurrences(of: "-", with: "")
        
        // If the number starts with "0", remove "0" and prepend "92" for Pakistani format
        if number.hasPrefix("0") {
            number = "92" + number.dropFirst() // Drop the first "0" and add "92"
        }
        
        // If the number starts with "92", leave it as is
        else if !number.hasPrefix("92") {
            return false // If it doesn't start with "92" or "0", it's invalid
        }
        
        // Regex to match phone numbers starting with "92" or "0", followed by exactly 10 digits
        let pakistaniPhoneRegex = "^(92)[0-9]{10}$" // Ensure that after "92", we have exactly 10 digits
        let phonePredicate = NSPredicate(format: "SELF MATCHES %@", pakistaniPhoneRegex)
        return phonePredicate.evaluate(with: number)
    }

    /// Validate email using regex
    private func isValidEmail(email: String) -> Bool {
        // Simple email regex validation
        let emailRegex = "^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}$"
        let emailTest = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailTest.evaluate(with: email)
    }
    
    /// Format phone number with mask
    func format(with mask: String, text: String) -> String {
        let numbers = text.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        var result = ""
        var index = numbers.startIndex
        
        for ch in mask where index < numbers.endIndex {
            if ch == "X" {
                result.append(numbers[index])
                index = numbers.index(after: index)
            } else {
                result.append(ch)
            }
        }
        return result
    }
}
