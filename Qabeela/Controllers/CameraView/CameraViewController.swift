//
//  CameraViewController.swift
//  Garaj
//
//  Created by Xtra on 05/02/2024.
//

import UIKit
import SwiftyCam
import Photos
import AVFoundation

protocol SwiftyRecordButtonDelegate: AnyObject {
    func setRecordingState(state: SwiftyRecordButton.RecordingState)
}

class CameraViewController: SwiftyCamViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var captureButton: SwiftyRecordButton!
    @IBOutlet weak var flipCameraButton: UIButton!
    @IBOutlet weak var flashButton: UIButton!
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var mediaCountLbl: UILabel!
    @IBOutlet weak var videoRecordingCountLbl: UILabel!
//    @IBOutlet weak var segmentedControl: UISegmentedControl!
    @IBOutlet weak var flashIconImg: UIImageView!
    
    @IBOutlet weak var videoModeImg: UIImageView!
    @IBOutlet weak var moodModeImg: UIImageView!
    @IBOutlet weak var videoModeLbl: UILabel!
    @IBOutlet weak var moodModeLbl: UILabel!
    @IBOutlet weak var videoModesContView: UIView!
    @IBOutlet weak var cancelButtonCont: UIView!
    
    var capturedMediaURL: URL?
    var timer: Timer?
    var recordingStartTime: Date?
    
    // Add max duration for reels (60 seconds)
    let maxReelDuration: TimeInterval = 60.0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {return}
        
        captureButton.delegate = self
        cameraDelegate = self
        captureButton.buttonEnabled = true
        videoRecordingCountLbl.isHidden = true
        
        self.audioEnabled = true
        
        // Set maximum video duration for Mood mode
        if captureMode == .Mood {
            self.maximumVideoDuration = maxReelDuration
        }
        
        self.checkMicrophonePermission()
    }
        
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        self.tabBarController?.tabBar.isHidden = false
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // Check if the user is logged in
        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
            // Load the MainTabbar storyboard
            let storyboard = UIStoryboard(name: "Main", bundle: nil)

            // Check if the initial view controller can be instantiated
            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
                // Set the root view controller and make the window key and visible
                viewController.loginSignUpDelegate = self
                viewController.comingFrom = .CameraVC
                self.navigationController?.pushViewController(viewController, animated: true)
