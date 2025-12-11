//
//  RecentUploadsVC.swift
//  Qabeela
//
//  Created by macbook pro on 20/01/2025.
//

import UIKit
import RealmSwift
import Lottie

enum selection {
    case videos
    case moods
    case allRecords
}

protocol UploadMediaDelegate {
    func diduploadSuccessfully(success: Bool)
    func didRequestRetryUpload(for record: MediaRecord)
    func didRequestCancelUpload(for record: MediaRecord)
    func didRequestDeleteUpload(for record: MediaRecord)
}

class RecentUploadsVC: QabeelaBaseViewController {
    
    @IBOutlet weak var yourVideosTitleLbl: UILabel!
    @IBOutlet weak var recentsTblView: UITableView!
    @IBOutlet weak var allBtn: UIButton!
    @IBOutlet weak var videoBtn: UIButton!
    @IBOutlet weak var moodsBtn: UIButton!
    @IBOutlet weak var noDataLabel: UILabel!
    
    @IBOutlet weak var allLbl: UILabel!
    @IBOutlet weak var videoLbl: UILabel!
    @IBOutlet weak var moodsLbl: UILabel!
    
    @IBOutlet weak var allContView: UIView!
    @IBOutlet weak var videoContView: UIView!
    @IBOutlet weak var moodsContView: UIView!
    
    var notificationToken: NotificationToken?
    
    var videosRecords: Results<MediaRecord>?
    var moodsRecords: Results<MediaRecord>?
    var allRecordsMedia: Results<MediaRecord>?
    
    var videos = [Video]()
    var reels = [Reel]()
    
    var uploadDelegate: UploadMediaDelegate?
    
    var selection: selection = .allRecords

    override func viewDidLoad() {
        super.viewDidLoad()
        
        allContView.backgroundColor = .white
        allLbl.textColor = .black
        videoContView.backgroundColor = UIColor(named: "grayColorBg")
        videoLbl.textColor = .white
        moodsContView.backgroundColor = UIColor(named: "grayColorBg")
        moodsLbl.textColor = .white
        
        recentsTblView.delegate = self
        recentsTblView.dataSource = self
        recentsTblView.register(UINib(nibName: "RecentUploadsCell", bundle: .main), forCellReuseIdentifier: "RecentUploadsCell")
        
        yourVideosTitleLbl.font = UIFont(name: "Roboto-Bold", size: 20)
        
        let realm = try! Realm()
        let allRecords = realm.objects(MediaRecord.self).sorted(byKeyPath: "createdAt", ascending: false)
        self.allRecordsMedia = allRecords
        videosRecords = allRecords.filter("videoType == 0")
        moodsRecords = allRecords.filter("videoType == 1")
        
        notificationToken = allRecords.observe { changes in
            switch changes {
            case .initial:
                self.recentsTblView.reloadData()
            case .update(let results, let deletions, let insertions, let modifications):
                print("Results count: \(results.count)")
                print("Deletions: \(deletions)")
                print("Insertions: \(insertions)")
                print("Modifications: \(modifications)")
                guard deletions.count + insertions.count + modifications.count > 0 else { return }
                self.allRecordsMedia = results
                
                self.recentsTblView.beginUpdates()
                self.recentsTblView.deleteRows(at: deletions.map { IndexPath(row: $0, section: 0) }, with: .automatic)
                self.recentsTblView.insertRows(at: insertions.map { IndexPath(row: $0, section: 0) }, with: .automatic)
                self.recentsTblView.reloadRows(at: modifications.map { IndexPath(row: $0, section: 0) }, with: .automatic)
                self.recentsTblView.endUpdates()
            case .error(let error):
                print("Error: \(error)")
            }
        }
    }
    
    override func onNetworkReconnect() {
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        print("Reconnedted to network, at \(self)")
    }

