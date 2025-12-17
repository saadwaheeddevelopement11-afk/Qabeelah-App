//
//  VideoFileManager.swift
//  Qabeela
//
//  Created on 2025.
//

import UIKit
import Foundation

/// Manages persistent storage of video files for failed uploads
/// Videos are stored for 1 week and automatically deleted after expiration
class VideoFileManager {
    
    static let shared = VideoFileManager()
    
    private let fileManager = FileManager.default
    private let videoStorageDirectory: URL
    private let expirationDays: Int = 7 // 1 week
    
    private init() {
        // Create storage directory in Documents folder
        let documentsPath = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        videoStorageDirectory = documentsPath.appendingPathComponent("FailedUploadVideos", isDirectory: true)
        
        // Create directory if it doesn't exist
        createStorageDirectoryIfNeeded()
        
        // Clean up expired videos on initialization
        cleanupExpiredVideos()
    }
    
    // MARK: - Directory Management
    
    private func createStorageDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: videoStorageDirectory.path) {
            do {
                try fileManager.createDirectory(at: videoStorageDirectory, withIntermediateDirectories: true, attributes: nil)
                print("✅ Created video storage directory: \(videoStorageDirectory.path)")
            } catch {
                print("❌ Failed to create video storage directory: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Save Video File
    
    /// Saves a video file to persistent storage for retry purposes
    /// - Parameters:
    ///   - sourceURL: The original video file URL
    ///   - recordId: The MediaRecord ID to use as filename
    /// - Returns: The saved file path if successful, nil otherwise
    func saveVideoForRetry(sourceURL: URL, recordId: Int) -> String? {
        // Generate unique filename using record ID
        let fileName = "video_\(recordId).mp4"
        let destinationURL = videoStorageDirectory.appendingPathComponent(fileName)
        
        // Remove existing file if it exists
        if fileManager.fileExists(atPath: destinationURL.path) {
            do {
                try fileManager.removeItem(at: destinationURL)
            } catch {
                print("⚠️ Failed to remove existing file: \(error.localizedDescription)")
            }
        }
        
        // Copy file to persistent storage
        do {
            // Handle different source URL formats
            var sourcePath = sourceURL.path
            if sourcePath.hasPrefix("file://") {
                sourcePath = String(sourcePath.dropFirst(7))
            }
            
            let sourceFileURL = URL(fileURLWithPath: sourcePath)
            
            // Check if source file exists
            guard fileManager.fileExists(atPath: sourceFileURL.path) else {
                print("❌ Source file does not exist: \(sourceFileURL.path)")
                return nil
            }
            
            // Copy file
            try fileManager.copyItem(at: sourceFileURL, to: destinationURL)
            
            // Set expiration date (1 week from now)
            let expirationDate = Date().addingTimeInterval(TimeInterval(expirationDays * 24 * 60 * 60))
            
            // Store expiration date in file attributes
            let attributes: [FileAttributeKey: Any] = [
                .modificationDate: expirationDate
            ]
            try fileManager.setAttributes(attributes, ofItemAtPath: destinationURL.path)
            
            print("✅ Video saved for retry: \(destinationURL.path)")
            print("📅 Expiration date: \(expirationDate)")
            
            return destinationURL.path
        } catch {
            print("❌ Failed to save video for retry: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Get Video File Path
    
    /// Gets the persistent file path for a video record
    /// - Parameter recordId: The MediaRecord ID
    /// - Returns: The file path if it exists and is not expired, nil otherwise
    func getVideoFilePath(for recordId: Int) -> String? {
        let fileName = "video_\(recordId).mp4"
        let fileURL = videoStorageDirectory.appendingPathComponent(fileName)
        
        // Check if file exists
        guard fileManager.fileExists(atPath: fileURL.path) else {
            print("⚠️ Video file not found for record ID: \(recordId)")
            return nil
        }
        
        // Check if file is expired
        if isVideoExpired(fileURL: fileURL) {
            print("⚠️ Video file expired for record ID: \(recordId)")
            // Delete expired file
            deleteVideoFile(for: recordId)
            return nil
        }
        
        return fileURL.path
    }
    
    // MARK: - Check Expiration
    
    /// Checks if a video file has expired
    /// - Parameter fileURL: The file URL to check
    /// - Returns: True if expired, false otherwise
    func isVideoExpired(fileURL: URL) -> Bool {
        do {
            let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
            if let modificationDate = attributes[.modificationDate] as? Date {
                // Modification date stores the expiration date
                return Date() > modificationDate
            }
        } catch {
            print("⚠️ Failed to check expiration: \(error.localizedDescription)")
        }
        return false
    }
    
    /// Checks if a video file exists and is not expired for a given record ID
    /// - Parameter recordId: The MediaRecord ID
    /// - Returns: True if file exists and is valid, false otherwise
    func isVideoAvailable(for recordId: Int) -> Bool {
        guard let filePath = getVideoFilePath(for: recordId) else {
            return false
        }
        return fileManager.fileExists(atPath: filePath)
    }
    
    // MARK: - Delete Video File
    
    /// Deletes a video file for a given record ID
    /// - Parameter recordId: The MediaRecord ID
    func deleteVideoFile(for recordId: Int) {
        let fileName = "video_\(recordId).mp4"
        let fileURL = videoStorageDirectory.appendingPathComponent(fileName)
        
        if fileManager.fileExists(atPath: fileURL.path) {
            do {
                try fileManager.removeItem(at: fileURL)
                print("✅ Deleted video file for record ID: \(recordId)")
            } catch {
                print("❌ Failed to delete video file: \(error.localizedDescription)")
            }
        }
    }
    
    /// Deletes video file when upload is successful
    /// - Parameter recordId: The MediaRecord ID
    func deleteVideoFileOnSuccess(for recordId: Int) {
        deleteVideoFile(for: recordId)
    }
    
    // MARK: - Cleanup Expired Videos
    
    /// Cleans up all expired video files
    func cleanupExpiredVideos() {
        do {
            let files = try fileManager.contentsOfDirectory(at: videoStorageDirectory, includingPropertiesForKeys: [.contentModificationDateKey], options: [])
            
            var deletedCount = 0
            for fileURL in files {
                if isVideoExpired(fileURL: fileURL) {
                    try fileManager.removeItem(at: fileURL)
                    deletedCount += 1
                    print("🗑️ Deleted expired video: \(fileURL.lastPathComponent)")
                }
            }
            
            if deletedCount > 0 {
                print("✅ Cleaned up \(deletedCount) expired video(s)")
            }
        } catch {
            print("❌ Failed to cleanup expired videos: \(error.localizedDescription)")
        }
    }
    
    /// Gets the expiration date for a video file
    /// - Parameter recordId: The MediaRecord ID
    /// - Returns: The expiration date if file exists, nil otherwise
    func getExpirationDate(for recordId: Int) -> Date? {
        let fileName = "video_\(recordId).mp4"
        let fileURL = videoStorageDirectory.appendingPathComponent(fileName)
        
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        
        do {
            let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
            return attributes[.modificationDate] as? Date
        } catch {
            print("⚠️ Failed to get expiration date: \(error.localizedDescription)")
            return nil
        }
    }
    
    // MARK: - Storage Info
    
    /// Gets total size of stored videos
    /// - Returns: Total size in bytes
    func getTotalStorageSize() -> Int64 {
        do {
            let files = try fileManager.contentsOfDirectory(at: videoStorageDirectory, includingPropertiesForKeys: [.fileSizeKey], options: [])
            
            var totalSize: Int64 = 0
            for fileURL in files {
                if let fileSize = try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    totalSize += Int64(fileSize)
                }
            }
            return totalSize
        } catch {
            print("⚠️ Failed to calculate storage size: \(error.localizedDescription)")
            return 0
        }
    }
}

