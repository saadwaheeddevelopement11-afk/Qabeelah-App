//
//  CommunitiesInfoVC.swift
//  Qabeela
//
//  Created by macbook pro on 21/08/2025.
//

import UIKit

class CommunitiesInfoVC: UIViewController {
    
    @IBOutlet weak var communitiesTblView: UITableView!

    var communitiesJoinedByUser: [CommunitiesJoinedByUser] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        communitiesTblView.delegate = self
        communitiesTblView.dataSource = self
        communitiesTblView.register(UINib(nibName: "CommunitiesTblViewCell", bundle: .main), forCellReuseIdentifier: "CommunitiesTblViewCell")
        
        getJoinedComminituesBtUser()
    }
    
    func getJoinedComminituesBtUser() {
        Loader.shared.showLoader(on: self.view)
        getAPIResponse(api: .communitiesJoinedByUsers,
                       querUrl: nil,
                       parameter: nil,
                       urlEncoding: nil,
                       jsonEncoding: .default,
                       method: .get,
                       header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print("Response: \(response)")
            
            do {
                let result = try JSONDecoder().decode(CommunitiesJoinedByUSerResponse.self, from: response)
                self.communitiesJoinedByUser = result.communities_list
                DispatchQueue.main.async {
                    self.communitiesTblView.reloadData()
                }
            } catch {
                print("❌ Parsing error: \(error)")
            }
        }
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension CommunitiesInfoVC: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return communitiesJoinedByUser.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CommunitiesTblViewCell") as?  CommunitiesTblViewCell else {return UITableViewCell()}
        cell.selectionStyle = .none
        cell.communityImage.sd_setImage(with: URL(string: "https://qabeelah.com/upload/photos/communities/Group129.png"))
        cell.communityLbl.text = communitiesJoinedByUser[indexPath.row].name
        cell.communityImage.sd_setImage(with: URL(string: communitiesJoinedByUser[indexPath.row].icon_circle))
        cell.membersCountLbl.text = ""
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("Index: \(indexPath.row)")
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "DiscoverViewController") as? DiscoverViewController {
            vc.topTitle = communitiesJoinedByUser[indexPath.item].name
            vc.communityId = communitiesJoinedByUser[indexPath.item].community_id
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
}

struct CommunitiesJoinedByUSerResponse: Codable {
    let status: Bool
    let communities: [Int]
    let communities_list: [CommunitiesJoinedByUser]
    let total_joined: Int
}

struct CommunitiesJoinedByUser: Codable {
    let community_id: Int
    let name: String
    let icon_circle: String
    let icon_square: String
}