    deinit {
        notificationToken?.invalidate()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        uploadDelegate?.diduploadSuccessfully(success: true)
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func allBtn(_ sender: UIButton) {
        sender.backgroundColor = .clear
        selection = .allRecords
        updateSelection(for: sender)
        videoContView.backgroundColor = UIColor(named: "grayColorBg")
        videoLbl.textColor = .white
        moodsContView.backgroundColor = UIColor(named: "grayColorBg")
        moodsLbl.textColor = .white
        
        allRecordsMedia = try! Realm().objects(MediaRecord.self)
        recentsTblView.reloadData()
        updateNoDataMessage()
    }
    
    @IBAction func videosBtn(_ sender: UIButton) {
        sender.backgroundColor = .clear
        selection = .videos
        updateSelection(for: sender)
        allContView.backgroundColor = UIColor(named: "grayColorBg")
        allLbl.textColor = .white
        moodsContView.backgroundColor = UIColor(named: "grayColorBg")
        moodsLbl.textColor = .white
        
        allRecordsMedia = videosRecords
        recentsTblView.reloadData()
        updateNoDataMessage()
    }
    
    @IBAction func moodsBtn(_ sender: UIButton) {
        sender.backgroundColor = .clear
        selection = .moods
        updateSelection(for: sender)
        videoContView.backgroundColor = UIColor(named: "grayColorBg")
        videoLbl.textColor = .white
        allContView.backgroundColor = UIColor(named: "grayColorBg")
        allLbl.textColor = .white
        
        allRecordsMedia = moodsRecords
        recentsTblView.reloadData()
        updateNoDataMessage()
    }
    
    private func updateSelection(for button: UIButton) {
        // Reset all button styles
        switch button {
        case allBtn:
            print("All button selected")
            allContView.backgroundColor = .white
            allLbl.textColor = .black
        case videoBtn:
            print("Video button selected")
            videoContView.backgroundColor = .white
            videoLbl.textColor = .black
        case moodsBtn:
            print("Moods button selected")
            moodsContView.backgroundColor = .white
            moodsLbl.textColor = .black
        default:
            print("Unknown")
        }
    }
    
    func updateNoDataMessage() {
        if allRecordsMedia?.isEmpty ?? true {
            noDataLabel.isHidden = false
            noDataLabel.text = getMessageForCurrentTab()
            recentsTblView.isHidden = true
        } else {
            noDataLabel.isHidden = true
            recentsTblView.isHidden = false
        }
    }

    private func getMessageForCurrentTab() -> String {
        if allRecordsMedia == videosRecords {
            return "No videos uploaded"
        } else if allRecordsMedia == moodsRecords {
            return "No moods uploaded"
        } else {
            return "No media uploaded"
        }
    }
    
    func getVideoByUserVideoId(videoId: Int, videoType: VideoType) {
        
        Loader.shared.showLoader(on: self.view)
        let apiUrl = Constants().kBaseURL + "/video_by_user?video_id=\(videoId)"
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print(response as Any)
            self.videos = self.parseJSON(data: response)
            if videoType == .Reel {
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                    self.reels = self.parseReels(data: response)
                    vc.paginatedReels?.data = self.reels
                    vc.reels = self.reels
                    vc.currentPlayingIndex = IndexPath(index: 0)
                    vc.playReelID = self.reels.first?.videoID
                    vc.currentPage = 1
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            } else {
                if let videoPlayerVC = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                    videoPlayerVC.selectedVideo = self.videos.first
                    self.navigationController?.pushViewController(videoPlayerVC, animated: true)
                    guard let storedVC = storedPlayerVC else {
                        return
                    }

                    // Stop PiP before restoring
                    if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                        pipController.stopPictureInPicture()
                    }
                }
            }
        }
    }
    
    func parseReels(data: Data) -> [Reel] {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode([Reel].self, from: data)
            return reels
        } catch {
            print(error)
            handleDecodingError(error)
            return []
        }
    }
    
    @objc func cancelUpload(_ sender: UIButton) {
        guard let record = allRecordsMedia?[sender.tag] else { return }
        uploadDelegate?.didRequestCancelUpload(for: record)
    }
    
    @objc func retryUpload(_ sender: UIButton) {
        guard let record = allRecordsMedia?[sender.tag] else { return }
        
        // Check if file still exists
        guard let filePath = getFilePath(for: record) else {
            showToast(message: "Original file not found. Cannot retry upload.")
            return
        }
        
        // Show confirmation alert
        let alert = UIAlertController(
            title: "Retry Upload",
            message: "Do you want to retry uploading this \(record.videoType == 1 ? "mood" : "video")?",
            preferredStyle: .alert
        )
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
            self?.performRetryUpload(for: record, filePath: filePath)
        })
        
        present(alert, animated: true)
    }
    
    // MARK: - Animation Helper
    
    /// Adds a Lottie animation directly to the status image view
    private func addLottieAnimation(to imageView: UIImageView, fileName: String) {
        // Remove any existing animations first
        imageView.subviews.forEach { $0.removeFromSuperview() }
        
        // Create Lottie animation view
        let animationView = LottieAnimationView(name: fileName)
        animationView.frame = imageView.bounds
        animationView.contentMode = .scaleAspectFit
        animationView.loopMode = .loop
        animationView.play()
        
        // Add to image view
        imageView.addSubview(animationView)
        
        // Set up constraints to fill the image view
        animationView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            animationView.topAnchor.constraint(equalTo: imageView.topAnchor),
            animationView.leadingAnchor.constraint(equalTo: imageView.leadingAnchor),
            animationView.trailingAnchor.constraint(equalTo: imageView.trailingAnchor),
            animationView.bottomAnchor.constraint(equalTo: imageView.bottomAnchor)
        ])
    }
    
    private func getFilePath(for record: MediaRecord) -> String? {
        // First try to get from record's filePath
        if !record.filePath.isEmpty {
            // Remove file:// prefix if present
            var path = record.filePath.replacingOccurrences(of: "file://", with: "")
            if FileManager.default.fileExists(atPath: path) {
                return path
            }
            // Try with original path
            if FileManager.default.fileExists(atPath: record.filePath) {
                return record.filePath
            }
        }
        return nil
    }
    
    private func performRetryUpload(for record: MediaRecord, filePath: String) {
        // Update status to uploading
        let realm = try! Realm()
        try! realm.write {
            record.uploadStatus = UploadStatuses.pendingUpload.rawValue
        }
        
        // Reload the table to show uploading state
        recentsTblView.reloadData()
        
        // Get thumbnail URL
        guard let thumbnailURL = URL(string: record.thumbnail) else {
            showToast(message: "Thumbnail URL not found")
            try! realm.write {
                record.uploadStatus = UploadStatuses.failToUpload.rawValue
            }
            return
        }
        
        // Start upload using UploadService
        UploadService.shared.startUploadProcess(
            for: record,
            filePath: filePath,
            thumbnailURL: thumbnailURL
        ) { [weak self] (success: Bool) in
            DispatchQueue.main.async {
                if success {
                    self?.showToast(message: "Upload started successfully")
                } else {
                    self?.showToast(message: "Failed to start upload")
                }
            }
        }
    }
}

