//
//  VideoEditorVC.swift
//  Qabeela
//
//  Created by macbook pro on 11/07/2024.
//

import UIKit
import AVKit
import AVFoundation
import Photos

class OverlayElement: Codable {
    var text: String
    var position: CGPoint
    var size: CGSize
    
    init(text: String, position: CGPoint, size: CGSize) {
        self.text = text
        self.position = position
        self.size = size
    }
}

enum OverlayType {
    case text
    case emoji
}

class VideoEditorVC: QabeelaBaseViewController, UITextViewDelegate {
    
    @IBOutlet weak var videoPlayerView: UIView!
    @IBOutlet weak var muteButton: UIButton!
    @IBOutlet weak var muteButtonImg: UIImageView!

    var audioMix: AVMutableAudioMix?
    var isMuted: Bool = false {
        didSet {
            let imageName = isMuted ? "mute" : "unmute"
            muteButtonImg.image = UIImage(named: imageName)
        }
    }
    
    var overlayElements = [OverlayElement]()
    var videoSize: CGSize?
    var videoDuration: Double?
    var textOverlay: UITextView!
    var resizeDots: [UIView] = []
    
    var mediaURL: URL?
    var player: AVPlayer?
    var playerViewController: AVPlayerViewController?
    var videoSelectedSegment = 1
    var overlayType = OverlayType.text
    
    // Stores emoji data for export (image and its position)
    var emojisToAdd: [(image: UIImage, frame: CGRect)] = []
    
    // Tracks the currently active emoji overlay
    var currentEmojiView: UIImageView?
    var selectedAudioURL: URL?
    
