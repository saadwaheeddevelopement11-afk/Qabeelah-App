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

class CameraViewController: SwiftyCamViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var captureButton: SwiftyRecordButton!
    @IBOutlet weak var flipCameraButton: UIButton!
    @IBOutlet weak var flashButton: UIButton!
    @IBOutlet weak var thumbnailImg: UIImageView!
    @IBOutlet weak var mediaCountLbl: UILabel!
    @IBOutlet weak var videoRecordingCountLbl: UILabel!
    @IBOutlet weak var segmentedControl: UISegmentedControl!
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
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard UserDefaults.standard.bool(forKey: Constants().kIsLoggedIn) else {return}
        
        captureButton.delegate = self
        cameraDelegate = self
        captureButton.buttonEnabled = true
        videoRecordingCountLbl.isHidden = true
        
        segmentedControl.selectedSegmentIndex = 1
        self.audioEnabled = true
        
        // Set the text color to white for all segments
        segmentedControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .normal)
        segmentedControl.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        segmentedControl.addTarget(self, action: #selector(segmentedControlValueChanged(_:)), for: .valueChanged)
        
        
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
//            self.segmentedControl.isHidden = true
        }
    }
    
    func showButtons() {
        UIView.animate(withDuration: 0.25) {
            self.flashButton.alpha = 1.0
            self.flipCameraButton.alpha = 1.0
            self.videoModesContView.isHidden = false
            self.cancelButtonCont.isHidden = false
//            self.segmentedControl.isHidden = false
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
    
    // MARK: - Actions
    @objc func segmentedControlValueChanged(_ sender: UISegmentedControl) {
        switch sender.selectedSegmentIndex {
        case 0:
            captureMode = .Video
        case 1:
            captureMode = .Mood
        default:
            break
        }
    }
    
    //MARK: - IBActions
    @IBAction func videoModeSelected(_ sender: UIButton) {
        captureMode = .Video
        videoModeImg.image = UIImage(named: "videoSelected")
        videoModeLbl.textColor = .white
        moodModeImg.image = UIImage(named: "moodsIconGrey")
        moodModeLbl.textColor = .lightGray
    }
    
    @IBAction func moodModeSelected(_ sender: UIButton) {
        captureMode = .Mood
        videoModeImg.image = UIImage(named: "videoUnselected")
        videoModeLbl.textColor = .lightGray
        moodModeImg.image = UIImage(named: "MoodsIcon")
        moodModeLbl.textColor = .white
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
        
        //        let vc = self.storyboard?.instantiateViewController(withIdentifier: "SelecteVideoVC") as! SelecteVideoVC
        ////        vc.mediaURLs = capturedMediaURLs
        ////        vc.mediaDelegate = self
        //        vc.modalPresentationStyle = .fullScreen
        //        self.present(vc, animated: true)
        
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

            if let vc = self.storyboard?.instantiateViewController(withIdentifier: "VideoEditorVC") as? VideoEditorVC {
                vc.mediaURL = mediaURL
                vc.videoSelectedSegment = captureMode == .Video ? 0 : 1 //segmentedControl.selectedSegmentIndex
                print("SelectedSegmented: \(captureMode == .Video ? "0" : "1")" )
                vc.videoDuration = duration // Pass the duration to the next VC if needed
                self.navigationController?.pushViewController(vc, animated: true)
            }
        }
        
        picker.dismiss(animated: true, completion: nil)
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
