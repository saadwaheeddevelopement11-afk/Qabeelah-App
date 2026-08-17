//
//  AppTabBarController.swift
//  Qabeela
//
//  Created by macbook pro on 09/07/2024.
//

import UIKit

class AppTabBarController: UITabBarController, UITabBarControllerDelegate {

    private let moodsTabIndex = 2
    private let moodsIconOverlay = UIImageView()

    override func viewDidLoad() {
        super.viewDidLoad()
        delegate = self
        lockOtherTabIconsToOriginal()
        configureMoodsTabOverlay()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutMoodsTabOverlay()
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
        layoutMoodsTabOverlay()
    }

    private func lockOtherTabIconsToOriginal() {
        guard let items = tabBar.items else { return }

        for (index, item) in items.enumerated() where index != moodsTabIndex {
            if let image = item.image {
                item.image = image.withRenderingMode(.alwaysOriginal)
            }
            if let selectedImage = item.selectedImage {
                item.selectedImage = selectedImage.withRenderingMode(.alwaysOriginal)
            } else if let image = item.image {
                item.selectedImage = image
            }
        }
    }

    private func configureMoodsTabOverlay() {
        guard let items = tabBar.items, items.count > moodsTabIndex else { return }

        let moodsImage = UIImage(named: "MoodsSelected1")?.withRenderingMode(.alwaysOriginal)
        let placeholder = clearImage(matching: moodsImage)

        // Keep the tap target, but draw this colorful icon ourselves.
        items[moodsTabIndex].image = placeholder
        items[moodsTabIndex].selectedImage = placeholder
        items[moodsTabIndex].title = nil

        moodsIconOverlay.image = moodsImage
        moodsIconOverlay.contentMode = .scaleAspectFit
        moodsIconOverlay.clipsToBounds = true
        moodsIconOverlay.isUserInteractionEnabled = false
        moodsIconOverlay.backgroundColor = .clear
        tabBar.addSubview(moodsIconOverlay)
    }

    private func layoutMoodsTabOverlay() {
        guard let items = tabBar.items, items.count > moodsTabIndex else { return }

        let itemCount = CGFloat(items.count)
        guard itemCount > 0, tabBar.bounds.width > 0 else { return }

        let itemWidth = tabBar.bounds.width / itemCount
        let iconSize: CGFloat = 34
        let contentHeight = max(tabBar.bounds.height - tabBar.safeAreaInsets.bottom, 0)
        let x = (itemWidth * CGFloat(moodsTabIndex)) + ((itemWidth - iconSize) / 2)
        let y = max((contentHeight - iconSize) / 2, 0)

        moodsIconOverlay.frame = CGRect(x: x, y: y, width: iconSize, height: iconSize)
        tabBar.bringSubviewToFront(moodsIconOverlay)
    }

    private func clearImage(matching image: UIImage?) -> UIImage {
        let size = image?.size ?? CGSize(width: 30, height: 30)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in }.withRenderingMode(.alwaysOriginal)
    }
}