//                window?.rootViewController = initialViewController
//                window?.makeKeyAndVisible()
//                print("Window rootViewController set and window made key and visible")
            } else {
                print("Could not instantiate initial view controller from MainTabBar storyboard")
            }
            return
        }
        
        self.tabBarController?.tabBar.isHidden = true
        
        if let lastURL = capturedMediaURL {
            // Load the image from the last URL
            if let imageData = try? Data(contentsOf: lastURL) {
                // Create a UIImage from the image data
                if let image = UIImage(data: imageData) {
                    // Resize the image to 100x100 resolution
                    let thumbnailImage = image.resize(targetSize: CGSize(width: 100, height: 100))
                    // Assign the thumbnail image to an image view or display it as needed
                    // For example, if you have an imageView:
                    self.thumbnailImg.image = thumbnailImage
                }
            }
        } else {
            self.thumbnailImg.image = .none
        }
        
        self.configureAudioSession()
        
        //        let mediaCount = self.capturedMediaURLs.count
        //        self.mediaCountLbl.text = "\(mediaCount)"
    }
    
    //Helping Functions
    func focusAnimationAt(_ point: CGPoint) {
        let focusView = UIImageView(image: #imageLiteral(resourceName: "focus"))
        focusView.center = point
        focusView.alpha = 0.0
        view.addSubview(focusView)
        
        UIView.animate(withDuration: 0.25, delay: 0.0, options: .curveEaseInOut, animations: {
            focusView.alpha = 1.0
            focusView.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
        }) { (success) in
            UIView.animate(withDuration: 0.15, delay: 0.5, options: .curveEaseInOut, animations: {
                focusView.alpha = 0.0
                focusView.transform = CGAffineTransform(translationX: 0.6, y: 0.6)
            }) { (success) in
                focusView.removeFromSuperview()
            }
        }
    }
    
    func hideButtons() {
        UIView.animate(withDuration: 0.25) {
            self.flashButton.alpha = 0.0
            self.flipCameraButton.alpha = 0.0
            self.videoModesContView.isHidden = true
            self.cancelButtonCont.isHidden = true
        }
    }
    
    func showButtons() {
        UIView.animate(withDuration: 0.25) {
            self.flashButton.alpha = 1.0
            self.flipCameraButton.alpha = 1.0
            self.videoModesContView.isHidden = false
            self.cancelButtonCont.isHidden = false
        }
    }
    
    func toggleFlashAnimation() {
        if flashMode == .auto {
            flashMode = .on
            flashIconImg.image = UIImage(named: "flash")
        }else if flashMode == .on{
            flashMode = .off
            flashIconImg.image = UIImage(named: "flashOutline")
        }else if flashMode == .off{
            flashMode = .auto
            flashIconImg.image = UIImage(named: "flashauto")
        }
    }
    
    // Start the timer when recording begins
    func startTimer() {
        recordingStartTime = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            self?.updateTimerLabel()
        }
    }
    
    // Update UI with the timer value
    func updateTimerLabel() {
        guard let startTime = recordingStartTime else { return }
        let elapsedTime = Date().timeIntervalSince(startTime)
        let timeString = formattedTimeString(for: elapsedTime)
        // Update your timer label with timeString
        videoRecordingCountLbl.text = timeString
        
        // Auto-stop recording for Mood mode when reaching 60 seconds
        if captureMode == .Mood && elapsedTime >= maxReelDuration {
            // Stop the video recording
            stopVideoRecording()
            // The delegate method will handle the UI updates
        }
    }
    
    // Stop the timer when recording ends
    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    // Format the elapsed time as a string (e.g., "00:00:00")
    // Format the elapsed time as a string (e.g., "00:00" or "00:00:00")
    func formattedTimeString(for elapsedTime: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        var allowedUnits: NSCalendar.Unit = [.minute, .second]
        
        if elapsedTime >= 3600 { // If elapsed time is at least 1 hour
            allowedUnits.insert(.hour)
        }
        
        formatter.allowedUnits = allowedUnits
        formatter.zeroFormattingBehavior = .pad
        return formatter.string(from: elapsedTime) ?? "00:00"
    }
    
    //MARK: - IBActions
    @IBAction func videoModeSelected(_ sender: UIButton) {
        captureMode = .Video
        videoModeImg.image = UIImage(named: "videoSelected")
        videoModeLbl.textColor = .white
        moodModeImg.image = UIImage(named: "moodsIconGrey")
        moodModeLbl.textColor = .lightGray
        
        // Remove max duration limit for video mode
        self.maximumVideoDuration = 0
    }
    
    @IBAction func moodModeSelected(_ sender: UIButton) {
        captureMode = .Mood
        videoModeImg.image = UIImage(named: "videoUnselected")
        videoModeLbl.textColor = .lightGray
        moodModeImg.image = UIImage(named: "MoodsIcon")
        moodModeLbl.textColor = .white
        
        // Set max duration limit for mood/reel mode
        self.maximumVideoDuration = maxReelDuration
    }
    
    @IBAction func cameraSwitchTapped(_ sender: Any) {
        switchCamera()
    }
    
    @IBAction func toggleFlashTapped(_ sender: Any) {
        toggleFlashAnimation()
    }
    
    @IBAction func cancelButton(_ sender: UIButton) {
        // Switch to Tab 0 and show the tab bar
        if let tabBarController = self.tabBarController {
            tabBarController.selectedIndex = 0
            tabBarController.tabBar.isHidden = false
        }
    }
    
    @IBAction func showCapturedMedia(_ sender: UIButton) {
        
        let imagePickerController = UIImagePickerController()
        imagePickerController.delegate = self
        imagePickerController.mediaTypes = ["public.movie"]
        imagePickerController.sourceType = .photoLibrary
        present(imagePickerController, animated: true, completion: nil)
    }
    
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        if let mediaURL = info[.mediaURL] as? URL {
            self.capturedMediaURL = mediaURL

            // Get the video duration
            let asset = AVAsset(url: mediaURL)
            let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
            print("Video Duration: \(duration) seconds")

            // Check duration for Mood/Reel mode
            if captureMode == .Mood && duration > maxReelDuration {
                // Show custom alert for video exceeding 1 minute in Mood mode
                picker.dismiss(animated: true) {
                    self.showReelDurationAlert(mediaURL: mediaURL, duration: duration)
                }
            } else {
                // Proceed normally
                if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                    vc.mediaURL = mediaURL
                    vc.videoSelectedSegment = captureMode == .Video ? 0 : 1
                    print("SelectedSegmented: \(captureMode == .Video ? "0" : "1")")
                    vc.videoDuration = duration
                    self.navigationController?.pushViewController(vc, animated: true)
                }
                picker.dismiss(animated: true, completion: nil)
            }
        } else {
            picker.dismiss(animated: true, completion: nil)
        }
    }
    
    func showReelDurationAlert(mediaURL: URL, duration: TimeInterval) {
        let durationText = duration < 120 ? String(format: "%.0f seconds", duration) : String(format: "%.1f minutes", duration/60)
        
        let alert = UIAlertController(
            title: "Video Too Long for Reel",
            message: "Reels must be less than 1 minute. This video is \(durationText) long.\n\nWould you like to:",
            preferredStyle: .alert
        )
        
        // Option to post as regular video
        alert.addAction(UIAlertAction(title: "Post as Video", style: .default) { _ in
            // Navigate to VideoEditorVC as a regular video
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                vc.mediaURL = mediaURL
                vc.videoSelectedSegment = 0 // Force to video mode
                vc.videoDuration = duration
                self.navigationController?.pushViewController(vc, animated: true)
            }
        })
        
        // Option to trim the video (if you have trimming functionality)