extension RecentUploadsVC: UITableViewDelegate, UITableViewDataSource {
 
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return allRecordsMedia?.count ?? 0
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "RecentUploadsCell", for: indexPath) as? RecentUploadsCell else {
            return UITableViewCell()
        }
        
        let mediaRecord: MediaRecord
        if let allRecordsMedia = allRecordsMedia {
            mediaRecord = allRecordsMedia[indexPath.row]
        } else {
            return UITableViewCell() // Handle empty state
        }
        
        // Populate the cell
        cell.titlelbl.text = mediaRecord.title
        cell.descriptionLbl.text = mediaRecord.videoDescription
        
        // Clean up any existing animations or images
        cell.statusImg.subviews.forEach { $0.removeFromSuperview() }
        cell.statusImg.image = nil
        
        switch mediaRecord.uploadStatus {
        case 1:
            cell.statusLbl.text = mediaRecord.videoType == 1 ? "Mood Uploading" : "Video Uploading"
            // Add lottie animation directly to the cell's statusImg
            addLottieAnimation(to: cell.statusImg, fileName: "inProgress")
        case 2:
            cell.statusLbl.text = mediaRecord.videoType == 1 ? "Mood Uploaded" : "Video Uploaded"
            cell.statusImg.image = UIImage(named: "greenTick")
        case 3:
            cell.statusLbl.text = mediaRecord.videoType == 1 ? "Mood Uploading failed" : "Video Uploading failed"
            cell.statusImg.image = UIImage(named: "cross")
        case 5:
            cell.statusLbl.text = mediaRecord.videoType == 1 ? "Mood Cancelled Uploading" : "Video Cancelled Uploading"
            cell.statusImg.image = UIImage(named: "cross")
        default:
            cell.statusLbl.text = "unknown"
            cell.statusImg.image = UIImage(named: "cross")
        }
        
        cell.thumbnailImg.image = UIImage(named: "placeholder") // Set a placeholder image

        if let thumbnailData = mediaRecord.thumbnailData, let thumbnailImage = UIImage(data: thumbnailData) {
            cell.thumbnailImg.image = thumbnailImage
        }
        
        // Configure cancel button (only show for uploading items)
        cell.cancelBtn.isHidden = !(mediaRecord.uploadStatus == 1)
        cell.cancelBtn.tag = indexPath.row
        cell.cancelBtn.addTarget(self, action: #selector(cancelUpload(_:)), for: .touchUpInside)
        
        // Configure retry button (only show for failed uploads)
        cell.retryBtn.isHidden = !(mediaRecord.uploadStatus == UploadStatuses.failToUpload.rawValue)
        cell.retryBtn.tag = indexPath.row
        cell.retryBtn.addTarget(self, action: #selector(retryUpload(_:)), for: .touchUpInside)
        
        // Style retry button
        if !cell.retryBtn.isHidden {
            cell.retryBtn.setTitle("Retry", for: .normal)
            cell.retryBtn.backgroundColor = .clear
            cell.retryBtn.setTitleColor(UIColor.appRed, for: .normal)
            cell.retryBtn.layer.cornerRadius = 4
        }
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print(indexPath.row)
        
        let records = selection == .allRecords ? allRecordsMedia : selection == .moods ? moodsRecords : videosRecords
        
        guard let record = records?[indexPath.row] else { return }

        switch record.uploadStatus {
        case 1:
            showToast(message: "This video is currently uploading. Please wait.")
            return
        case 3:
            showToast(message: "Upload failed")
            return
        case 5:
            showToast(message: "Upload was cancelled.")
            return
        default:
            break
        }

        self.getVideoByUserVideoId(videoId: record.serverId, videoType: VideoType(rawValue: record.videoType) ?? .video)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 120
    }
}

