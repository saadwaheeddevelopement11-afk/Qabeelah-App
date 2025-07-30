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
        self.tabBarController?.delegate = self
    }
    
    func tabBar(tabBar: UITabBar, didSelectItem item: UITabBarItem) {
        
        print("\(item.tag)")
        //This method will be called when user changes tab.
        if self.selectedIndex == 2 {
            self.tabBarItem = UITabBarItem(title: "", image: UIImage(named: "MoodsGrey"), selectedImage: UIImage(named: "MoodsSelected")?.withRenderingMode(.alwaysOriginal))
        }
    }
}
