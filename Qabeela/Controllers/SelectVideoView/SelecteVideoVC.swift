//
//  SelecteVideoVC.swift
//  Qabeela
//
//  Created by macbook pro on 11/07/2024.
//

import UIKit

class SelecteVideoVC: QabeelaBaseViewController {
    
    @IBOutlet weak var selectColv: UICollectionView!

    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
        
        selectColv.delegate = self
        selectColv.dataSource = self
        
        let nib = UINib(nibName: "DiscoverVideosCell", bundle: .main)
        selectColv.register(nib, forCellWithReuseIdentifier: "DiscoverVideosCell")
    }
    
    override func onNetworkReconnect() {
        print("Reconnected to network, at \(self)")
        guard self.isTopMostViewController() else {
            print("⛔️ Not topmost VC. Skipping API calls.")
            return
        }
        print("✅ Topmost VC. Proceeding to call APIs.")
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.dismiss(animated: true)
    }
}

extension SelecteVideoVC: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return 30
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "DiscoverVideosCell", for: indexPath) as? DiscoverVideosCell else {return UICollectionViewCell()}
        cell.playIcon.image = UIImage(named: "play")
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print("\(indexPath.item)")
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: (collectionView.frame.width/3) - 5, height: (collectionView.frame.width/3) - 5)
    }
}
