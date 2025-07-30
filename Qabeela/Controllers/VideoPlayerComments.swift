//
//  VideoPlayerComments.swift
//  Qabeela
//
//  Created by macbook pro on 28/02/2025.
//

import UIKit
import AVKit

class VideoPlayerComments: UIViewController {

    var videoURL: String?  // This is the property you need

    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupVideoPlayer()
    }

    func setupVideoPlayer() {
        guard let videoURLString = videoURL, let url = URL(string: videoURLString) else { return }

        player = AVPlayer(url: url)
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.frame = view.bounds
        playerLayer?.videoGravity = .resizeAspect
        if let playerLayer = playerLayer {
            view.layer.addSublayer(playerLayer)
        }

        player?.play()

        // Optional: Add tap gesture to dismiss
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleDismiss))
        view.addGestureRecognizer(tapGesture)
    }

    @objc func handleDismiss() {
        player?.pause()
        dismiss(animated: true, completion: nil)
    }
}
