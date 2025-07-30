//
//  GetTopViewController.swift
//  Qabeela
//
//  Created by macbook pro on 21/11/2024.
//

import UIKit

//extension UIApplication {
//    class func getTopViewController(base: UIViewController? = UIApplication.shared.keyWindow?.rootViewController) -> UIViewController? {
//        if let nav = base as? UINavigationController {
//            return getTopViewController(base: nav.visibleViewController)
//        }
//        if let tab = base as? UITabBarController {
//            return getTopViewController(base: tab.selectedViewController)
//        }
//        if let presented = base?.presentedViewController {
//            return getTopViewController(base: presented)
//        }
//        return base
//    }
//}

extension UIApplication {
    func topViewController(base: UIViewController? =
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.rootViewController) -> UIViewController? {
        
        if let nav = base as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = base as? UITabBarController {
            return topViewController(base: tab.selectedViewController)
        }
        if let presented = base?.presentedViewController {
            return topViewController(base: presented)
        }
        return base
    }
}
