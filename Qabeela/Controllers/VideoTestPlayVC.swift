//
//  VideoTestPlayVC.swift
//  Qabeela
//
//  Created by macbook pro on 10/02/2025.
//

import UIKit
import AVKit
import AVFoundation

class VideoTestPlayVC: UIViewController {
    
    private var player: AVPlayer?
    private var playerLayer: AVPlayerLayer?
    
    private let playButton = UIButton(type: .custom)
    private let backButton = UIButton(type: .system)
    private let nextButton = UIButton(type: .system)
    private let titleLabel = UILabel()
    
    var videoURL: URL? // Set this before presenting the VC
    var videoselectedSegment = 1
    var videoDuration: Double?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        
        setupPlayer()
        setupUI()
    }
    
    private func setupPlayer() {
        guard let videoURL = videoURL else { return }
        
        player = AVPlayer(url: videoURL)
        
        playerLayer = AVPlayerLayer(player: player)
        playerLayer?.videoGravity = .resizeAspect
        playerLayer?.frame = view.bounds
        view.layer.addSublayer(playerLayer!)
        
        NotificationCenter.default.addObserver(self, selector: #selector(videoDidFinishPlaying), name: .AVPlayerItemDidPlayToEndTime, object: player?.currentItem)
    }
    
    private func setupUI() {
        // Back Button
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backButton.tintColor = .white
        backButton.addTarget(self, action: #selector(backButtonTapped), for: .touchUpInside)
        view.addSubview(backButton)
        
        // Next Button
//        nextButton.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        nextButton.setTitle("Next", for: .normal)
        nextButton.backgroundColor = UIColor.gray.withAlphaComponent(0.5)
        nextButton.layer.cornerRadius = 4
        nextButton.tintColor = .white
        nextButton.addTarget(self, action: #selector(nextButtonTapped), for: .touchUpInside)
        view.addSubview(nextButton)
        
        // Title Label
        titleLabel.text = "Video Preview"
        titleLabel.textColor = .white
        titleLabel.font = UIFont.boldSystemFont(ofSize: 18)
        titleLabel.textAlignment = .center
        view.addSubview(titleLabel)
        
        // Play Button
        playButton.setImage(UIImage(systemName: "play.circle.fill"), for: .normal)
        playButton.tintColor = .white
        playButton.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        playButton.layer.cornerRadius = 30
        playButton.clipsToBounds = true
        playButton.addTarget(self, action: #selector(playVideo), for: .touchUpInside)
        view.addSubview(playButton)
        
        // Layout Constraints
        setupConstraints()
    }
    
    private func setupConstraints() {
        backButton.translatesAutoresizingMaskIntoConstraints = false
        nextButton.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        playButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            // Back Button (Top Left)
            backButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            backButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            
            // Next Button (Top Right)
            nextButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            nextButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            nextButton.widthAnchor.constraint(equalToConstant: 65),
            nextButton.heightAnchor.constraint(equalToConstant: 35),
            
            // Title Label (Top Center)
            titleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            
            // Play Button (Center)
            playButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            playButton.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            playButton.widthAnchor.constraint(equalToConstant: 60),
            playButton.heightAnchor.constraint(equalToConstant: 60)
        ])
    }
    
    @objc private func playVideo() {
        playButton.isHidden = true
        player?.seek(to: .zero)
        player?.play()
    }
    
    @objc private func videoDidFinishPlaying() {
        playButton.isHidden = false
    }
    
    @objc private func backButtonTapped() {
        self.navigationController?.popViewController(animated: true)
    }
    
    @objc private func nextButtonTapped() {
        print("Next button tapped") // Handle next action
        DispatchQueue.main.async {
            Loader.shared.hideLoader()
            guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "UploadVC") as? UploadVC else { return }
            vc.mediaURL = self.videoURL
            vc.videoselectedSegment = self.videoselectedSegment
            vc.videoDuration = self.videoDuration
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        playerLayer?.frame = view.bounds
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        player?.pause()
    }
}
