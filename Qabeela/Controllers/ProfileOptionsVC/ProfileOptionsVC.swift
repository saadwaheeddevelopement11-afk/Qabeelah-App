//
//  ProfileOptionsVC.swift
//  Qabeela
//
//  Created by macbook pro on 18/03/2025.
//

import UIKit

enum ProfileOptions {
    case blockUser
    case reportUser
}

protocol ProfileOptionsDelegate {
    func didSelectProfileOptions(option: ProfileOptions)
}

class ProfileOptionsVC: UIViewController {

    @IBOutlet weak var optionsView: UIView!
    @IBOutlet weak var profileOptionsTableView: UITableView!
    @IBOutlet weak var containerHeightConstraint: NSLayoutConstraint!
        
    var profileOptions: [[String: String]] = [
        ["name": "Block User", "image": "blockUser"],
        ["name": "Report User", "image": "reportIcon"]
    ]
    
    var profileDelegate: ProfileOptionsDelegate?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupGestureRecognizers()
        roundTopCorners(of: optionsView, radius: 15)
        
        profileOptionsTableView.delegate = self
        profileOptionsTableView.dataSource = self
        
        adjustContainerHeight()
    }
    
    func adjustContainerHeight() {
        let rowHeight: CGFloat = 60
        let maxHeight: CGFloat = UIScreen.main.bounds.height / 2
        let totalHeight = CGFloat(profileOptions.count) * rowHeight
        
        containerHeightConstraint.constant = min(totalHeight + 50, maxHeight)
        view.layoutIfNeeded() // Apply changes
    }
    
    private func setupGestureRecognizers() {
        // Add tap gesture to dismiss when tapping outside
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissVC))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }
    
    @objc private func dismissVC() {
        dismiss(animated: true)
    }
    
    func roundTopCorners(of view: UIView, radius: CGFloat) {
        let path = UIBezierPath(roundedRect: view.bounds,
                                byRoundingCorners: [.topLeft, .topRight],
                                cornerRadii: CGSize(width: radius, height: radius))

        let mask = CAShapeLayer()
        mask.path = path.cgPath
        view.layer.mask = mask
    }
}

extension ProfileOptionsVC: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return profileOptions.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "ProfileOptionsTblVCell") as? ProfileOptionsTblVCell else {return UITableViewCell()}
        let option = profileOptions[indexPath.row]
        cell.optionLbl.text = option["name"]
        cell.optionImg.image = UIImage(named: option["image"] ?? "")
        return cell
    }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        print("\(profileOptions[indexPath.row]["name"] ?? "none") selected")
        if indexPath.row == 0 {
            profileDelegate?.didSelectProfileOptions(option: .blockUser)
        } else {
            profileDelegate?.didSelectProfileOptions(option: .reportUser)
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 45
    }
}
