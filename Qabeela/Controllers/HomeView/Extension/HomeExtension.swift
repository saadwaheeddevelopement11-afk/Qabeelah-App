//
//  HomeExtension.swift
//  Qabeela
//
//  Created by macbook pro on 11/03/2025.
//

import UIKit
import SkeletonView

extension HomeViewController {
    
    func setup() {
        
        SkeletonAppearance.default.tintColor = .darkClouds
        
        refreshControl.tintColor = .white
        
        videosTblView.delegate = self
        videosTblView.dataSource = self
        
        // Hide scroll indicators
        videosTblView.showsVerticalScrollIndicator = false
        videosTblView.showsHorizontalScrollIndicator = false
        
        let nib = UINib(nibName: "HomeVideosCell", bundle: .main)
        videosTblView.register(nib, forCellReuseIdentifier: "HomeVideosCell")
        videosTblView.register(UINib(nibName: "CustomTableViewCellForReels", bundle: .main), forCellReuseIdentifier: "CustomTableViewCellForReels")
        
        //controller to refresh data
        refreshControl.addTarget(self, action: #selector(self.refresh(_:)), for: .valueChanged)
        videosTblView.addSubview(refreshControl)
        
        let cell = CustomTableViewCellForReels()
        cell.delegate = self
    }
    
    func addBadge(to button: UIButton, count: Int) {
        // Remove existing badge (if any)
        button.subviews.forEach { if $0.tag == 99 { $0.removeFromSuperview() }}
        
        // Hide badge if count is 0
        guard count > 0 else { return }
        
        // Create badge label
        let badgeLabel = UILabel()
        badgeLabel.tag = 99
        badgeLabel.text = count > 99 ? "99+" : "\(count)"
        badgeLabel.textColor = .white
        badgeLabel.backgroundColor = .red
        badgeLabel.textAlignment = .center
        badgeLabel.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        badgeLabel.clipsToBounds = true
        
        // Set badge size
        let badgeSize: CGFloat = count < 99 ? 20 : 25
        badgeLabel.layer.cornerRadius = badgeSize / 2
        if badgeSize > 20 {
            badgeLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        }
        badgeLabel.frame = CGRect(x: button.frame.width - 25, y: -2, width: badgeSize, height: badgeSize)
        
        // Add badge to button
        button.addSubview(badgeLabel)
    }
}

extension HomeViewController: ReelSelectionDelegate {
    
    func didSelectReel(_ reel: [Reel], selectedIndex: IndexPath) {
        var updatedReels = reel
        
        // Move the selected reel to the first position
        let selectedReel = updatedReels.remove(at: selectedIndex.item)
        updatedReels.insert(selectedReel, at: 0)
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelectedReelsPlayerViewController") as? SelectedReelsPlayerViewController {
            vc.reels = updatedReels
            vc.playReelID = selectedReel.videoID  // Now first in the array
            vc.currentPlayingIndex = IndexPath(item: 0, section: 0)  // Update index since it's now first
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
}