//        alert.addAction(UIAlertAction(title: "Trim to 1 Minute", style: .default) { _ in
//            // Navigate to VideoEditorVC with trimming enabled
//            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
//                vc.mediaURL = mediaURL
//                vc.videoSelectedSegment = 1 // Keep as reel
//                vc.videoDuration = duration
//                vc.shouldTrimToOneMinute = true // Add this property to VideoEditorVC
//                self.navigationController?.pushViewController(vc, animated: true)
//            }
//        })
        
        // Cancel option
        alert.addAction(UIAlertAction(title: "Choose Different Video", style: .cancel) { _ in
            // Re-open the image picker
            self.showCapturedMedia(UIButton())
        })
        
        present(alert, animated: true)
    }
    
    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
    
    func checkMicrophonePermission() {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            break
        case .denied:
            showMicrophonePermissionAlert()
        case .undetermined:
            requestMicrophonePermission()
        @unknown default:
            break
        }
    }

    private func showMicrophonePermissionAlert() {
        let alert = UIAlertController(
            title: "Microphone Access Required",
            message: "Please enable microphone access in Settings to record video with audio",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
        })
        present(alert, animated: true)
    }

    private func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            if !granted {
                DispatchQueue.main.async {
                    self.showMicrophonePermissionAlert()
                }
            }
        }
    }
    
    func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .videoRecording)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session configuration error: \(error.localizedDescription)")
        }
    }
}

// MARK: - SwiftyCamViewControllerDelegate Extension
extension CameraViewController: SwiftyCamViewControllerDelegate {
    
