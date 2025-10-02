//
//  SelectCategoriesVC.swift
//  Qabeela
//
//  Created by macbook pro on 17/12/2024.
//

import UIKit

protocol SelectCategoryDelegate: AnyObject {
    func didSelectCategory(_ category: Categories)
}

class SelectCategoriesVC: QabeelaBaseViewController {
    
    @IBOutlet weak var catTableV: UITableView!
    
    weak var delegate: SelectCategoryDelegate?
    var selectedIndex: Int?
    var categories: [Categories] = []
    var selectedCategory: Categories?
    var selectedCommunity: Community?
    
    var isVideosSelected = false
    
    private var selectedImage = UIImage(named: "check")
    private let deselectedImage = UIImage(named: "UnCheck")

    override func viewDidLoad() {
        super.viewDidLoad()
        
        catTableV.register(UINib(nibName: "CategoriesSelectionTblVCell", bundle: .main), forCellReuseIdentifier: "CategoriesSelectionTblVCell")
        catTableV.delegate = self
        catTableV.dataSource = self
        // Use new API with community ID
        getCategoriesByCommunity(communityID: self.selectedCommunity?.id ?? 0) { videoCategories in
                   self.handleCategoriesResponse(categories: videoCategories)
               }
//        self.getCategories()
    }
    
    func getCategoriesByCommunity(communityID: Int, completion: @escaping ([Categories]) -> Void) {
        let urlString = Constants().kBaseURL + "/communities_categories?community_id=\(communityID)"
        Loader.shared.showLoader(on: self.view)
        getApiResponseWithString(api: urlString, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            do {
                // Decode the new API response
                let decoder = JSONDecoder()
                let communityResponse = try decoder.decode(CommunityCategoriesResponse.self, from: response)
                
                // Map to the old format
                let categories = self.mapCommunityCategoriesToVideoCategories(communityResponse)
                completion(categories)
            } catch {
                print("Error decoding community categories: \(error)")
                completion([])
            }
        }
    }
    
    func mapCommunityCategoriesToVideoCategories(_ response: CommunityCategoriesResponse) -> [Categories] {
        // Map community categories to the old format
        let mappedCategories = response.communities_categories.map { communityCategory in
            return Categories(
                lang_key: String(communityCategory.category_id),
                english: communityCategory.category_name
            )
        }
        
        return mappedCategories
    }
    
    func handleCategoriesResponse(categories: [Categories]) {
        Loader.shared.hideLoader()
        
        // Assign the fetched categories
        self.categories = categories
        
        // Handle selected category index
        if let selectedCategory = self.selectedCategory {
            self.selectedIndex = self.categories.firstIndex(where: { $0.lang_key == selectedCategory.lang_key })
        } else {
            self.selectedIndex = nil
        }
        self.catTableV.reloadData()
    }
    
    // Function implementation
//    func getCategories() {
//        // Show loader before making the API call
//        Loader.shared.showLoader(on: self.view)
//        
//        getAPIResponse(api: .getCategories, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
//            Loader.shared.hideLoader()
//            
//            // Decode response into [String: [VideoCategories]] structure
//            let categoriesResponse = self.parseAPIResponse(data: response)
//            
//            // Fetch categories and categories_mood
//            let fetchedCategories = categoriesResponse.categories
//            let fetchedMoodCategories = categoriesResponse.categories_mood
//            
//            // Assign values based on the flag
//            if self.isVideosSelected {
//                self.categories = fetchedCategories
//            } else {
//                self.categories = fetchedMoodCategories
//            }
//            
//            // Handle selected category index
//            if let selectedCategory = self.selectedCategory {
//                self.selectedIndex = self.categories.firstIndex(where: { $0.lang_key == selectedCategory.lang_key })
//            } else {
//                self.selectedIndex = nil
//            }
//            self.catTableV.reloadData()
//        }
//    }
    
//    func parseAPIResponse(data: Data) -> VideoCategories {
//        let decoder = JSONDecoder()
//        do {
//            let response = try decoder.decode(VideoCategories.self, from: data)
//            return response
//        } catch {
//            handleDecodingError(error)
//            // Handle decoding errors
//            self.categories.removeAll()
//            self.selectedCategory = nil
//            self.selectedIndex = nil
//            self.catTableV.reloadData()
//            self.handleDecodingError(error)
//            return VideoCategories.init(categories: [], categories_mood: [])
//        }
//    }
    
    @IBAction func confirmBtnAction(_ sender: UIButton) {
        
        guard selectedIndex != nil else {
            self.showToast(message: "Please select category first")
            return
        }
        
        delegate?.didSelectCategory(categories[selectedIndex!])
        self.dismiss(animated: true)
    }
}

extension SelectCategoriesVC: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return categories.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CategoriesSelectionTblVCell") as? CategoriesSelectionTblVCell else {
            return UITableViewCell()
        }
        
        let category = categories[indexPath.row]
        cell.categoryName.text = category.english
        
        // Highlight the selected cell
        cell.selectionRadioImg.image = (indexPath.row == selectedIndex) ? selectedImage : deselectedImage
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedCategory = categories[indexPath.row]
        selectedIndex = indexPath.row
        tableView.reloadData()
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 40
    }
}
