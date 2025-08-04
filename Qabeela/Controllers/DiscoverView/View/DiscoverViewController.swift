//
//  DiscoverViewController.swift
//  Qabeela
//
//  Created by macbook pro on 02/07/2024.
//

import UIKit

class DiscoverViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var horizontalScrollColv: UICollectionView!
    @IBOutlet weak var horizontalColvHeight: NSLayoutConstraint!
    @IBOutlet weak var searchTblView: UITableView!
    @IBOutlet weak var noVideosLbl: UILabel!
    @IBOutlet weak var searchTextField: UITextField!
    @IBOutlet weak var dismissSearchContView: UIView!
    @IBOutlet weak var titleLbl: UILabel!
    
    var allCategories: [Category] = []
    var categoryVideos = [Video]() // Videos for the selected category
    var searchedVideos = [Video]() // Videos matching the search query
    
    var profileData: SearchProfile?
    var reelsData: [SearchVideos] = []
    var videosData: [SearchVideos] = []
    
    var areCategoriesLoaded = false // Flag to indicate if categories are loaded
    var selectedIndex = 0 // Currently selected category index
    
    var searchWorkItem: DispatchWorkItem?
    
    var topTitle = ""
    var communityId = 0
    
    var isSearching = false {
        didSet {
            horizontalScrollColv.isHidden = isSearching
            horizontalColvHeight.constant = isSearching ? 0 : 50
            dismissSearchContView.isHidden = isSearching ? false : true
            searchTblView.isHidden = false
            searchTblView.reloadData()
        }
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        initialization()
        loadCategories()
        noVideosLbl.isHidden = true
        
        //set a title as per selection
        self.titleLbl.text = topTitle
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
        loadCategories()
    }
    
    @objc func textFieldDidChange(_ textField: UITextField) {

        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        
        searchWorkItem?.cancel() // Cancel any ongoing task

        let query = textField.text ?? ""

        let workItem = DispatchWorkItem { [weak self] in
            self?.search(query: query)
        }

        searchWorkItem = workItem

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: workItem) // Delay of 0.5 seconds
    }
    
    @objc func textFieldBeginEditing(_ textField: UITextField) {
        isSearching = true
        horizontalColvHeight.constant = 0
        
    }
    
    @IBAction func dismissSearch(_ sender: UIButton) {
        searchTextField.resignFirstResponder()
        isSearching = false
        noVideosLbl.isHidden = true
        horizontalColvHeight.constant = 50
        searchTextField.text = ""
        
        // Clear search data
        profileData = nil
        reelsData.removeAll()
        videosData.removeAll()
        
        // Reload the currently selected category
        if !allCategories.isEmpty {
            let selectedCategoryId = Int(allCategories[selectedIndex].lang_key) ?? 0
            loadCategoryVideos(categoryId: selectedCategoryId)
        }
        
        searchTblView.reloadData()
    }
    
//    @IBAction func dismissSearch(_ sender: UIButton) {
//        searchTextField.resignFirstResponder()
//        isSearching = false
//        noVideosLbl.isHidden = true
//        horizontalColvHeight.constant = 50
//        searchTextField.text = ""
//        searchedVideos.removeAll()
//        searchTblView.reloadData()
//    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension DiscoverViewController: UIScrollViewDelegate {
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
        // Dismiss keyboard when user starts scrolling
        if isSearching {
            searchTextField.resignFirstResponder()
        }
    }
}