extension RecentUploadsVC {
    
    @IBAction func addEntryToDB() {
        addNewEntry()
    }
    
    @IBAction func updateEntry() {
        updateLocalDatabase()
    }
    
    //MARK: - Testing Data
    private func updateLocalDatabase() {
        guard let allRecordsMedia = allRecordsMedia, !allRecordsMedia.isEmpty else {
            print("No records available in the database.")
            return
        }

        // Select a random record
        let randomIndex = Int.random(in: 0..<allRecordsMedia.count)
        let randomVideo = allRecordsMedia[randomIndex]
        
        // Access the Realm database
        let realm = try! Realm()
        // Fetch the video record by primary key (id)
        if let videoEntry = realm.object(ofType: MediaRecord.self, forPrimaryKey: randomVideo.id) {
            try! realm.write {
                // Assign a random video type
                videoEntry.uploadStatus = Int.random(in: 1...3)
            }
            print("Video entry updated in local database with id: \(videoEntry.id)")
        } else {
            print("Record not found for id: \(randomVideo.id)")
        }
    }
    
    func addNewEntry() {
        
        guard let thumbnailImage = UIImage(named: "testImage") else {
            print("Thumbnail image not selected")
            showToast(message: "Thumbnail image not selected", font: UIFont(name: "Lexend", size: 14) ?? .systemFont(ofSize: 14))
            return
        }
        
        // Convert UIImage to Data
        guard let thumbnailData = thumbnailImage.jpegData(compressionQuality: 0.8) else {
            print("Failed to convert thumbnail image to data")
            return
        }
        
        let realm = try! Realm()
        
        let number = Int.random(in: 1...100)
        let videoType = Int.random(in: 0...1)
        // Create the new MediaRecord object
        let item = MediaRecord()
        item.id = realm.generateID()
        item.title = "Test Title \(number)"
        item.videoDescription = "Test Description \(number)"
        item.duration = Double(number)
        item.UploadId = 0
        item.thumbnailData = thumbnailData
        item.videoType = videoType
        item.thumbnail = ""
        item.filePath = ""
        item.uploadStatus = 1
        item.createdAt = Date()
        
        // Add the new MediaRecord to Realm database inside a write transaction
        try! realm.write {
            realm.add(item)
            print("Added a new MediaRecord to Realm database")
        }
    }
}