    var shouldTrimToOneMinute: Bool = false
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Play the video
        setupVideoPlayer()
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.tabBarController?.tabBar.isHidden = true
    }
    
    //MARK: - Add all text and emoji overlays
    func exportVideoWithOverlays(videoURL: URL, audioURL: URL?, isMuted: Bool, completion: @escaping (URL?) -> Void) {
        let asset = AVAsset(url: videoURL)
        let mixComposition = AVMutableComposition()
        
        // 1. Add Video Track
        guard let sourceVideoTrack = asset.tracks(withMediaType: .video).first,
              let compositionVideoTrack = mixComposition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
              ) else {
            completion(nil)
            return
        }
        
        do {
            try compositionVideoTrack.insertTimeRange(
                CMTimeRange(start: .zero, duration: asset.duration),
                of: sourceVideoTrack,
                at: .zero
            )
        } catch {
            print("Failed to insert video track: \(error)")
            completion(nil)
            return
        }
        
        // 2. Handle Audio Track
        if let audioURL = audioURL {
            // Remove original audio tracks from the composition
            let compositionAudioTracks = mixComposition.tracks(withMediaType: .audio)
            for track in compositionAudioTracks {
                mixComposition.removeTrack(track)
            }
            
            // Add new audio track
            let audioAsset = AVAsset(url: audioURL)
            guard let sourceAudioTrack = audioAsset.tracks(withMediaType: .audio).first,
                  let compositionAudioTrack = mixComposition.addMutableTrack(
                    withMediaType: .audio,
                    preferredTrackID: kCMPersistentTrackID_Invalid
                  ) else {
                print("Failed to load audio track")
                completion(nil)
                return
            }
            
            do {
                try compositionAudioTrack.insertTimeRange(
                    CMTimeRange(start: .zero, duration: asset.duration),
                    of: sourceAudioTrack,
                    at: .zero
                )
            } catch {
                print("Failed to insert audio track: \(error)")
                completion(nil)
                return
            }
        } else {
            // Keep original audio tracks
            let audioTracks = asset.tracks(withMediaType: .audio)
            for track in audioTracks {
                if let compositionAudioTrack = mixComposition.addMutableTrack(
                    withMediaType: .audio,
                    preferredTrackID: kCMPersistentTrackID_Invalid
                ) {
                    do {
                        try compositionAudioTrack.insertTimeRange(
                            CMTimeRange(start: .zero, duration: asset.duration),
                            of: track,
                            at: .zero
                        )
                    } catch {
                        print("Failed to insert original audio track: \(error)")
                        completion(nil)
                        return
                    }
                }
            }
        }
        
        if isMuted {
            audioMix = AVMutableAudioMix()
            var inputParametersArray: [AVAudioMixInputParameters] = []
            
            for track in mixComposition.tracks(withMediaType: .audio) {
                let inputParams = AVMutableAudioMixInputParameters(track: track)
                inputParams.setVolume(0.0, at: .zero)
                inputParametersArray.append(inputParams)
            }
            
            audioMix?.inputParameters = inputParametersArray
        } else {
            audioMix = nil // reset to remove mute effect
        }
        
        // 3. Calculate Video Size
        let videoSize = fixedVideoSize(for: sourceVideoTrack)
        
        // 4. Create Parent Layer
        let videoLayer = CALayer()
        videoLayer.frame = CGRect(origin: .zero, size: videoSize)
        
        let parentLayer = CALayer()
        parentLayer.frame = CGRect(origin: .zero, size: videoSize)
        parentLayer.addSublayer(videoLayer)
        
        // 5. Add Text Overlay (if exists)
        if let textOverlay = textOverlay, let text = textOverlay.text, !text.isEmpty {
            let overlayLayer = createTextLayer(
                text: text,
                overlayView: textOverlay,
                videoSize: videoSize
            )
            parentLayer.addSublayer(overlayLayer)
        }
        
        // 6. Add Emoji Overlay (if exists)
        if let emojiView = currentEmojiView, let emojiImage = emojiView.image {
            let emojiFrame = getEmojiFrame(
                on: videoPlayerView,
                emojiView: emojiView
            )
            let emojiLayer = createEmojiLayer(
                image: emojiImage,
                frame: emojiFrame,
                videoSize: videoSize
            )
            parentLayer.addSublayer(emojiLayer)
        }
        
        // 7. Configure Video Composition
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = videoSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
            postProcessingAsVideoLayer: videoLayer,
            in: parentLayer
        )
        
        // 8. Add Instructions
        let mainInstruction = AVMutableVideoCompositionInstruction()
        mainInstruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
        
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
        layerInstruction.setTransform(sourceVideoTrack.preferredTransform, at: .zero)
        mainInstruction.layerInstructions = [layerInstruction]
        videoComposition.instructions = [mainInstruction]
        
        // 9. Export
        exportVideoWithTextAndEmojis(composition: mixComposition, videoComposition: videoComposition, audioMix: audioMix, completion: completion)
    }
    
    // Create Text Layer
    private func createTextLayer(text: String, overlayView: UIView, videoSize: CGSize) -> CALayer {
        let overlayLayer = CALayer()
        
        // Convert overlay frame from its superview coordinates into `videoPlayerView` coordinates
        let frameInPreview: CGRect
        if let superview = overlayView.superview {
            frameInPreview = superview.convert(overlayView.frame, to: videoPlayerView)
        } else {
            frameInPreview = overlayView.frame
        }
        
        let convertedFrame = convertOverlayFrame(from: frameInPreview, toVideoSize: videoSize)
        overlayLayer.frame = convertedFrame
        
        let textLayer = CATextLayer()
        textLayer.string = text
        textLayer.foregroundColor = UIColor.white.cgColor
        textLayer.font = UIFont.systemFont(ofSize: 24)
        textLayer.alignmentMode = .center
        textLayer.frame = overlayLayer.bounds
        overlayLayer.addSublayer(textLayer)
        
        return overlayLayer
    }
    
    // Create Emoji Layer
    private func createEmojiLayer(image: UIImage, frame: CGRect, videoSize: CGSize) -> CALayer {
        let emojiLayer = CALayer()
        let convertedFrame = convertEmojiOverlayFrame(
            from: frame,
            toVideoSize: videoSize,
            isPortrait: videoSize.width < videoSize.height
        )
        emojiLayer.frame = convertedFrame
        emojiLayer.contents = image.cgImage
        emojiLayer.contentsGravity = .resizeAspect
        return emojiLayer
    }
    
    // Export the final video
    func exportVideoWithTextAndEmojis(composition: AVMutableComposition,
                                      videoComposition: AVMutableVideoComposition,
                                      audioMix: AVMutableAudioMix? = nil,
                                      completion: @escaping (URL?) -> Void) {
        
        let tempURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("exportedVideo.mp4")
        // Remove existing file if any
        if FileManager.default.fileExists(atPath: tempURL.path) {
            do {
                try FileManager.default.removeItem(at: tempURL)
            } catch {
                print("Error removing existing file: \(error)")
                completion(nil)
                return
            }
        }
        
        // Create export session
        guard let exportSession = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            print("Failed to create AVAssetExportSession")
            completion(nil)
            return
        }
        
        exportSession.outputURL = tempURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        exportSession.videoComposition = videoComposition
        exportSession.audioMix = audioMix
        
        // Export asynchronously
        exportSession.exportAsynchronously {
            DispatchQueue.main.async {
                switch exportSession.status {
                case .completed:
                    completion(tempURL)
                case .failed, .cancelled:
                    if let error = exportSession.error {
                        print("Export failed: \(error.localizedDescription)")
                    }
                    completion(nil)
                default:
                    completion(nil)
                }
            }
        }
    }
    
    func convertEmojiOverlayFrame(from overlayFrame: CGRect, toVideoSize videoSize: CGSize, isPortrait: Bool) -> CGRect {
        // Use the actual video content rect inside the player view (letterboxed area),
        // not the full view bounds, to keep positions consistent.
        let previewBounds = videoPlayerView.bounds
        let contentRect: CGRect
        if let layer = playerLayer {
            contentRect = layer.videoRect
        } else {
            contentRect = previewBounds
        }
        guard contentRect.width > 0, contentRect.height > 0 else { return .zero }
        
        let scaleX = videoSize.width / contentRect.width
        let scaleY = videoSize.height / contentRect.height
        
        // Position of overlay inside the content rect (top-left origin)
        let originInContentX = overlayFrame.origin.x - contentRect.origin.x
        let originInContentY = overlayFrame.origin.y - contentRect.origin.y
        
        let scaledWidth = overlayFrame.size.width * scaleX
        let scaledHeight = overlayFrame.size.height * scaleY
        let x = originInContentX * scaleX
        // Flip from top-left (UIKit) to bottom-left (video composition)
        let y = (contentRect.height - originInContentY - overlayFrame.size.height) * scaleY
        
        return CGRect(x: x, y: y, width: scaledWidth, height: scaledHeight)
    }
    
    // Setup video player
    // Exposed to extensions for correct overlay coordinate conversion
    var playerLayer: AVPlayerLayer?
    
    private func setupVideoPlayer() {
        guard let mediaURL = mediaURL else {
            print("Invalid media URL.")
            return
        }
        
        let player = AVPlayer(url: mediaURL)
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.frame = videoPlayerView.bounds
        playerLayer.videoGravity = .resizeAspect
        videoPlayerView.layer.sublayers?.forEach { $0.removeFromSuperlayer() } // Clean previous layers
        videoPlayerView.layer.addSublayer(playerLayer)
        self.playerLayer = playerLayer
        player.play()
        
        // Hold strong reference to player
        self.player = player
    }
    
    @objc func handlePanGesture(_ gesture: UIPanGestureRecognizer) {
        guard let textOverlay = textOverlay else { return }
        
        let translation = gesture.translation(in: view)
        textOverlay.center = CGPoint(x: textOverlay.center.x + translation.x, y: textOverlay.center.y + translation.y)
        gesture.setTranslation(.zero, in: view)
        
        // Save the new position for the specific element when the drag ends
        if gesture.state == .ended {
            guard overlayElements.count != 0 else {return}
            overlayElements[0].position = textOverlay.frame.origin
            print("Updated position for element '\(textOverlay.text ?? "")' is \(textOverlay.frame.origin)")
        }
    }
    
    //MARK: - Add music to the video
    func exportVideoWithOverlaysAndAudio(videoURL: URL, audioURL: URL, completion: @escaping (URL?) -> Void) {
        let asset = AVAsset(url: videoURL)
        let mixComposition = AVMutableComposition()
        
        // 1. Add Video Track (without audio)
        guard let sourceVideoTrack = asset.tracks(withMediaType: .video).first,
              let compositionVideoTrack = mixComposition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
              ) else {
            completion(nil)
            return
        }
        
        do {
            try compositionVideoTrack.insertTimeRange(
                CMTimeRange(start: .zero, duration: asset.duration),
                of: sourceVideoTrack,
                at: .zero
            )
        } catch {
            print("Failed to insert video track: \(error)")
            completion(nil)
            return
        }
        
        // 2. Add New Audio Track
        let audioAsset = AVAsset(url: audioURL)
        guard let sourceAudioTrack = audioAsset.tracks(withMediaType: .audio).first,
              let compositionAudioTrack = mixComposition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
              ) else {
            print("Failed to load audio track")
            completion(nil)
            return
        }
        
        do {
            try compositionAudioTrack.insertTimeRange(
                CMTimeRange(start: .zero, duration: asset.duration),
                of: sourceAudioTrack,
                at: .zero
            )
        } catch {
            print("Failed to insert audio track: \(error)")
            completion(nil)
            return
        }
        
        // 3. Calculate Video Size
        let videoSize = fixedVideoSize(for: sourceVideoTrack)
        
        // 4. Create Parent Layer for Overlays
        let videoLayer = CALayer()
        videoLayer.frame = CGRect(origin: .zero, size: videoSize)
        
        let parentLayer = CALayer()
        parentLayer.frame = CGRect(origin: .zero, size: videoSize)
        parentLayer.addSublayer(videoLayer)
        
        // 5. Add Text Overlay (if exists)
        if let textOverlay = textOverlay, let text = textOverlay.text, !text.isEmpty {
            let overlayLayer = createTextLayer(
                text: text,
                overlayView: textOverlay,
                videoSize: videoSize
            )
            parentLayer.addSublayer(overlayLayer)
        }
        
        // 6. Add Emoji Overlay (if exists)
        if let emojiView = currentEmojiView, let emojiImage = emojiView.image {
            let emojiFrame = getEmojiFrame(
                on: videoPlayerView,
                emojiView: emojiView
            )
            let emojiLayer = createEmojiLayer(
                image: emojiImage,
                frame: emojiFrame,
                videoSize: videoSize
            )
            parentLayer.addSublayer(emojiLayer)
        }
        
        // 7. Configure Video Composition
        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = videoSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
            postProcessingAsVideoLayer: videoLayer,
            in: parentLayer
        )
        
        // 8. Add Instructions
        let mainInstruction = AVMutableVideoCompositionInstruction()
        mainInstruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
        
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
        layerInstruction.setTransform(sourceVideoTrack.preferredTransform, at: .zero)
        mainInstruction.layerInstructions = [layerInstruction]
        videoComposition.instructions = [mainInstruction]
        
        // 9. Export
        export(composition: mixComposition, videoComposition: videoComposition, completion: completion)
    }
    
    private func export(composition: AVAsset, videoComposition: AVVideoComposition, completion: @escaping (URL?) -> Void) {
        guard let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality) else {
            completion(nil)
            return
        }
        
        // Configure output URL
        let outputURL = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("output-\(Int(Date().timeIntervalSince1970)).mp4")
        
        // Remove existing file if needed
        try? FileManager.default.removeItem(at: outputURL)
        
        // Configure exporter
        exporter.outputURL = outputURL
        exporter.outputFileType = .mp4
        exporter.videoComposition = videoComposition
        exporter.shouldOptimizeForNetworkUse = true
        
        // Handle export completion
        exporter.exportAsynchronously {
            DispatchQueue.main.async {
                switch exporter.status {
                case .completed:
                    completion(outputURL)
                case .failed:
                    print("Export failed: \(exporter.error?.localizedDescription ?? "Unknown error")")
                    completion(nil)
                case .cancelled:
                    print("Export cancelled")
                    completion(nil)
                default:
                    completion(nil)
                }
            }
        }
    }
    
    // Action to add custom text
    @IBAction func addTextButtonTapped(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditingToolsViewController") as? EditingToolsViewController {
            vc.selectedTool = .addText
            vc.textEditorDelegate = self
            self.present(vc, animated: true)
        }
    }
    
    // Action to add emoji
    @IBAction func addEmojiButtonTapped(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditingToolsViewController") as? EditingToolsViewController {
            vc.selectedTool = .addStickers
            vc.textEditorDelegate = self
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func cropVideo(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditingToolsViewController") as? EditingToolsViewController {
            vc.selectedTool = .cropVideo
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func nextBtn(_ sender: UIButton) {
        //generic operation function
        
        self.player?.pause()
        guard let url = mediaURL else { return }
        
//        if textOverlay == nil && currentEmojiView == nil && selectedAudioURL == nil {
//            DispatchQueue.main.async {
//                // push view controller here
//                guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoTestPlayVC") as? VideoTestPlayVC else { return }
//                vc.videoURL = url
//                vc.videoselectedSegment = self.videoSelectedSegment
//                vc.videoDuration = self.videoDuration
//                self.navigationController?.pushViewController(vc, animated: true)
//            }
//            return
//        }
        
        Loader.shared.showLoader(on: self.view)
        exportVideoWithOverlays(videoURL: url, audioURL: selectedAudioURL, isMuted: isMuted) { outputURL in
            guard let outputURL = outputURL else { return }
            
            // Save to Photos or navigate to next screen
            //UISaveVideoAtPathToSavedPhotosAlbum(outputURL.path, nil, nil, nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                // push view controller here
                Loader.shared.hideLoader()
                guard let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoTestPlayVC") as? VideoTestPlayVC else { return }
                vc.videoURL = outputURL
                vc.videoselectedSegment = self.videoSelectedSegment
                vc.videoDuration = self.videoDuration
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }
    
    private func saveVideoToPhotoLibrary(_ videoURL: URL) {
        PHPhotoLibrary.requestAuthorization { status in
            guard status == .authorized else {
                print("Photo library access denied")
                return
            }
            
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: videoURL)
            }) { (success, error) in
                if success {
                    print("Video saved to gallery successfully")
                } else if let error = error {
                    print("Error saving video to gallery: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // Method to play video at the given URL
    private func playVideo(at url: URL) {
        // Stop the current player if it's playing
        player?.pause()
        
        // Create a new AVPlayer with the modified video
        player = AVPlayer(url: url)
        playerViewController?.player = player
        
        // Play the video
        player?.play()
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
    
    @IBAction func addMusicBtn(_ sender: UIButton) {
        
        if let vc = self.storyboard?.instantiateViewController(withIdentifier: "EditingToolsViewController") as? EditingToolsViewController {
            vc.selectedTool = .addMusic
            vc.textEditorDelegate = self
            self.present(vc, animated: true)
        }
    }
    
    @IBAction func muteButtonTapped(_ sender: UIButton) {
        isMuted.toggle()
        player?.isMuted = isMuted  // If you're using AVPlayer for preview
    }
}

extension VideoEditorVC: UIGestureRecognizerDelegate {
    
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        // Enable the gesture only if there are view controllers in the navigation stack
        return self.navigationController?.viewControllers.count ?? 0 > 1
    }
}

extension VideoEditorVC: TextEditorDelegate {
    
    func didAddEmoji(_ image: UIImage?) {
        guard image != nil else {return}
        addEmojiOverlay(to: videoPlayerView, emojiImage: image!)
    }
    
    func didEnterText(_ text: String) {
        addTextOverlay(text: text)
    }
    
    func didAddMusic(_ audioURL: URL?) {
        print("Music Selected with URL: \(String(describing: audioURL))")
        
        // Provide the audio file URL (e.g., from file storage)
        guard let _ = mediaURL else {return}
        guard audioURL != nil else {
            self.showToast(message: "Selected Audio Not Found")
            return}
//        if let audioURL = Bundle.main.url(forResource: "story", withExtension: "mp3") {
        print("MP3 File URL: \(String(describing: audioURL))")
            self.selectedAudioURL = audioURL
//        }
    }
}
