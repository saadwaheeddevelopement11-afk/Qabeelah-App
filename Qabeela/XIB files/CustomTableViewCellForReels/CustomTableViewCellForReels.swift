//
//  CustomTableViewCellForReels.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit
import SkeletonView
import Alamofire

protocol ReelSelectionDelegate: AnyObject {
    func didSelectReel(_ reel: [Reel], selectedIndex: IndexPath)
}

class CustomTableViewCellForReels: UITableViewCell {
    
    @IBOutlet weak var reelsColv: UICollectionView!

    var reels = [Reel]()
    var paginatedReels: PaginatedReels?
    
    var isLoadingReels = true
    weak var delegate: ReelSelectionDelegate?
    
    var isFetchingMore = false
    var currentPage = 1
    var isFromSearch = false
    var isLastPage = false
    
    override func awakeFromNib() {
        super.awakeFromNib()
        NotificationCenter.default.addObserver(self, selector: #selector(updateViewCount(_:)),
                                               name: ViewTracker.countDidUpdate, object: nil)
        // Initialization code
        reelsColv.delegate = self
        reelsColv.dataSource = self
        reelsColv.register(UINib(nibName: "ReelsCell", bundle: .main), forCellWithReuseIdentifier: "ReelsCell")
    }
    
    func configure(with reels: [Reel]) {
        self.reels = reels
        self.reelsColv.reloadData()
    }

    @objc private func updateViewCount(_ notification: Notification) {
        guard let stats = notification.object as? VideoStats else { return }
        for index in reels.indices where reels[index].videoID == stats.videoID {
            reels[index].views = ViewTracker.latestViews(for: stats.videoID, stored: reels[index].views)
            if !isLoadingReels, let cell = reelsColv.cellForItem(at: IndexPath(item: index, section: 0)) as? ReelsCell {
                cell.reelsViewsLbl.text = reels[index].formattedViews
            }
        }
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Configure the view for the selected state
    }
    
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        guard isFromSearch == false else {return}
        let offsetX = scrollView.contentOffset.x
        let contentHeight = scrollView.contentSize.width
        let frameHeight = scrollView.frame.size.width
        
        if offsetX > contentHeight - frameHeight - 100 {
            if !isFetchingMore {
                currentPage += 1
                loadReels(page: currentPage)
            }
        }
    }
    
    func loadReels(page: Int) {
        guard !isFetchingMore, !isLastPage else { return }
        isFetchingMore = true
        
        let urlString = "\(Constants().kBaseURL)/shorts_mood?page=\(page)&limit=10"
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            self.isFetchingMore = false
            
            if let paginatedReels = self.parseReelsJSON(data: response) {
                if self.paginatedReels?.data.count == 0 {
                    self.isLastPage = true // Stop pagination when no more data
                    return
                }
                self.paginatedReels = paginatedReels
                DispatchQueue.main.async {
                    let startIndex = self.reels.count
                    self.reels.append(contentsOf: paginatedReels.data.shuffled())
                    let endIndex = self.reels.count
                    let indexPaths = (startIndex..<endIndex).map { IndexPath(item: $0, section: 0) }
                    self.reelsColv.performBatchUpdates({
                        self.reelsColv.insertItems(at: indexPaths)
                    })
                }
            } else {
                DispatchQueue.main.async {
                    print("Failed to load reels")
                    // Optionally, show a retry button or an error message here
                }
            }
        }
    }
    
    func parseReelsJSON(data: Data) -> PaginatedReels? {
        let decoder = JSONDecoder()
        do {
            let reels = try decoder.decode(PaginatedReels.self, from: data)
            return reels
        } catch {
            print(error)
            return nil
        }
    }
}

extension CustomTableViewCellForReels: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        guard reels.count != 0 else {return 5}
        return reels.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ReelsCell", for: indexPath) as? ReelsCell else {return UICollectionViewCell()}
        
        if isLoadingReels {
            cell.thumbnailImg.startSkeletonAnimation()
            cell.thumbnailImg.showSkeleton()
            cell.reelInfoView.startSkeletonAnimation()
            cell.reelInfoView.showSkeleton()
        } else {
            var reel = reels[indexPath.item]
            reel.views = ViewTracker.latestViews(for: reel.videoID, stored: reel.views)
            reels[indexPath.item].views = reel.views
            cell.reelsViewsLbl.text = reel.formattedViews
            cell.reelsTitleLbl.text = reel.title
            let urlString = "\(reel.thumbnail ?? "")"
            if let url = URL(string: urlString) {
                cell.thumbnailImg.sd_setImage(with: url)
            }
            
            cell.thumbnailImg.hideSkeleton()
            cell.reelInfoView.hideSkeleton()
        }
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print("Selected Index: \(indexPath.item)")
        guard !isLoadingReels else {return}
        delegate?.didSelectReel(reels, selectedIndex: indexPath)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: (collectionView.frame.width/2.5) - 5, height: collectionView.frame.height)
    }
}

