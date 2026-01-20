//
//  EditingToolsViewController.swift
//  Qabeela
//
//  Created by macbook pro on 27/01/2025.
//

import AVFoundation
import UIKit
import RealmSwift

protocol TextEditorDelegate: AnyObject {
    func didEnterText(_ text: String)
    func didAddEmoji(_ image: UIImage?)
    func didAddMusic(_ audioURL: URL?)
}

enum EditingTools {
    case addText
    case addStickers
    case addMusic
    case cropVideo
}

class EditingToolsViewController: QabeelaBaseViewController {
    
    @IBOutlet weak var viewHeight: NSLayoutConstraint!
    @IBOutlet weak var stickersColv: UICollectionView!
    
    @IBOutlet weak var musicTblView: UITableView!
    
    @IBOutlet weak var addTextCont: UIView!
    @IBOutlet weak var addStickerCont: UIView!
    @IBOutlet weak var addMusicCont: UIView!
    @IBOutlet weak var cropCont: UIView!
    
    @IBOutlet weak var addTextTextView: UITextView!
    
    @IBOutlet weak var searchTextField: UITextField!
    
    var textEditorDelegate: TextEditorDelegate?
    var selectedTool: EditingTools = .addMusic
    
    var audioPlayer: AVAudioPlayer?
    
    var sounds = [SoundModel]()
    var filteredSounds: [SoundModel] = []
    var selectedIndex: Int? = nil
    var currentlyPlayingSound: SoundModel?
    var currentlyPlayingIndexPath: IndexPath?
    
    let stickers = ["sticker_1", "sticker_2", "sticker_3", "sticker_4", "sticker_5", "sticker_6", "sticker_7", "sticker_8", "sticker_9", "sticker_10", "sticker_11", "sticker_12", "sticker_13", "sticker_14"]

