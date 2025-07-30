//
//  VisitProfileViewController.swift
//  Qabeela
//
//  Created by macbook pro on 03/07/2024.
//

import UIKit

class VisitProfileViewController: QabeelaBaseViewController {

    @IBOutlet weak var videosColv: UICollectionView!
    @IBOutlet weak var profileImgContView: UIView!
    @IBOutlet weak var profileImg: UIImageView!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        videosColv.delegate = self
        videosColv.dataSource = self
        
        profileImgContView.layer.cornerRadius = profileImgContView.frame.height/2
        profileImg.layer.cornerRadius = profileImg.frame.height/2
        
        videosColv.register(UINib(nibName: "ReelsCell", bundle: .main), forCellWithReuseIdentifier: "ReelsCell")
    }
    
    @IBAction func backBtn(_ sender: UIButton) {
        self.navigationController?.popViewController(animated: true)
    }
}

extension VisitProfileViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return 20
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "ReelsCell", for: indexPath) as? ReelsCell else {return UICollectionViewCell()}
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        print("Selected Index: \(indexPath.item)")
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: (collectionView.frame.width/3) - 5, height: (collectionView.frame.width/3) * 1.5)
    }
}