    //MARK: - Camera delegate functions
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didTake photo: UIImage) {
        
        // Resize the photo to a thumbnail
        let thumbnailSize = CGSize(width: 100, height: 100)
        UIGraphicsBeginImageContextWithOptions(thumbnailSize, false, UIScreen.main.scale)
        photo.draw(in: CGRect(origin: .zero, size: thumbnailSize))
        let thumbnailImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        // Display the thumbnail of the captured photo
        DispatchQueue.main.async {
            self.thumbnailImg.image = thumbnailImage
        }
        
        // Create a unique identifier for the temporary file
        let uuid = UUID().uuidString
        
        // Get the temporary directory
        let tempDirectoryURL = URL(fileURLWithPath: NSTemporaryDirectory())
        
        // Create a destination URL for the image file with a ".jpg" extension
        let imageURL = tempDirectoryURL.appendingPathComponent("\(uuid).jpg")
        
        // Convert the UIImage to Data
        guard let imageData = photo.jpegData(compressionQuality:   1.0) else {
            print("Could not convert UIImage to Data.")
            return
        }
        
        // Write the image data to the temporary file
//        do {
//            try imageData.write(to: imageURL)
//            self.capturedMediaURLs.append(imageURL)
//            let mediaCount = self.capturedMediaURLs.count
//            self.mediaCountLbl.text = "\(mediaCount)"
//        } catch {
//            print("Could not write image data to temporary directory: \(error)")
//        }
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didBeginRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
        // Called when startVideoRecording() is called
        // Called if a SwiftyCamButton begins a long press gesture
        print("did begin recording")
        startTimer()
        videoRecordingCountLbl.isHidden = false
        captureButton.growButton()
        hideButtons()
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishRecordingVideo camera: SwiftyCamViewController.CameraSelection) {
        // Assuming you have the video URL from the recording process
        print(" did finish recording")
        stopTimer()
        videoRecordingCountLbl.isHidden = true
        videoRecordingCountLbl.text = "00:00"
        captureButton.shrinkButton()
        showButtons()
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFinishProcessVideoAt url: URL) {
        // First verify the video has audio track
        verifyVideoHasAudio(videoURL: url) { hasAudio in
            if !hasAudio {
                DispatchQueue.main.async {
                    print("The recorded video doesn't contain audio. Please check your microphone permissions.")
//                    self.showAlert(title: "Audio Missing",
//                                  message: "The recorded video doesn't contain audio. Please check your microphone permissions.")
                }
                return
            }
            
            // Proceed with video processing
            self.processVideoForEditing(url: url)
        }
    }

    private func verifyVideoHasAudio(videoURL: URL, completion: @escaping (Bool) -> Void) {
        let asset = AVAsset(url: videoURL)
        let audioTracks = asset.tracks(withMediaType: .audio)
        
        // Check if there are any audio tracks
        if !audioTracks.isEmpty {
            completion(true)
        } else {
            // Additional check for audio format
            asset.loadValuesAsynchronously(forKeys: ["tracks"]) {
                var error: NSError? = nil
                let status = asset.statusOfValue(forKey: "tracks", error: &error)
                
                DispatchQueue.main.async {
                    switch status {
                    case .loaded:
                        let hasAudio = !asset.tracks(withMediaType: .audio).isEmpty
                        completion(hasAudio)
                    default:
                        completion(false)
                    }
                }
            }
        }
    }

    private func processVideoForEditing(url: URL) {
        // Store the captured media URL
        self.capturedMediaURL = url
        
        // Create an AVAsset instance from the video URL
        let asset = AVAsset(url: url)
        let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
        
        // Generate thumbnail
        generateThumbnail(for: asset) { thumbnail in
            DispatchQueue.main.async {
                self.thumbnailImg.image = thumbnail
            }
        }
        
        // Push to editor
        DispatchQueue.main.async {
            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                vc.mediaURL = url
                vc.videoSelectedSegment = self.captureMode == .Video ? 0 : 1
                vc.videoDuration = duration
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
    }

    private func generateThumbnail(for asset: AVAsset, completion: @escaping (UIImage?) -> Void) {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 100, height: 100)
        
        // Generate the thumbnail
        generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: CMTimeMake(value: 1, timescale: 1))]) { (_, image, _, _, error) in
            if let image = image {
                completion(UIImage(cgImage: image))
            } else {
                print("Error generating thumbnail: \(error?.localizedDescription ?? "Unknown error")")
                completion(nil)
            }
        }
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didFocusAtPoint point: CGPoint) {
        // Called when a user initiates a tap gesture on the preview layer
        // Will only be called if tapToFocus = true
        // Returns a CGPoint of the tap location on the preview layer
        print("didFocusAtPoint")
        self.focusAnimationAt(point)
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didChangeZoomLevel zoom: CGFloat) {
        // Called when a user initiates a pinch gesture on the preview layer
        // Will only be called if pinchToZoomn = true
        // Returns a CGFloat of the current zoom level
        print("didChangeZoomLevel")
    }
    
    func swiftyCam(_ swiftyCam: SwiftyCamViewController, didSwitchCameras camera: SwiftyCamViewController.CameraSelection) {
        // Called when user switches between cameras
        // Returns current camera selection
        print("didSwitchCameras")
    }
    
    func swiftyCamDidFailToConfigure(_ swiftyCam: SwiftyCamViewController) {
        let message = NSLocalizedString("Unable to capture media", comment: "Alert message when something goes wrong during capture session configuration")
        let alertController = UIAlertController(title: "AVCam", message: message, preferredStyle: .alert)
        alertController.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: "Alert OK button"), style: .cancel, handler: nil))
        present(alertController, animated: true, completion: nil)
    }
}

