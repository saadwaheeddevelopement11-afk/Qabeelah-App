//
//  CommunitiesViewController.swift
//  Qabeela
//
//  Created by macbook pro on 30/07/2025.
//
//
import UIKit

class CommunitiesViewController: QabeelaBaseViewController {

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var tableViewHeader: UIView!
    @IBOutlet weak var communitiesColv: UICollectionView!
    @IBOutlet weak var collectionViewHeightConstraint: NSLayoutConstraint!
    
    var circleCommunities: [Community] = []
    var squareCommunities: [Community] = []
    
    // Constants for layout
    private let collectionViewCellHeight: CGFloat = 100
    private let collectionViewSpacing: CGFloat = 0
    private let itemsPerRow: CGFloat = 2
    
    let refreshControl = UIRefreshControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupTableView()
        setupCollectionView()
        getCommunities()
        
        // Add refresh control
        refreshControl.tintColor = .white
        refreshControl.attributedTitle = NSAttributedString(string: "Pull to refresh")
        refreshControl.addTarget(self, action: #selector(refreshTableData), for: .valueChanged)
        tableView.refreshControl = refreshControl
        
    }
    
    // Refresh action
    @objc func refreshTableData() {
        print("Refreshing data...")
        
        // Simulate API call delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.getCommunities()
        }
    }
    
    func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UINib(nibName: "CommunitiesTblViewCell", bundle: .main), forCellReuseIdentifier: "CommunitiesTblViewCell")
        
        // Create a simple placeholder header initially
        let placeholderHeader = UIView(frame: CGRect(x: 0, y: 0, width: tableView.bounds.width, height: 100))
        tableView.tableHeaderView = placeholderHeader
    }
    
    func setupCollectionView() {
        communitiesColv.dataSource = self
        communitiesColv.delegate = self
        communitiesColv.register(UINib(nibName: "CommunitiesCollectionViewCell", bundle: .main), forCellWithReuseIdentifier: "CommunitiesCollectionViewCell")
    }
    
    private func setupTableHeader() {
        // Simple approach to avoid layer cycle issues
        
        // Calculate collection view height based on number of items
        let numberOfRows = ceil(CGFloat(squareCommunities.count) / itemsPerRow)
        let collectionHeight = numberOfRows * ((self.communitiesColv.bounds.width/2) / 1.5) + (numberOfRows - 1) * collectionViewSpacing
        let finalHeight = max(collectionHeight, (communitiesColv.bounds.width/2))
        
        // Update collection view height constraint if it exists
        if collectionViewHeightConstraint != nil {
            collectionViewHeightConstraint.constant = finalHeight
        }
        
        // Force layout update
        view.layoutIfNeeded()
        
        // Create new header frame with calculated height
        let headerFrame = CGRect(x: 0, y: 0, width: tableView.bounds.width, height: finalHeight) // Add some padding
        
        // Update the existing header view frame
        if tableViewHeader.superview == nil {
            // If header is not in view hierarchy, add it directly
            tableViewHeader.frame = headerFrame
            tableView.tableHeaderView = tableViewHeader
        } else {
            // If header is already in hierarchy, update its frame
            tableViewHeader.frame = headerFrame
            // Trigger table view to recognize the new header size
            tableView.tableHeaderView = tableView.tableHeaderView
        }
    }

    func getCommunities() {
        Loader.shared.showLoader(on: self.view)
        getAPIResponse(api: .communities, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            self.refreshControl.endRefreshing()
            print(response)
            
            do {
                let result = try JSONDecoder().decode(CommunitiesResponse.self, from: response)
                
                // Get joined communities list from UserDefaults
                let joinedCommunities = UserDefaults.standard.array(forKey: Constants().joinedCommunities) as? [Int] ?? []
                
                // Split data based on icon availability
                let allCircleCommunities = result.communities.filter { !$0.iconCircle.isEmpty }
                let allSquareCommunities = result.communities.filter { !$0.iconSquare.isEmpty }
                
                // Sort communities: joined first, then by joinCount descending
                self.circleCommunities = self.sortCommunities(allCircleCommunities, joinedCommunities: joinedCommunities)
                self.squareCommunities = self.sortCommunities(allSquareCommunities, joinedCommunities: joinedCommunities)
                
                DispatchQueue.main.async {
                    // Setup header after data is loaded
                    self.setupTableHeader()
                    
                    // Reload data
                    self.tableView.reloadData()
                    self.communitiesColv.reloadData()
                }
                
            } catch {
                print("Decoding error:", error.localizedDescription)
                DispatchQueue.main.async {
                    // Even on error, setup header with empty data
                    self.setupTableHeader()
                }
            }
        }
    }
    
    // MARK: - Sort Communities
    /// Sorts communities so that joined communities appear first, then remaining communities sorted by joinCount in descending order
    private func sortCommunities(_ communities: [Community], joinedCommunities: [Int]) -> [Community] {
        // Separate joined and non-joined communities
        var joined: [Community] = []
        var notJoined: [Community] = []
        
        for community in communities {
            if joinedCommunities.contains(community.id) {
                joined.append(community)
            } else {
                notJoined.append(community)
            }
        }
        
        // Sort joined communities by joinCount descending (optional, can be removed if not needed)
        joined.sort { $0.joinCount > $1.joinCount }
        
        // Sort non-joined communities by joinCount descending
        notJoined.sort { $0.joinCount > $1.joinCount }
        
        // Return joined first, then non-joined
        return joined + notJoined
    }
}

extension CommunitiesViewController: UITableViewDataSource, UITableViewDelegate {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return circleCommunities.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "CommunitiesTblViewCell", for: indexPath) as? CommunitiesTblViewCell else {return UITableViewCell()}
        let community = circleCommunities[indexPath.row]
        cell.communityLbl.text = community.name
        cell.selectionStyle = .none
        
        // Reset image before loading new one
        cell.communityImage.image = nil
        
        // Load image using helper function
        cell.communityImage.sd_setImage(with: URL(string: community.iconCircle))
        cell.membersCountLbl.text =  "\(formatNumbers(community.joinCount)) members"
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "DiscoverViewController") as? DiscoverViewController {
            vc.topTitle = circleCommunities[indexPath.item].name
            vc.communityId = circleCommunities[indexPath.item].id
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 70
    }
}

extension CommunitiesViewController: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return squareCommunities.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "CommunitiesCollectionViewCell", for: indexPath) as! CommunitiesCollectionViewCell
        
        let community = squareCommunities[indexPath.row]
        
        // Reset image before loading new one
        cell.communityImage.image = nil
        
        // Load image using helper function
        cell.communityImage.sd_setImage(with: URL(string: community.iconSquare))
        cell.communityNameLbl.text = community.name
        cell.membersCountLbl.text = "\(self.formatNumbers(community.joinCount)) members"
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "DiscoverViewController") as? DiscoverViewController {
            vc.topTitle = squareCommunities[indexPath.item].name
            vc.communityId = squareCommunities[indexPath.item].id
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        let totalSpacing = collectionViewSpacing * (itemsPerRow - 1)
        let itemWidth = (collectionView.bounds.width - totalSpacing) / itemsPerRow
        return CGSize(width: itemWidth, height: itemWidth/1.6)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumInteritemSpacingForSectionAt section: Int) -> CGFloat {
        return collectionViewSpacing
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, minimumLineSpacingForSectionAt section: Int) -> CGFloat {
        return collectionViewSpacing
    }
}
