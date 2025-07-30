//
//  DiscoverColvDelegateExtension.swift
//  Qabeela
//
//  Created by macbook pro on 23/07/2024.
//

import UIKit

extension DiscoverViewController: UICollectionViewDelegate, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return areCategoriesLoaded ? allCategories.count : 6
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "SearchHorizontalScrollCell", for: indexPath) as? SearchHorizontalScrollCell else {
            return UICollectionViewCell()
        }
        if areCategoriesLoaded {
            cell.categoryBackView.hideSkeleton()
            cell.categoryBackView.stopSkeletonAnimation()
            cell.categoryLbl.text = allCategories[indexPath.item].english.uppercased()
            cell.categoryBackView.backgroundColor = indexPath.item == selectedIndex ? UIColor(named: "grayColorBg") : .clear
        } else {
            cell.categoryBackView.showSkeleton()
            cell.categoryBackView.startSkeletonAnimation()
        }
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard areCategoriesLoaded else {return}
        selectedIndex = indexPath.item
        horizontalScrollColv.reloadData()
        let selectedCategoryId = Int(allCategories[indexPath.item].lang_key) ?? 0
        loadCategoryVideos(categoryId: selectedCategoryId)
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        guard areCategoriesLoaded else {return CGSize(width: 130, height: collectionView.frame.height - 15)}
        let text = allCategories[indexPath.item].english.uppercased()
        let textWidth = UILabel.textWidth(font: UIFont.systemFont(ofSize: 12), text: text)
        return CGSize(width: textWidth + 30, height: collectionView.frame.height - 15)
    }
}
