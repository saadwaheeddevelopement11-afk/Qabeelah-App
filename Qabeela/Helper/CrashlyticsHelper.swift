//
//  CrashlyticsHelper.swift
//  Qabeela
//
//  Created on 2025.
//

import Foundation
import FirebaseCrashlytics

/// Helper class for Firebase Crashlytics logging and error reporting
class CrashlyticsHelper {
    
    // MARK: - Log Non-Fatal Errors
    /// Logs a non-fatal error to Crashlytics
    /// - Parameters:
    ///   - error: The error to log
    ///   - userInfo: Optional dictionary with additional context
    static func logError(_ error: Error, userInfo: [String: Any]? = nil) {
        let nsError = error as NSError
        let crashlyticsError = NSError(
            domain: nsError.domain,
            code: nsError.code,
            userInfo: nsError.userInfo
        )
        
        if let userInfo = userInfo {
            for (key, value) in userInfo {
                Crashlytics.crashlytics().setCustomValue(value, forKey: key)
            }
        }
        
        Crashlytics.crashlytics().record(error: crashlyticsError)
    }
    
    // MARK: - Log Custom Messages
    /// Logs a custom message to Crashlytics
    /// - Parameter message: The message to log
    static func logMessage(_ message: String) {
        Crashlytics.crashlytics().log(message)
    }
    
    // MARK: - Set Custom Keys
    /// Sets a custom key-value pair for crash reports
    /// - Parameters:
    ///   - value: The value to set
    ///   - key: The key name
    static func setCustomValue(_ value: Any, forKey key: String) {
        Crashlytics.crashlytics().setCustomValue(value, forKey: key)
    }
    
    // MARK: - Set User ID
    /// Sets the user ID for crash reports
    /// - Parameter userId: The user ID string
    static func setUserID(_ userId: String) {
        Crashlytics.crashlytics().setUserID(userId)
    }
    
    // MARK: - Log API Errors
    /// Logs API-related errors with context
    /// - Parameters:
    ///   - error: The error
    ///   - endpoint: The API endpoint that failed
    ///   - method: The HTTP method used
    static func logAPIError(_ error: Error, endpoint: String, method: String = "GET") {
        setCustomValue(endpoint, forKey: "api_endpoint")
        setCustomValue(method, forKey: "http_method")
        logError(error, userInfo: [
            "endpoint": endpoint,
            "method": method
        ])
    }
    
    // MARK: - Log Network Errors
    /// Logs network-related errors
    /// - Parameters:
    ///   - error: The network error
    ///   - url: The URL that failed
    static func logNetworkError(_ error: Error, url: String) {
        setCustomValue(url, forKey: "network_url")
        logError(error, userInfo: [
            "url": url,
            "error_type": "network_error"
        ])
    }
}

