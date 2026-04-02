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
        // Existing behavior for Moods tab icon swap (if you still want it)
        if tabBarController.selectedIndex == 2 {
            let items = tabBarController.tabBar.items
            items?[2].image = UIImage(named: "MoodsGrey")
            items?[2].selectedImage = UIImage(named: "MoodsSelected")?.withRenderingMode(.alwaysOriginal)
        }
    }
}
