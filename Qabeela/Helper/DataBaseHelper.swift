//
//  DataBaseHelper.swift
//  Garaj
//
//  Created by macbook pro on 09/04/2024.
//

import UIKit
import RealmSwift
import Photos
import CryptoKit

enum UploadStatuses: Int {
    case pendingUpload = 1
    case uploaded = 2
    case failToUpload = 3
    case cancelled = 5
}

enum VideoType: Int {
    case Reel = 1
    case video = 0
}

var galleryBackupCompleted = false

class DataBaseHelper {
    
    static let shared = DataBaseHelper()
    private var realm: Realm
    
    private init() {
        // Define your schema version
        let config = Realm.Configuration(
            schemaVersion: 2,  // Increment schema version
            migrationBlock: { migration, oldSchemaVersion in
                if oldSchemaVersion < 2 {
                    // Optionally remove duplicates or handle migration logic here
                }
            }
        )
        Realm.Configuration.defaultConfiguration = config
        
        // Initialize the Realm within a do-catch block to handle errors gracefully
        do {
            realm = try Realm()
        } catch {
            fatalError("Realm initialization failed: \(error)")
        }
    }
    
    func getDatabaseURL() -> URL? {
        return Realm.Configuration.defaultConfiguration.fileURL
    }
    
    func clearRealmDatabase() {
        let realm = try! Realm()
        
        try! realm.write {
            realm.deleteAll()
        }
        
        print("All Realm data cleared on logout.")
    }
}

class MediaRecord: Object {
    
    @objc dynamic var id: Int = 0
    @objc dynamic var serverId: Int = 0
    @objc dynamic var title = ""
    @objc dynamic var videoDescription: String = ""
    @objc dynamic var duration: Double = 0.0
    @objc dynamic var UploadId: Int = 0
    @objc dynamic var videoType: Int = 1 // 0 for image, 1 for video
    @objc dynamic var thumbnailData: Data?
    @objc dynamic var thumbnail: String = ""
    @objc dynamic var filePath: String = "" // For local
    @objc dynamic var uploadStatus: Int = 1 // Upload status
    @objc dynamic var createdAt = Date()
    let tags = List<String>()
    
    override static func primaryKey() -> String? {
        return "id"
    }
}

extension Realm {
    func generateID() -> Int {
        return (self.objects(MediaRecord.self).max(ofProperty: "id") as Int? ?? 0) + 1
    }
}

class NotificationRecord: Object {
    @Persisted(primaryKey: true) var id: String // Unique ID for the notification
    @Persisted var title: String = ""
    @Persisted var body: String = ""
    @Persisted var videoId: String = ""
    @Persisted var username: String = ""
    @Persisted var userImage: String = ""
    @Persisted var thumbnailImg: String = ""
    @Persisted var userId: String = ""
    @Persisted var receivedAt: Date = Date() // Timestamp for when the notification was received
}

class ContinueWatching: Object {
    @objc dynamic var videoID: Int = 0
    @objc dynamic var watchedDuration: Double = 0.0
    @objc dynamic var videoType: Int = 0
    
    override static func primaryKey() -> String? {
        return "videoID"
    }
}

class Sound: Object {
    @Persisted(primaryKey: true) var id: Int
    @Persisted var title: String
    @Persisted var soundPath: String
    @Persisted var localPath: String? // Stores the local path of the downloaded file

    convenience init(id: Int, title: String, soundPath: String) {
        self.init()
        self.id = id
        self.title = title
        self.soundPath = soundPath
    }
}

class VideoHistoryObject: Object {
    @Persisted(primaryKey: true) var videoID: Int? // Primary Key
    @Persisted var title: String?
    @Persisted var videoType: Int = 1
    @Persisted var userID: Int?
    @Persisted var username: String?
    @Persisted var avatar: String?
    @Persisted var thumbnail: String?
    @Persisted var videoLocation: String?
    @Persisted var duration: String?
    @Persisted var watchedDuration: Double = 0.0
    @Persisted var date = Date()

    convenience init(video: Video, watchedDuration: Double) {
        self.init()
        self.videoID = video.videoID
        self.title = video.title
        self.userID = video.userID
        self.username = video.username
        self.thumbnail = video.thumbnail
        self.videoLocation = video.videoLocation
        self.duration = video.duration
        self.watchedDuration = watchedDuration
        self.avatar = video.avatar
    }
}

