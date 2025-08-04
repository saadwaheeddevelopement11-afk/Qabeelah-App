//
//  SelectCommunitiesViewController.swift
//  Qabeela
//
//  Created by macbook pro on 30/07/2025.
//

import UIKit

protocol SelectCommunityDelegate: AnyObject {
    func didSelectCommunity(_ community: Community)
}

class SelectCommunitiesViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var catTableV: UITableView!
    
    weak var delegate: SelectCommunityDelegate?
    var selectedIndex: Int?
    var communities: [Community] = []
    var selectedCommunity: Community?
    
    var isVideosSelected = false
    
    private var selectedImage = UIImage(named: "check")
    private let deselectedImage = UIImage(named: "UnCheck")

    override func viewDidLoad() {
        super.viewDidLoad()
        
        catTableV.register(UINib(nibName: "CategoriesSelectionTblVCell", bundle: .main), forCellReuseIdentifier: "CategoriesSelectionTblVCell")
        catTableV.delegate = self
        catTableV.dataSource = self
        getCommunities()
    }
    
    // Function implementation
    func getCommunities() {
        Loader.shared.showLoader(on: self.view)
        getAPIResponse(api: .communities, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print(response)
            
            do {
                let result = try JSONDecoder().decode(CommunitiesResponse.self, from: response)
                
                // Split data based on icon availability
                self.communities = result.communities
                
                DispatchQueue.main.async {
                    self.catTableV.reloadData()
                }
                
            } catch {
                print("Decoding error:", error.localizedDescription)
            }
        }
    }
    
//    func parseAPIResponse(data: Data) -> VideoCategories {
//        let decoder = JSONDecoder()
//        do {
//            let response = try decoder.decode(VideoCategories.self, from: data)
//            return response
//        } catch {
//            handleDecodingError(error)
//            // Handle decoding errors
//            self.communities.removeAll()
//            self.selectedCommunity = nil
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
        
        delegate?.didSelectCommunity(communities[selectedIndex ?? 0])
        self.dismiss(animated: true)
    }
}

extension SelectCommunitiesViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return communities.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CategoriesSelectionTblVCell") as? CategoriesSelectionTblVCell else {
            return UITableViewCell()
        }
        
        let category = communities[indexPath.row]
        cell.categoryName.text = category.name
        
        // Highlight the selected cell
        cell.selectionRadioImg.image = (indexPath.row == selectedIndex) ? selectedImage : deselectedImage
        
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        selectedCommunity = communities[indexPath.row]
        selectedIndex = indexPath.row
        
        tableView.reloadData()
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 40
    }
}

//import UIKit
//
//class SelectCommunitiesViewController: UIViewController {
//
//    override func viewDidLoad() {
//        super.viewDidLoad()
//
//        // Do any additional setup after loading the view.
//    }
//    
//
//    /*
//    // MARK: - Navigation
//
//    // In a storyboard-based application, you will often want to do a little preparation before navigation
//    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
//        // Get the new view controller using segue.destination.
//        // Pass the selected object to the new view controller.
//    }
//    */
//
//}
