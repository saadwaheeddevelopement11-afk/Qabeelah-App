//
//  AppTabBarController.swift
//  Qabeela
//
//  Created by macbook pro on 09/07/2024.
//

import UIKit

class AppTabBarController: UITabBarController, UITabBarControllerDelegate {

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        self.delegate = self
        configureMoodsTabIconIfNeeded()
    }

    func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
        // Called even when user taps the currently selected tab.
        // If it's a re-select on Home => scroll to top + reload page=1.
        if viewController === tabBarController.selectedViewController, tabBarController.selectedIndex == 0 {
            let topVC = viewController.topMostViewController()
            if let homeVC = topVC as? HomeViewController {
                homeVC.handleHomeReselected()
            }
        }
        return true
    }

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        // Re-apply icon config because iOS 26 can reset rendering on selection transitions.
        configureMoodsTabIconIfNeeded()
    }
    
    private func configureMoodsTabIconIfNeeded() {
        guard let items = tabBar.items, items.count > 2 else { return }
        
        // Keep original rendering in both states to prevent disappearing icon on newer iOS versions.
        let selected = UIImage(named: "MoodsSelected1")?.withRenderingMode(.alwaysOriginal)
        let normal = UIImage(named: "MoodsSelected1")?.withRenderingMode(.alwaysOriginal)
        
        items[2].selectedImage = selected
        items[2].image = normal
    }
}