// MARK: - SwiftyRecordButtonDelegate Extension
extension CameraViewController: SwiftyRecordButtonDelegate {
    func setRecordingState(state: SwiftyRecordButton.RecordingState) {
        switch state {
        case .recording:
            startVideoRecording()
        case .idle:
            stopVideoRecording()
        }
    }
}

extension Data {
    func writeToTemporaryDirectory() -> URL? {
        let tempDirectoryURL = FileManager.default.temporaryDirectory
        let tempFileURL = tempDirectoryURL.appendingPathComponent(UUID().uuidString)
        do {
            try write(to: tempFileURL)
            return tempFileURL
        } catch {
            print("Failed to write data to temporary directory: \(error)")
            return nil
        }
    }
}

// Extension to resize UIImage
extension UIImage {
    func resize(targetSize: CGSize) -> UIImage {
        let size = self.size

        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height

        var newSize: CGSize
        if widthRatio > heightRatio {
            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
        } else {
            newSize = CGSize(width: size.width * widthRatio,  height: size.height * widthRatio)
        }

        let rect = CGRect(x: 0, y: 0, width: newSize.width, height: newSize.height)

        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        self.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return newImage ?? UIImage()
    }
}

extension CameraViewController: LoginSignUpControllerDelegate {
    func didPopFromLoginVC() {
        if let tabBarController = self.tabBarController {
            tabBarController.selectedIndex = 0
            tabBarController.tabBar.isHidden = false
        }
        self.tabBarController?.tabBar.isHidden = false
    }
}



