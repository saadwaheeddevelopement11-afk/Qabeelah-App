//
//  WatchLaterViewController.swift
//  Qabeela
//
//  Created by macbook pro on 20/11/2024.
//

import UIKit

class WatchLaterViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var watchLaterTblView: UITableView!
    @IBOutlet weak var noDataFoundLbl: UILabel!
    
    var watchLater: [Video] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        
        watchLaterTblView.delegate = self
        watchLaterTblView.dataSource = self
        
        watchLaterTblView.register(UINib(nibName: "WatchHistoryTableViewCell", bundle: .main), forCellReuseIdentifier: "WatchHistoryTableViewCell")
        
        getwatchLaterIdsArray()
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        getwatchLaterIdsArray()
    }
        
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    func getwatchLaterIdsArray() {
        
        Loader.shared.showLoader(on: self.view)
        let urlString = Constants().kBaseURL1 + "/api/watch_later"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            Loader.shared.hideLoader()
            
            do {
                let ids = try JSONDecoder().decode([Int].self, from: response)
                // Update local storage first
                UserDefaults.standard.set(ids, forKey: "WatchLaterList")
                UserDefaults.standard.synchronize()
                
                DispatchQueue.main.async {
                    // Convert the array to a comma-separated string
                    let idString = ids.map { String($0) }.joined(separator: ",")
                    
                    // Percent-encode the string to make it URL-safe
                    guard let encodedIdString = idString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
                        print("Error encoding ID string.")
                        return
                    }
                    if ids.count > 0 {
                        self.watchLaterTblView.isHidden = false
                        self.noDataFoundLbl.isHidden = true
                        
                        self.getWatchLaterVideosByIdsArray(idsArray: encodedIdString)
                    } else {
                        self.watchLaterTblView.isHidden = true
                        self.noDataFoundLbl.isHidden = false
                    }
                }
            } catch {
                print(error)
            }
        }
    }
    
    func getWatchLaterVideosByIdsArray(idsArray: Any) {
        
        Loader.shared.showLoader(on: self.view)
        let urlString = Constants().kBaseURL1 + "/api/videos_by_array?user_array=\(idsArray)"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            print(response as Any)
            Loader.shared.hideLoader()
            self.watchLater = self.parseJSON(data: response)
            DispatchQueue.main.async {
                if self.watchLater.count > 0 {
                    self.watchLaterTblView.reloadData()
                    self.watchLaterTblView.isHidden = false
                    self.noDataFoundLbl.isHidden = true
                } else {
                    self.watchLaterTblView.isHidden = true
                    self.noDataFoundLbl.isHidden = false
                }
            }
        }
    }
}

extension WatchLaterViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return watchLater.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "WatchHistoryTableViewCell") as? WatchHistoryTableViewCell else {return UITableViewCell()}
        let thumbnailURL = URL(string: watchLater[indexPath.row].thumbnail ?? "")
        cell.videoThumbnail.sd_setImage(with: thumbnailURL)
        cell.videoNameLbl.text = watchLater[indexPath.row].title
        cell.videoInfoLbl.text = "\(watchLater[indexPath.row].views ?? 0) views"
        cell.videoDuration.text = "\(formatDuration(watchLater[indexPath.row].duration ?? ""))"
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("Selected WatchLater videos Index: \(indexPath.item)")
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoPlayerViewController") as? VideoPlayerViewController {
            
            let selectedVideo = watchLater[indexPath.item]
            vc.selectedVideo = selectedVideo
            self.navigationController?.pushViewController(vc, animated: true)
            guard let storedVC = storedPlayerVC else {
                return
            }

            // Stop PiP before restoring
            if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
                pipController.stopPictureInPicture()
            }
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        let screenHeight = self.view.bounds.height
        let cellHeight = (screenHeight/100) * 37
        return cellHeight
    }
}