extension CustomTableViewCellForReels {
    
    func getHeaderContent() -> HTTPHeaders {
        let token = UserDefaults.standard.value(forKey: Constants().kAccessToken) as? String ?? ""
        let headers: HTTPHeaders = [.authorization(bearerToken: token), .contentType("application/json"), .accept("application/json")]
        print(headers)
        return headers
    }
    
    func getApiResponseWithString(api: String, querUrl: String?, parameter: Parameters?, urlEncoding: URLEncoding?, jsonEncoding: JSONEncoding?, method: HTTPMethod, header: HTTPHeaders?, showloading:Bool = true, completion:@escaping (((Data) -> Void))) {
        
        if showloading {
            //IdeationProgress.shared.showProgress()
        }
        AF.request(api, method: method, parameters: parameter, encoding: urlEncoding == nil ? jsonEncoding ?? JSONEncoding.default : urlEncoding ?? URLEncoding.default, headers: header).responseJSON(completionHandler: { response in
            switch response.result {
            case .success(let JSON):

                let dic = JSON as? [String: Any] ?? [String: Any]()
                let status = dic["status"] as? String ?? "success"
                let msg = dic["message"] as? String ?? ""
                
                print(api)
                print(dic)
                
                if let httpURLResponse = response.response {
                    if httpURLResponse.statusCode == 401 {
//                        self.showToast(message: "Login session has expired.")
//                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                        return
                    }
                    else if httpURLResponse.statusCode == 500 {
                        print("Error in server communication")
//                        self.showToast(message: "Error in server communication")
                        return
                    }
                }
                
                if status == "success" || status == "1 " || status == "0 " {
                    completion(response.data ?? Data())
                }
                else {
                    print(msg)
//                    self.showToast(message: msg)
                }
            case .failure(let error):
                Loader.shared.hideLoader()
                if let afError = error as? AFError {
                    // Handle Alamofire errors
                    switch afError {
                    case .sessionTaskFailed(let error):
                        if let nsError = error as NSError? {
                            if nsError.domain == NSURLErrorDomain {
                                switch nsError.code {
                                case NSURLErrorNotConnectedToInternet:
                                    print("The Internet connection appears to be offline.")
//                                    self.showToast(message: "The Internet connection appears to be offline.")
                                case NSURLErrorTimedOut:
                                    print("The request timed out. Please try again later.")
//                                    self.showToast(message: "The request timed out. Please try again later.")
                                default:
                                    print("An error occurred: \(error.localizedDescription)")
//                                    self.showToast(message: "Error: \(error.localizedDescription)")
                                }
                            } else {
                                // Handle other types of errors, such as HTTP status codes
                                if let statusCode = response.response?.statusCode {
                                    switch statusCode {
                                    case 401:
                                        print("Your session has expired. Please log in again.")
//                                        self.showToast(message: "Login session has expired")
//                                        self.push(viewController: SignupViewController.self, storyboard: .Signup)
                                    case 500:
                                        print("Internal Server Error. Please try again later.")
//                                        self.showToast(message: "Internal Server Error. Please try again later.")
                                    case 400...499:
                                        print("An error occurred: \(error.localizedDescription)")
//                                        self.showToast(message: "Error: \(error.localizedDescription)")
                                    default:
                                        print("An unexpected error occurred. Please try again later.")
//                                        self.showToast(message: "An unexpected error occurred. Please try again later.")
                                    }
                                } else {
                                    print("Unknown")
//                                    self.showToast(message: "Unknown Error")
                                }
                            }
                        }
                    default:
                        // Handle other Alamofire errors
                        if error.localizedDescription == "JSON could not be serialized because of error:\nThe data couldn’t be read because it isn’t in the correct format." {
//                            self.showToast(message: "Something went wrong please try again")
                        } else {
//                            self.showToast(message: "Error: \(error.localizedDescription)")
                        }
                    }
                } else {
                    // Handle other types of errors
                    print("An error occurred: \(error.localizedDescription)")
//                    self.showToast(message: "Error: \(error.localizedDescription)")
                }
                print("Failure \(error)")
            }
        })
    }
}