    override func viewDidLoad() {
        super.viewDidLoad()

        // Set background to clear for transparent popup
        view.backgroundColor = .clear

        // Dismiss when tapping outside the content view
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleBackgroundTap(_:)))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)

        stickersColv.delegate = self
        stickersColv.dataSource = self
        
        musicTblView.delegate = self
        musicTblView.dataSource = self
        
        stickersColv.register(UINib(nibName: "StickersColvCellCollectionViewCell", bundle: .main), forCellWithReuseIdentifier: "StickersColvCellCollectionViewCell")
        musicTblView.register(UINib(nibName: "MusicListTblViewCell", bundle: .main), forCellReuseIdentifier: "MusicListTblViewCell")
        
        switch selectedTool {
        case .addText:
            viewHeight.constant = self.view.bounds.height / 4.5
            addTextCont.isHidden = false
            addStickerCont.isHidden = true
            addMusicCont.isHidden = true
            cropCont.isHidden = true
        case .addStickers:
            viewHeight.constant = self.view.bounds.height / 3.5
            addTextCont.isHidden = true
            addStickerCont.isHidden = false
            addMusicCont.isHidden = true
            cropCont.isHidden = true
        case .addMusic:
            viewHeight.constant = self.view.bounds.height / 1.5
            addTextCont.isHidden = true
            addStickerCont.isHidden = true
            addMusicCont.isHidden = false
            cropCont.isHidden = true
            getSounds()
            
        case .cropVideo:
            viewHeight.constant = self.view.bounds.height / 4
            addTextCont.isHidden = true
            addStickerCont.isHidden = true
            addMusicCont.isHidden = true
            cropCont.isHidden = false
        }
        
        searchTextField.addTarget(self, action: #selector(searchTextChanged(_:)), for: .editingChanged)
        
        // Set audio session to play through bottom speaker
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    /// Handles taps on the background to dismiss the tools sheet
    @objc private func handleBackgroundTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: view)

        // If tap is inside any of the visible content containers, ignore
        let containers: [UIView] = [addTextCont, addStickerCont, addMusicCont, cropCont]
        for container in containers where !container.isHidden {
            if container.frame.contains(location) {
                return
            }
        }

        // Tap was outside content → dismiss the controller
        dismiss(animated: true, completion: nil)
    }
    
    override func onNetworkReconnect() {
        print("Reconnedted to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    @objc func searchTextChanged(_ textField: UITextField) {
        filterSounds(with: textField.text ?? "")
    }
    
    func filterSounds(with searchText: String) {
        if searchText.isEmpty {
            filteredSounds = sounds
        } else {
            filteredSounds = sounds.filter { $0.title.lowercased().contains(searchText.lowercased()) }
        }
        musicTblView.reloadData()
    }
    
//    func getSounds() {
//        getAPIResponse(api: .getSound, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
//            print("Response: \(response)")
//            self.sounds = self.parseSoundResponse(jsonData: response) ?? []
//            self.filteredSounds = self.sounds
//            self.musicTblView.reloadData()
//        }
//    }
    
    func getSounds() {
        // First load any locally saved sounds from Realm
        let realm = try! Realm()
        let localSounds = realm.objects(Sound.self)
        
        Loader.shared.showLoader(on: self.view)
        // Then fetch from server
        getAPIResponse(api: .getSound, querUrl: nil, parameter: nil, urlEncoding: nil, jsonEncoding: .default, method: .get, header: getHeaderContent()) { response in
            Loader.shared.hideLoader()
            print("Response: \(response)")
            
            // Parse server response
            guard let serverSounds = self.parseSoundResponse(jsonData: response) else {
                return
            }
            
            // Merge with local data
            var mergedSounds = serverSounds.map { serverSound -> SoundModel in
                var sound = serverSound
                if let localSound = localSounds.first(where: { $0.id == serverSound.id }) {
                    sound.localPath = localSound.localPath
                }
                return sound
            }
            
            self.sounds = mergedSounds
            self.filteredSounds = self.sounds
            self.musicTblView.reloadData()
        }
    }
    
    func parseSoundResponse(jsonData: Data) -> [SoundModel]? {
        do {
            let decoder = JSONDecoder()
            let sounds = try decoder.decode([SoundModel].self, from: jsonData)
            for sound in sounds {
                print("ID: \(sound.id), Title: \(sound.title), Sound Path: \(sound.soundPath)")
            }
            return sounds
        } catch {
            print("Error decoding JSON: \(error)")
            return nil
        }
    }
    
    func downloadSound(_ sound: Sound, completion: @escaping (Bool) -> Void) {
        guard let url = URL(string: sound.soundPath) else {
            completion(false)
            return
        }
        
        guard let destinationURL = getLocalFileURL(for: currentlyPlayingSound ?? nil) else {return}
        
        let task = URLSession.shared.downloadTask(with: url) { (tempURL, response, error) in
            guard let tempURL = tempURL, error == nil else {
                completion(false)
                return
            }
            
            do {
                // Move the file to the local destination
                try FileManager.default.moveItem(at: tempURL, to: destinationURL)
                
                // Save the local path in the database
                let realm = try Realm()
                try realm.write {
                    sound.localPath = destinationURL.path
                    realm.add(sound, update: .modified)
                }
                completion(true)
            } catch {
                print("Error saving file: \(error)")
                completion(false)
            }
        }
        task.resume()
    }

//    func getLocalFileURL(for id: Int) -> URL? {
//        
//        let realm = try! Realm()
//        
//        if let existingSound = realm.object(ofType: Sound.self, forPrimaryKey: id) {
//            if let localURL = URL(string: existingSound.localPath ?? "") {
//                return localURL
//            }
//        }
//        
//        //        let fileManager = FileManager.default
//        //        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
//        //        let fileURL = documentsURL.appendingPathComponent("\(title).mp3")
//        //        return fileURL
//        return nil
//    }
    
    func getLocalFileURL(for sound: SoundModel?) -> URL? {
        guard let id = sound?.id else {return nil}
        let documentsURL = getDocumentsDirectory()
        let fileName = "sound_\(id).mp3" // Unique filename based on sound ID
        return documentsURL.appendingPathComponent(fileName)
    }
    
//    func isSoundDownloaded(id: Int) -> Bool {
//        let realm = try! Realm()
//        
//        if let realmSound = realm.object(ofType: Sound.self, forPrimaryKey: id),
//           let localPath = realmSound.localPath,
//           !localPath.isEmpty {
//            
//            let fileURL = URL(fileURLWithPath: localPath)
//            return FileManager.default.fileExists(atPath: fileURL.path)
//        }
//        
//        return false
//    }
    
    func isSoundDownloaded(id: Int) -> Bool {
        let realm = try! Realm()
        if let realmSound = realm.object(ofType: Sound.self, forPrimaryKey: id),
           let localPath = realmSound.localPath {
            return FileManager.default.fileExists(atPath: localPath)
        }
        return false
    }
    
    @IBAction func closeBtn(_ sender: UIButton) {
        self.dismiss(animated: true)
    }
    
    @IBAction func addText(_ sender: UIButton) {
        guard addTextTextView.text != "" else {
            self.showToast(message: "Please add some text first")
            return
        }
        self.dismiss(animated: true)
        textEditorDelegate?.didEnterText(addTextTextView.text)
    }
    
//    @IBAction func musicSelectionDone(_ sender: UIButton) {
//        
//        guard selectedIndex != nil else {return}
//        self.dismiss(animated: true)
//        let id = filteredSounds[selectedIndex!].id
//        let realm = try! Realm()
//        guard let realmSound = realm.object(ofType: Sound.self, forPrimaryKey: id), let localPath = realmSound.localPath else { return }
//        guard let url = URL(string: localPath) else {return}
//        textEditorDelegate?.didAddMusic(url)
//    }
    
    @IBAction func musicSelectionDone(_ sender: UIButton) {
        guard let selectedIndex = selectedIndex else {
            self.showToast(message: "Please select a sound first")
            return
        }
        
        let selectedSound = filteredSounds[selectedIndex]
        
        // Get the local path from Realm
        let realm = try! Realm()
        if let realmSound = realm.object(ofType: Sound.self, forPrimaryKey: selectedSound.id),
           let localPath = realmSound.localPath {
            
            let fileURL = URL(fileURLWithPath: localPath)
            self.dismiss(animated: true) {
                self.textEditorDelegate?.didAddMusic(fileURL)
            }
        } else {
            self.showToast(message: "Sound not downloaded properly")
        }
    }
    
    @objc func playSound(_ sender: UIButton) {
        let indexPath = IndexPath(row: sender.tag, section: 0)
        let sound = filteredSounds[sender.tag]
        
        // If the same sound is playing, toggle play/pause
        if currentlyPlayingSound == sound {
            if let player = audioPlayer, player.isPlaying {
                player.stop()
                updatePlayIcon(for: sound, isPlaying: false)
                currentlyPlayingSound = nil
            } else {
                audioPlayer?.play()
                updatePlayIcon(for: sound, isPlaying: true)
            }
            return
        }
        
        // Stop previous playback
        stopCurrentAudio()
        
        // Play new sound
        playSoundFromLocalPath(sound)
        currentlyPlayingIndexPath = indexPath
    }
    
    @objc func playSoundFromURL(_ sender: UIButton) {
        let sound = filteredSounds[sender.tag]
        guard let url = URL(string: sound.soundPath) else { return }
        
        // Stop previous playback before playing a new one
        stopCurrentAudio()
        
        playSoundFromServerURL(url)
        currentlyPlayingSound = sound
        updatePlayIcon(for: sound, isPlaying: true)
    }
    
//    func playSoundFromLocalPath(_ sound: SoundModel) {
//        let realm = try! Realm()
//        guard let realmSound = realm.object(ofType: Sound.self, forPrimaryKey: sound.id),
//              let localPath = realmSound.localPath else { return }
//        
//        let fileURL = URL(fileURLWithPath: localPath)
//        if FileManager.default.fileExists(atPath: localPath) {
//            do {
//                audioPlayer = try AVAudioPlayer(contentsOf: fileURL)
//                audioPlayer?.delegate = self
//                audioPlayer?.play()
//                
//                currentlyPlayingSound = sound
//                updatePlayIcon(for: sound, isPlaying: true)
//            } catch {
//                print("Error playing sound: \(error.localizedDescription)")
//            }
//        } else {
//            print("File does not exist at path: \(localPath)")
//        }
//    }
    
    func playSoundFromLocalPath(_ sound: SoundModel) {
        stopCurrentAudio() // Stop any currently playing audio
        
        guard let localPath = sound.localPath else {
            print("No local path for sound")
            return
        }
        
        let fileURL = URL(fileURLWithPath: localPath)
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: fileURL)
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
            
            currentlyPlayingSound = sound
            updatePlayIcon(for: sound, isPlaying: true)
        } catch {
            print("Error playing sound: \(error.localizedDescription)")
            // If playback fails, try to re-download the file
            self.showToast(message: "Error playing sound. Re-downloading...")
            self.downloadAndSaveFile(from: URL(string: sound.soundPath)!, sound: sound, index: 0) { success, _ in
                if success {
                    self.playSoundFromLocalPath(sound)
                }
            }
        }
    }
    
    func playSoundFromServerURL(_ url: URL) {
        let playerItem = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: playerItem)
        player.play()
    }
    
    func stopCurrentAudio() {
        if let player = audioPlayer {
            player.stop()
            player.currentTime = 0
        }
        
        if let previousSound = currentlyPlayingSound {
            updatePlayIcon(for: previousSound, isPlaying: false)
        }
        
        currentlyPlayingSound = nil
        currentlyPlayingIndexPath = nil
    }
    
    func updatePlayIcon(for sound: SoundModel, isPlaying: Bool) {
        if let index = filteredSounds.firstIndex(where: { $0.id == sound.id }) {
            let indexPath = IndexPath(row: index, section: 0)
            if let cell = musicTblView.cellForRow(at: indexPath) as? MusicListTblViewCell {
                cell.playImg.image = UIImage(systemName: isPlaying ? "pause.fill" : "play.fill")
            }
        }
    }
}

