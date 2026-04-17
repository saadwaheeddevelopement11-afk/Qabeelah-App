//
//  VideoPlayerVCPipDelagatesExt.swift
//  Qabeela
//
//  Created by macbook pro on 20/02/2025.
//

import UIKit
import AVKit

extension VideoPlayerViewController: AVPictureInPictureControllerDelegate {
    // AVPictureInPictureControllerDelegate methods
    func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        print("PiP will start")
    }
    
    func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        print("PiP did start")
        pipSilenceIfNotActivatedWorkItem?.cancel()
        pipSilenceIfNotActivatedWorkItem = nil
    }
    
    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, failedToStartPictureInPictureWithError error: Error) {
        print("PiP failed to start: \(error.localizedDescription)")
        pipSilenceIfNotActivatedWorkItem?.cancel()
        pipSilenceIfNotActivatedWorkItem = nil
        player?.pause()
        isPlaying = false
        playPauseIcon.image = UIImage(named: "PlayIcon")
    }
    
    func pictureInPictureControllerWillStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        print("PiP will stop")
    }
    
    func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        print("PiP did stop")
    }
    
    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void) {
        // Handle PiP restore
        print("PiP restore")
        
        // Check if VideoPlayerViewController is already in the navigation stack
        if let navController = topViewController()?.navigationController,
           let existingVC = navController.viewControllers.first(where: { $0 is VideoPlayerViewController }) {
            
            // Pop to the existing VideoPlayerViewController
            navController.popToViewController(existingVC, animated: true)
            
            // Restore player layer to playView
            if let videoVC = existingVC as? VideoPlayerViewController {
                videoVC.vlcPlayView.layer.addSublayer(videoVC.playerLayer)
                videoVC.playerLayer.frame = videoVC.vlcPlayView.bounds
            }
            
            if isPlaying {
                playPauseIcon.image = UIImage(named: "playIcon")
            } else {
                playPauseIcon.image = UIImage(named: "pauseIcon")
            }
        } else {
            self.restoreFromPiP()
        }
        completionHandler(true)
    }
    
    func restoreFromPiP() {
        guard let storedVC = storedPlayerVC else {
            // If there's no stored VC, push a new instance normally
            let newVC = VideoPlayerViewController()
            topViewController()?.navigationController?.pushViewController(newVC, animated: true)
            return
        }

        // Stop PiP before restoring
        if let pipController = storedVC.pipController, pipController.isPictureInPictureActive {
            pipController.stopPictureInPicture()
        }

        // Restore player layer to playView
        storedVC.vlcPlayView.layer.addSublayer(storedVC.playerLayer)
        storedVC.playerLayer.frame = storedVC.vlcPlayView.bounds

        // Push the stored VC back from the top-most view controller
        topViewController()?.navigationController?.pushViewController(storedVC, animated: true)

        // Clear stored instance after restoration
        storedPlayerVC = nil
    }
    
    func topViewController(controller: UIViewController? = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.windows.first(where: { $0.isKeyWindow }) }
        .first?.rootViewController) -> UIViewController? {
        
        if let navigationController = controller as? UINavigationController {
            return topViewController(controller: navigationController.visibleViewController)
        }
        if let tabBarController = controller as? UITabBarController {
            return topViewController(controller: tabBarController.selectedViewController)
        }
        if let presentedController = controller?.presentedViewController {
            return topViewController(controller: presentedController)
        }
        return controller
    }
}