//import UIKit
//import SwiftyCam
//import Photos
//import AVFoundation
//
//class CameraViewController: SwiftyCamViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
//    
//    @IBOutlet weak var captureButton: SwiftyRecordButton!
//    @IBOutlet weak var flipCameraButton: UIButton!
//    @IBOutlet weak var flashButton: UIButton!
//    @IBOutlet weak var thumbnailImg: UIImageView!
//    @IBOutlet weak var mediaCountLbl: UILabel!
//    @IBOutlet weak var videoRecordingCountLbl: UILabel!
////    @IBOutlet weak var segmentedControl: UISegmentedControl!
//    @IBOutlet weak var flashIconImg: UIImageView!
//    
//    @IBOutlet weak var videoModeImg: UIImageView!
//    @IBOutlet weak var moodModeImg: UIImageView!
//    @IBOutlet weak var videoModeLbl: UILabel!
//    @IBOutlet weak var moodModeLbl: UILabel!
//    @IBOutlet weak var videoModesContView: UIView!
//    @IBOutlet weak var cancelButtonCont: UIView!
//    
//    var capturedMediaURL: URL?
//    var timer: Timer?
//    var recordingStartTime: Date?
//    
//    override func viewDidLoad() {
//        super.viewDidLoad()
//        
//        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {return}
//        
//        captureButton.delegate = self
//        cameraDelegate = self
//        captureButton.buttonEnabled = true
//        videoRecordingCountLbl.isHidden = true
//        
//        self.audioEnabled = true
//        
//        self.checkMicrophonePermission()
//    }
//        
//    override func viewWillDisappear(_ animated: Bool) {
//        super.viewWillDisappear(animated)
//        
//        self.tabBarController?.tabBar.isHidden = false
//    }
//    
//    override func viewWillAppear(_ animated: Bool) {
//        super.viewWillAppear(animated)
//        
//        // Check if the user is logged in
//        if !UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) {
//            // Load the MainTabbar storyboard
//            let storyboard = UIStoryboard(name: "Main", bundle: nil)
//
//            // Check if the initial view controller can be instantiated
//            if let viewController = storyboard.instantiateViewController(withIdentifier: "LoginSignUpViewController") as? LoginSignUpViewController {
//                // Set the root view controller and make the window key and visible
//                viewController.loginSignUpDelegate = self
//                viewController.comingFrom = .CameraVC
//                self.navigationController?.pushViewController(viewController, animated: true)
////                window?.rootViewController = initialViewController
////                window?.makeKeyAndVisible()
////                print("Window rootViewController set and window made key and visible")
//            } else {
//                print("Could not instantiate initial view controller from MainTabBar storyboard")
//            }
//            return
//        }
//        
//        self.tabBarController?.tabBar.isHidden = true
//        
//        if let lastURL = capturedMediaURL {
//            // Load the image from the last URL
//            if let imageData = try? Data(contentsOf: lastURL) {
//                // Create a UIImage from the image data
//                if let image = UIImage(data: imageData) {
//                    // Resize the image to 100x100 resolution
//                    let thumbnailImage = image.resize(targetSize: CGSize(width: 100, height: 100))
//                    // Assign the thumbnail image to an image view or display it as needed
//                    // For example, if you have an imageView:
//                    self.thumbnailImg.image = thumbnailImage
//                }
//            }
//        } else {
//            self.thumbnailImg.image = .none
//        }
//        
//        self.configureAudioSession()
//        
//        //        let mediaCount = self.capturedMediaURLs.count
//        //        self.mediaCountLbl.text = "\(mediaCount)"
//    }
//    
//    //Helping Functions
//    func focusAnimationAt(_ point: CGPoint) {
//        let focusView = UIImageView(image: #imageLiteral(resourceName: "focus"))
//        focusView.center = point
//        focusView.alpha = 0.0
//        view.addSubview(focusView)
//        
//        UIView.animate(withDuration: 0.25, delay: 0.0, options: .curveEaseInOut, animations: {
//            focusView.alpha = 1.0
//            focusView.transform = CGAffineTransform(scaleX: 1.25, y: 1.25)
//        }) { (success) in
//            UIView.animate(withDuration: 0.15, delay: 0.5, options: .curveEaseInOut, animations: {
//                focusView.alpha = 0.0
//                focusView.transform = CGAffineTransform(translationX: 0.6, y: 0.6)
//            }) { (success) in
//                focusView.removeFromSuperview()
//            }
//        }
//    }
//    
//    func hideButtons() {
//        UIView.animate(withDuration: 0.25) {
//            self.flashButton.alpha = 0.0
//            self.flipCameraButton.alpha = 0.0
//            self.videoModesContView.isHidden = true
//            self.cancelButtonCont.isHidden = true
//        }
//    }
//    
//    func showButtons() {
//        UIView.animate(withDuration: 0.25) {
//            self.flashButton.alpha = 1.0
//            self.flipCameraButton.alpha = 1.0
//            self.videoModesContView.isHidden = false
//            self.cancelButtonCont.isHidden = false
//        }
//    }
//    
//    func toggleFlashAnimation() {
//        if flashMode == .auto {
//            flashMode = .on
//            flashIconImg.image = UIImage(named: "flash")
//        }else if flashMode == .on{
//            flashMode = .off
//            flashIconImg.image = UIImage(named: "flashOutline")
//        }else if flashMode == .off{
//            flashMode = .auto
//            flashIconImg.image = UIImage(named: "flashauto")
//        }
//    }
//    
//    // Start the timer when recording begins
//    func startTimer() {
//        recordingStartTime = Date()
//        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
//            self?.updateTimerLabel()
//        }
//    }
//    
//    // Update UI with the timer value
//    func updateTimerLabel() {
//        guard let startTime = recordingStartTime else { return }
//        let elapsedTime = Date().timeIntervalSince(startTime)
//        let timeString = formattedTimeString(for: elapsedTime)
//        // Update your timer label with timeString
//        videoRecordingCountLbl.text = timeString
//    }
//    
//    // Stop the timer when recording ends
//    func stopTimer() {
//        timer?.invalidate()
//        timer = nil
//    }
//    
//    // Format the elapsed time as a string (e.g., "00:00:00")
//    // Format the elapsed time as a string (e.g., "00:00" or "00:00:00")
//    func formattedTimeString(for elapsedTime: TimeInterval) -> String {
//        let formatter = DateComponentsFormatter()
//        var allowedUnits: NSCalendar.Unit = [.minute, .second]
//        
//        if elapsedTime >= 3600 { // If elapsed time is at least 1 hour
//            allowedUnits.insert(.hour)
//        }
//        
//        formatter.allowedUnits = allowedUnits
//        formatter.zeroFormattingBehavior = .pad
//        return formatter.string(from: elapsedTime) ?? "00:00"
//    }
//    
//    //MARK: - IBActions
//    @IBAction func videoModeSelected(_ sender: UIButton) {
//        captureMode = .Video
//        videoModeImg.image = UIImage(named: "videoSelected")
//        videoModeLbl.textColor = .white
//        moodModeImg.image = UIImage(named: "moodsIconGrey")
//        moodModeLbl.textColor = .lightGray
//    }
//    
//    @IBAction func moodModeSelected(_ sender: UIButton) {
//        captureMode = .Mood
//        videoModeImg.image = UIImage(named: "videoUnselected")
//        videoModeLbl.textColor = .lightGray
//        moodModeImg.image = UIImage(named: "MoodsIcon")
//        moodModeLbl.textColor = .white
//    }
//    
//    @IBAction func cameraSwitchTapped(_ sender: Any) {
//        switchCamera()
//    }
//    
//    @IBAction func toggleFlashTapped(_ sender: Any) {
//        toggleFlashAnimation()
//    }
//    
//    @IBAction func cancelButton(_ sender: UIButton) {
//        // Switch to Tab 0 and show the tab bar
//        if let tabBarController = self.tabBarController {
//            tabBarController.selectedIndex = 0
//            tabBarController.tabBar.isHidden = false
//        }
//    }
//    
//    @IBAction func showCapturedMedia(_ sender: UIButton) {
//        
//        let imagePickerController = UIImagePickerController()
//        imagePickerController.delegate = self
//        imagePickerController.mediaTypes = ["public.movie"]
//        imagePickerController.sourceType = .photoLibrary
//        present(imagePickerController, animated: true, completion: nil)
//    }
//    
//    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
//        if let mediaURL = info[.mediaURL] as? URL {
//            self.capturedMediaURL = mediaURL
//
//            // Get the video duration
//            let asset = AVAsset(url: mediaURL)
//            let duration = CMTimeGetSeconds(asset.duration) // Duration in seconds
//            print("Video Duration: \(duration) seconds")
//
//            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
//                vc.mediaURL = mediaURL
//                vc.videoSelectedSegment = captureMode == .Video ? 0 : 1 //segmentedControl.selectedSegmentIndex
//                print("SelectedSegmented: \(captureMode == .Video ? "0" : "1")" )
//                vc.videoDuration = duration // Pass the duration to the next VC if needed
//                self.navigationController?.pushViewController(vc, animated: true)
//            }
//        }
//        
//        picker.dismiss(animated: true, completion: nil)
//    }
//    
//    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
//        picker.dismiss(animated: true, completion: nil)
//    }
//    
//    func checkMicrophonePermission() {
//        switch AVAudioSession.sharedInstance().recordPermission {
//        case .granted:
//            break
//        case .denied:
//            showMicrophonePermissionAlert()
//        case .undetermined:
//            requestMicrophonePermission()
//        @unknown default:
//            break
//        }
//    }
//
//    private func showMicrophonePermissionAlert() {
//        let alert = UIAlertController(
//            title: "Microphone Access Required",
//            message: "Please enable microphone access in Settings to record video with audio",
//            preferredStyle: .alert
//        )
//        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
//        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
//            UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
//        })
//        present(alert, animated: true)
//    }
//
//    private func requestMicrophonePermission() {
//        AVAudioSession.sharedInstance().requestRecordPermission { granted in
//            if !granted {
//                DispatchQueue.main.async {
//                    self.showMicrophonePermissionAlert()
//                }
//            }
//        }
//    }
//    
//    func configureAudioSession() {
//        do {
//            try AVAudioSession.sharedInstance().setCategory(.playAndRecord, mode: .videoRecording)
//            try AVAudioSession.sharedInstance().setActive(true)
//        } catch {
//            print("Audio session configuration error: \(error.localizedDescription)")
//        }
//    }
//}
//
//extension Data {
//    func writeToTemporaryDirectory() -> URL? {
//        let tempDirectoryURL = FileManager.default.temporaryDirectory
//        let tempFileURL = tempDirectoryURL.appendingPathComponent(UUID().uuidString)
//        do {
//            try write(to: tempFileURL)
//            return tempFileURL
//        } catch {
//            print("Failed to write data to temporary directory: \(error)")
//            return nil
//        }
//    }
//}
//
//// Extension to resize UIImage
//extension UIImage {
//    func resize(targetSize: CGSize) -> UIImage {
//        let size = self.size
//
//        let widthRatio  = targetSize.width  / size.width
//        let heightRatio = targetSize.height / size.height
//
//        var newSize: CGSize
//        if widthRatio > heightRatio {
//            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
//        } else {
//            newSize = CGSize(width: size.width * widthRatio,  height: size.height * widthRatio)
//        }
//
//        let rect = CGRect(x: 0, y: 0, width: newSize.width, height: newSize.height)
//
//        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
//        self.draw(in: rect)
//        let newImage = UIGraphicsGetImageFromCurrentImageContext()
//        UIGraphicsEndImageContext()
//
//        return newImage ?? UIImage()
//    }
//}
//
//extension CameraViewController: LoginSignUpControllerDelegate {
//    func didPopFromLoginVC() {
//        if let tabBarController = self.tabBarController {
//            tabBarController.selectedIndex = 0
//            tabBarController.tabBar.isHidden = false
//        }
//        self.tabBarController?.tabBar.isHidden = false
//    }
//}
