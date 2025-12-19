//
//  WatchHistoryViewController.swift
//  Qabeela
//
//  Created by macbook pro on 20/11/2024.
//

import UIKit
import RealmSwift

class WatchHistoryViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var historyTblView: UITableView!
    @IBOutlet weak var videoBtn: UIButton!
    @IBOutlet weak var moodsBtn: UIButton!
    
    @IBOutlet weak var videoLbl: UILabel!
    @IBOutlet weak var moodsLbl: UILabel!
    
    @IBOutlet weak var videoContView: UIView!
    @IBOutlet weak var moodsContView: UIView!
    
    @IBOutlet weak var noDataLabel: UILabel!
    
    // Changed from Realm Results to arrays for server-based data
    var allHistoryItems: [VideoTimeItem] = []
    var videosRecords: [VideoTimeItem] = []
    var moodsRecords: [VideoTimeItem] = []
    var watchedVideos: [VideoTimeItem] = [] // Current filtered list
    
    var selection: selection = .videos
    
    var videos = [Video]()
    var reels = [Reel]()

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        historyTblView.delegate = self
        historyTblView.dataSource = self
        
        let nib = UINib(nibName: "HomeVideosCell", bundle: .main)
        let nib2 = UINib(nibName: "WatchHistoryTableViewCellNew", bundle: .main)
        historyTblView.register(nib, forCellReuseIdentifier: "HomeVideosCell")
        historyTblView.register(nib2, forCellReuseIdentifier: "WatchHistoryTableViewCellNew")
        
        selection = .videos
        updateSelection(for: videoBtn)
        moodsContView.backgroundColor = UIColor(named: "grayColorBg")
        moodsLbl.textColor = .white
        videoContView.backgroundColor = .white
        videoLbl.textColor = .black
        
        // Fetch history from server
        fetchWatchHistory()
    }
    
    func fetchWatchHistory() {
        Loader.shared.showLoader(on: self.view)
        VideoHistoryService.shared.fetchVideoTimeList(pageNumber: 1, perPage: 100) { [weak self] items, error in
            guard let self = self else { return }
            Loader.shared.hideLoader()
            
            if let error = error {
                print("⚠️ Failed to fetch watch history: \(error.localizedDescription)")
                self.allHistoryItems = []
                self.videosRecords = []
                self.moodsRecords = []
                self.watchedVideos = []
                DispatchQueue.main.async {
                    self.updateNoDataMessage()
                    self.historyTblView.reloadData()
                }
                return
            }
            
            guard let items = items else {
                self.allHistoryItems = []
                self.videosRecords = []
                self.moodsRecords = []
                self.watchedVideos = []
                DispatchQueue.main.async {
                    self.updateNoDataMessage()
                    self.historyTblView.reloadData()
                }
                return
            }
            
            self.allHistoryItems = items
            // Filter videos (is_short == 0) and moods (is_short == 1)
            self.videosRecords = items.filter { $0.isShort == 0 }
            self.moodsRecords = items.filter { $0.isShort == 1 }
            
            // Set initial watched videos based on selection
            self.watchedVideos = self.selection == .videos ? self.videosRecords : self.moodsRecords
            
            DispatchQueue.main.async {
                self.updateNoDataMessage()
                self.historyTblView.reloadData()
            }
        }
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Refresh data when view appears
        fetchWatchHistory()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func videosBtn(_ sender: UIButton) {
        sender.backgroundColor = .clear
        selection = .videos
        updateSelection(for: sender)
        moodsContView.backgroundColor = UIColor(named: "grayColorBg")
        moodsLbl.textColor = .white
        
        watchedVideos = videosRecords
        historyTblView.reloadData()
        updateNoDataMessage()
    }
    
    @IBAction func moodsBtn(_ sender: UIButton) {
        sender.backgroundColor = .clear
        selection = .moods
        updateSelection(for: sender)
        videoContView.backgroundColor = UIColor(named: "grayColorBg")
        videoLbl.textColor = .white
        
        watchedVideos = moodsRecords
        historyTblView.reloadData()
        updateNoDataMessage()
    }
    
    func updateNoDataMessage() {
        if selection == .videos && videosRecords.isEmpty {
            noDataLabel.isHidden = false
            noDataLabel.text = getMessageForCurrentTab()
            historyTblView.isHidden = true
        } else if selection == .moods && moodsRecords.isEmpty {
            noDataLabel.isHidden = false
            noDataLabel.text = getMessageForCurrentTab()
            historyTblView.isHidden = true
        } else {
            historyTblView.isHidden = false
            noDataLabel.isHidden = true
        }
    }
    
    private func updateSelection(for button: UIButton) {
        // Reset all button styles
        switch button {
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
    
    private func getMessageForCurrentTab() -> String {
        if selection == .videos {
            return "No videos found"
        } else  {
            return "No moods found"
        }
    }
    
    func getVideoByVideoId(videoId: Int, resumeDuration: Double = 0) {
        
        Loader.shared.showLoader(on: self.view)
        let apiUrl = Constants().kBaseURL + "/videos?video_id=\(videoId)"
        getApiResponseWithString(api: apiUrl, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print(response as Any)
            self.videos = self.parseJSON(data: response)
            if self.videos.first?.isShort == 1 {
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
                    
                    self.reels = self.parseReels(data: response) ?? []
                    vc.paginatedReels?.data = self.reels
                    vc.reels = self.reels
                    vc.currentPlayingIndex = IndexPath(index: 0)
                    vc.playReelID = self.reels.first?.videoID
                    vc.currentPage = 1
                    self.navigationController?.pushViewController(vc, animated: true)
                }
            } else {
                if let videoPlayerVC = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
                    if var selectedVideo = self.videos.first {
                        if resumeDuration > 0 {
                            selectedVideo.watchedDuration = resumeDuration
                        }
                        videoPlayerVC.selectedVideo = selectedVideo
                    } else {
                        videoPlayerVC.selectedVideo = self.videos.first
                    }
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
    
    func parseReels(data: Data) -> [Reel]? {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode([Reel].self, from: data)
            return reels
        } catch {
            print(error)
            return nil
        }
    }
}

extension WatchHistoryViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return watchedVideos.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "WatchHistoryTableViewCellNew", for: indexPath) as? WatchHistoryTableViewCellNew else {return UITableViewCell()}
        
        guard indexPath.row < watchedVideos.count else { return cell }
        
        let historyItem = watchedVideos[indexPath.row]
        cell.titleLbl.text = historyItem.title
        cell.thumbnail.sd_setImage(with: URL(string: historyItem.thumbnail))
        cell.videoWatchDuration.text = formatDuration(historyItem.duration)
        
        let playedSeconds = VideoHistoryService.durationStringToSeconds(historyItem.durationPlayed)
        
        if playedSeconds > 0 {
            // Set "Continue watching" label text
            cell.watchVideoFromLbl.text = "Continue watching from \(historyItem.durationPlayed)"
        } else {
            cell.watchVideoFromLbl.text = "Watch Video"
        }
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("indexpath: \(indexPath.row)")
        guard indexPath.row < watchedVideos.count else { return }
        
        let historyItem = watchedVideos[indexPath.row]
        let resumeDuration = Double(VideoHistoryService.durationStringToSeconds(historyItem.durationPlayed))
        self.getVideoByVideoId(videoId: historyItem.videoId, resumeDuration: resumeDuration)
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return self.view.bounds.height * 0.15
    }
}