extension EditingToolsViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return stickers.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "StickersColvCellCollectionViewCell", for: indexPath) as? StickersColvCellCollectionViewCell else {return UICollectionViewCell()}
        cell.stickerImg.image = UIImage(named: stickers[indexPath.item]) //UIImage(named: "sticker_\(indexPath.item+1)")
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print("Index: \(indexPath.item)")
        self.dismiss(animated: true)
        textEditorDelegate?.didAddEmoji(UIImage(named: stickers[indexPath.item]) ?? nil)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 40, height: 40)
    }
}

extension EditingToolsViewController: UITableViewDelegate, UITableViewDataSource {
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.filteredSounds.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
            guard let cell = tableView.dequeueReusableCell(withIdentifier: "MusicListTblViewCell") as? MusicListTblViewCell else { return UITableViewCell() }
            
            let sound = filteredSounds[indexPath.row]
            cell.configure(with: sound)
            
            // Configure play button
            cell.playBtn.tag = indexPath.row
        if isSoundDownloaded(id: sound.id) {
                cell.playImg.image = (currentlyPlayingSound == sound && audioPlayer?.isPlaying == true) ? UIImage(systemName: "pause.fill") : UIImage(systemName: "play.fill")
                cell.playBtn.removeTarget(self, action: #selector(playSoundFromURL(_:)), for: .touchUpInside)
                cell.playBtn.addTarget(self, action: #selector(playSound(_:)), for: .touchUpInside)
            } else {
                cell.playImg.image = UIImage(systemName: "play.fill")
                cell.playBtn.removeTarget(self, action: #selector(playSound(_:)), for: .touchUpInside)
                cell.playBtn.addTarget(self, action: #selector(playSoundFromURL(_:)), for: .touchUpInside)
            }
            
            // Configure select/download button
            cell.selectOrDownloadBtn.tag = indexPath.row
            if isSoundDownloaded(id: sound.id) {
                cell.selectOrDownloadImg.image = sound.isSelected ? UIImage(named: "greenTick") : nil
                cell.selectOrDownloadBtn.removeTarget(self, action: #selector(downloadAndSelectSound(_:)), for: .touchUpInside)
                cell.selectOrDownloadBtn.addTarget(self, action: #selector(selectSound(_:)), for: .touchUpInside)
            } else {
                cell.selectOrDownloadImg.image = UIImage(named: "downloadIcon")
                cell.selectOrDownloadBtn.removeTarget(self, action: #selector(selectSound(_:)), for: .touchUpInside)
                cell.selectOrDownloadBtn.addTarget(self, action: #selector(downloadAndSelectSound(_:)), for: .touchUpInside)
            }
            
            return cell
        }
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let sound = filteredSounds[indexPath.row]

        if isSoundDownloaded(id: sound.id) {
            // Deselect the previously selected sound (if any)
            if let selectedIndex = selectedIndex {
                filteredSounds[selectedIndex].isSelected = false
                musicTblView.reloadRows(at: [IndexPath(row: selectedIndex, section: 0)], with: .none)
            }

            // Select the new sound
            filteredSounds[indexPath.row].isSelected = true
            selectedIndex = indexPath.row
            musicTblView.reloadRows(at: [indexPath], with: .none)
        } else {
            // If the sound is not downloaded, start downloading it
            guard let url = URL(string: sound.soundPath) else { return }
            downloadAndSaveFile(from: url, sound: sound, index: indexPath.row) { success, localURL in
                if success, let localURL = localURL {
                    print("File saved successfully at: \(localURL.path)")
                    DispatchQueue.main.async {
                        // Deselect the previously selected sound (if any)
                        if let selectedIndex = self.selectedIndex {
                            self.filteredSounds[selectedIndex].isSelected = false
                            self.musicTblView.reloadRows(at: [IndexPath(row: selectedIndex, section: 0)], with: .none)
                        }

                        // Update the localPath and mark the sound as selected
                        self.filteredSounds[indexPath.row].localPath = localURL.path
                        self.filteredSounds[indexPath.row].isSelected = true
                        self.selectedIndex = indexPath.row
                        self.musicTblView.reloadRows(at: [indexPath], with: .none)
                    }
                } else {
                    print("Failed to download or save the file.")
                }
            }
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 50
    }
    
    @objc func selectSound(_ sender: UIButton) {
        let index = sender.tag

        // Deselect the previously selected sound (if any)
        if let selectedIndex = selectedIndex {
            filteredSounds[selectedIndex].isSelected = false
            musicTblView.reloadRows(at: [IndexPath(row: selectedIndex, section: 0)], with: .none)
        }

        // Select the new sound
        filteredSounds[index].isSelected = true
        selectedIndex = index
        musicTblView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
    }

    @objc func downloadAndSelectSound(_ sender: UIButton) {
        let index = sender.tag
        let sound = filteredSounds[index]

        guard let url = URL(string: sound.soundPath) else { return }
        downloadAndSaveFile(from: url, sound: sound, index: index) { success, localURL in
            if success, let localURL = localURL {
                print("File saved successfully at: \(localURL.path)")
                DispatchQueue.main.async {
                    // Deselect the previously selected sound (if any)
                    if let selectedIndex = self.selectedIndex {
                        self.filteredSounds[selectedIndex].isSelected = false
                        self.musicTblView.reloadRows(at: [IndexPath(row: selectedIndex, section: 0)], with: .none)
                    }

                    // Update the localPath and mark the sound as selected
                    self.filteredSounds[index].localPath = localURL.path
                    self.filteredSounds[index].isSelected = true
                    self.selectedIndex = index
                    self.musicTblView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                }
            } else {
                print("Failed to download or save the file.")
            }
        }
    }
    
    @objc func downloadSoundTapped(_ sender: UIButton) {
        guard let url = URL(string: filteredSounds[sender.tag].soundPath) else {return}
        downloadAndSaveFile(from: url, sound: filteredSounds[sender.tag], index: sender.tag) { (success, localURL) in
            if success, let localURL = localURL {
                print("File saved successfully at: \(localURL.path)")
                // Proceed with playing the file
                DispatchQueue.main.async {
                    let indexPath = IndexPath(row: sender.tag, section: 0)
                    self.musicTblView.reloadRows(at: [indexPath], with: .none)
                }
            } else {
                print("Failed to download or save the file.")
            }
        }
    }
    
//    func downloadAndSaveFile(from url: URL, sound: SoundModel, index: Int, completion: @escaping (Bool, URL?) -> Void) {
//        var updatedSound = filteredSounds[index]
//        updatedSound.isDownloading = true
//        filteredSounds[index] = updatedSound
//        let indexPath = IndexPath(item: index, section: 0)
//        musicTblView.reloadRows(at: [indexPath], with: .none)
//
//        let session = URLSession(configuration: .default)
//        let downloadTask = session.downloadTask(with: url) { (tempLocalUrl, response, error) in
//            if let error = error {
//                print("Download error: \(error)")
//                completion(false, nil)
//                return
//            }
//
//            guard let tempLocalUrl = tempLocalUrl else {
//                print("Failed to retrieve temporary file URL")
//                completion(false, nil)
//                return
//            }
//
//            // Save the downloaded file to the Documents directory
//            let documentsDirectory = self.getDocumentsDirectory()
//            let destinationURL = documentsDirectory.appendingPathComponent(sound.title)
//
//            // Check if the file already exists and delete it if needed
//            if FileManager.default.fileExists(atPath: destinationURL.path) {
//                do {
//                    try FileManager.default.removeItem(at: destinationURL)
//                } catch {
//                    print("Error deleting existing file: \(error)")
//                }
//            }
//
//            // Move the downloaded file to the Documents directory
//            do {
//                try FileManager.default.moveItem(at: tempLocalUrl, to: destinationURL)
//                print("File moved successfully to \(destinationURL.path)")
//
//                // Save the localPath to Realm
//                self.saveLocalPathToRealm(sound: sound, localPath: destinationURL.path)
//
//                completion(true, destinationURL)
//            } catch {
//                print("Error saving file: \(error)")
//                completion(false, nil)
//            }
//
//            DispatchQueue.main.async {
//                self.filteredSounds[index].isDownloading = false
//                self.musicTblView.reloadRows(at: [indexPath], with: .none)
//            }
//        }
//
//        downloadTask.progressHandler { progress in
//            DispatchQueue.main.async {
//                print("Music download Progress: \(Float(progress))%")
//                self.filteredSounds[index].progress = Float(progress)
//                self.musicTblView.reloadRows(at: [indexPath], with: .none)
//            }
//        }
//
//        downloadTask.resume()
//    }
    
    func downloadAndSaveFile(from url: URL, sound: SoundModel, index: Int, completion: @escaping (Bool, URL?) -> Void) {
        // Update UI to show downloading state
        filteredSounds[index].isDownloading = true
        let indexPath = IndexPath(row: index, section: 0)
        musicTblView.reloadRows(at: [indexPath], with: .none)
        
        let destinationURL = getLocalFileURL(for: sound)
        
        let session = URLSession(configuration: .default)
        let downloadTask = session.downloadTask(with: url) { (tempLocalUrl, response, error) in
            // Handle errors
            if let error = error {
                print("Download error: \(error)")
                DispatchQueue.main.async {
                    self.filteredSounds[index].isDownloading = false
                    self.musicTblView.reloadRows(at: [indexPath], with: .none)
                }
                completion(false, nil)
                return
            }
            
            guard let tempLocalUrl = tempLocalUrl else {
                print("No temporary file URL")
                DispatchQueue.main.async {
                    self.filteredSounds[index].isDownloading = false
                    self.musicTblView.reloadRows(at: [indexPath], with: .none)
                }
                completion(false, nil)
                return
            }
            
            do {
                // Remove existing file if it exists
                if FileManager.default.fileExists(atPath: destinationURL?.path ?? "") {
                    if destinationURL != nil {
                        try FileManager.default.removeItem(at: destinationURL!)
                    }
                }
                
                // Move the file
                if destinationURL != nil {
                    try FileManager.default.moveItem(at: tempLocalUrl, to: destinationURL!)
                    print("File saved to: \(destinationURL?.path ?? "null")")
                }
                // Save to Realm
                let realm = try Realm()
                try realm.write {
                    let soundObject: Sound
                    if let existing = realm.object(ofType: Sound.self, forPrimaryKey: sound.id) {
                        soundObject = existing
                    } else {
                        soundObject = Sound(id: sound.id, title: sound.title, soundPath: sound.soundPath)
                    }
                    soundObject.localPath = destinationURL?.path
                    realm.add(soundObject, update: .modified)
                }
                
                // Update the local model
                DispatchQueue.main.async {
                    self.filteredSounds[index].localPath = destinationURL?.path
                    self.filteredSounds[index].isDownloading = false
                    self.musicTblView.reloadRows(at: [indexPath], with: .none)
                    completion(true, destinationURL)
                }
                
            } catch {
                print("Error saving file: \(error)")
                DispatchQueue.main.async {
                    self.filteredSounds[index].isDownloading = false
                    self.musicTblView.reloadRows(at: [indexPath], with: .none)
                }
                completion(false, nil)
            }
        }
        
        // Track download progress
        downloadTask.progressHandler { progress in
            DispatchQueue.main.async {
                self.filteredSounds[index].progress = Float(progress)
                if let cell = self.musicTblView.cellForRow(at: indexPath) as? MusicListTblViewCell {
//                    cell.progressView.progress = Float(progress)
                    cell.downloadPercentageLbl.text = "Downloading: \(Int(progress * 100))%" //"\(Int(progress))"
                    print("Progress: \(progress)")
                }
            }
        }
        
        downloadTask.resume()
    }

    func saveLocalPathToRealm(sound: SoundModel, localPath: String) {
        let realm = try! Realm()

        if let existingSound = realm.object(ofType: Sound.self, forPrimaryKey: sound.id) {
            try! realm.write {
                existingSound.localPath = localPath
            }

            // Update the sounds array
            if let index = sounds.firstIndex(where: { $0.id == sound.id }) {
                sounds[index].localPath = localPath
            }
        } else {
            let newSound = Sound(id: sound.id, title: sound.title, soundPath: sound.soundPath)
            newSound.localPath = localPath
            try! realm.write {
                realm.add(newSound)
            }

            // Update the sounds array
            sounds.append(SoundModel(
                id: newSound.id,
                title: newSound.title,
                soundPath: newSound.soundPath,
                localPath: newSound.localPath
            ))
        }
    }

//    func getDocumentsDirectory() -> URL {
//        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
//    }
    
    func getDocumentsDirectory() -> URL {
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    func saveDownloadedFile(from location: URL, with fileName: String) -> URL {
        let documentsDirectory = getDocumentsDirectory()
        let destinationURL = documentsDirectory.appendingPathComponent(fileName)

        // Check if file already exists and remove it before moving new one
        if FileManager.default.fileExists(atPath: destinationURL.path) {
            do {
                try FileManager.default.removeItem(at: destinationURL)
            } catch {
                print("Error deleting existing file: \(error)")
            }
        }

        // Move the file to the destination
        do {
            try FileManager.default.moveItem(at: location, to: destinationURL)
            print("File moved successfully to \(destinationURL.path)")
        } catch {
            print("Error saving file: \(error)")
        }
        return destinationURL
    }
}

// MARK: - SoundModel
struct SoundModel: Codable, Equatable {
    let id: Int
    let title: String
    let soundPath: String
    var localPath: String? // To store the downloaded file path
    var isDownloading: Bool = false
    var isSelected: Bool = false
    var progress: Float = 0.0 // To track the download percentage
    
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case soundPath = "sound_path"
    }
}

extension URLSessionTask {
    func progressHandler(_ handler: @escaping (Double) -> Void) {
        let observation = self.progress.observe(\.fractionCompleted) { progress, _ in
            handler(progress.fractionCompleted)
        }
        objc_setAssociatedObject(self, "progressObservation", observation, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
    }
}

extension UIView {
    func findSuperview<T: UIView>(of type: T.Type) -> T? {
        var superview = self.superview
        while let view = superview {
            if let typedView = view as? T {
                return typedView
            }
            superview = view.superview
        }
        return nil
    }
}

extension EditingToolsViewController: AVAudioPlayerDelegate {
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if flag {
            print("Sound finished playing successfully")

            // Update the play icon back to play
            updatePlayIcon(for: currentlyPlayingSound ?? nil, isPlaying: false)
        } else {
            print("Sound playback failed")
        }
    }
    
    func updatePlayIcon(for sound: SoundModel?, isPlaying: Bool) {
        guard sound != nil else {return}
        if let index = sounds.firstIndex(where: { $0.id == sound?.id }) {
            let indexPath = IndexPath(row: index, section: 0)
            if let cell = musicTblView.cellForRow(at: indexPath) as? MusicListTblViewCell {
                cell.playImg.image = isPlaying ? UIImage(systemName: "pause.fill") : UIImage(systemName: "play.fill")
            }
        }
    }
}
