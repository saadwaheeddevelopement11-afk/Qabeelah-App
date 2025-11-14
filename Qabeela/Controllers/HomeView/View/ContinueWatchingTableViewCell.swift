//
//  ContinueWatchingTableViewCell.swift
//  Qabeela
//
//  Created by macbook pro on 14/11/2025.
//

import UIKit

protocol ContinueWatchingTableViewCellDelegate: AnyObject {
    func continueWatchingCell(_ cell: ContinueWatchingTableViewCell, didSelect item: ContinueWatchingItem)
    func continueWatchingCellDidTapSeeAll(_ cell: ContinueWatchingTableViewCell)
}

final class ContinueWatchingTableViewCell: UITableViewCell {
    
    static let reuseIdentifier = "ContinueWatchingTableViewCell"
    
    weak var delegate: ContinueWatchingTableViewCellDelegate?
    
    private var items: [ContinueWatchingItem] = []
    
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Continue Watching"
        label.font = UIFont(name: "Roboto-Medium", size: 18) ?? UIFont.systemFont(ofSize: 18, weight: .semibold)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let seeAllButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("See All", for: .normal)
        button.titleLabel?.font = UIFont(name: "Roboto-Regular", size: 14) ?? UIFont.systemFont(ofSize: 14, weight: .regular)
        button.setTitleColor(UIColor(named: "PrimaryColor") ?? .systemRed, for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.backgroundColor = .clear
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        return collectionView
    }()
    
    private let emptyStateStack: UIStackView = {
        let imageView = UIImageView(image: UIImage(named: "empty_state_continue"))
        imageView.contentMode = .scaleAspectFit
        imageView.heightAnchor.constraint(equalToConstant: 60).isActive = true
        
        let label = UILabel()
        label.text = "Find something you like and we’ll save it here."
        label.font = UIFont(name: "Roboto-Regular", size: 13) ?? UIFont.systemFont(ofSize: 13, weight: .regular)
        label.textColor = UIColor.white.withAlphaComponent(0.7)
        label.textAlignment = .center
        label.numberOfLines = 2
        
        let stack = UIStackView(arrangedSubviews: [imageView, label])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.isHidden = true
        return stack
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configureUI()
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        items = []
        collectionView.reloadData()
        updateVisibility()
    }
    
    func configure(with items: [ContinueWatchingItem]) {
        self.items = items
        collectionView.reloadData()
        updateVisibility()
    }
    
    private func configureUI() {
        selectionStyle = .none
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        
        contentView.addSubview(titleLabel)
        contentView.addSubview(seeAllButton)
        contentView.addSubview(collectionView)
        contentView.addSubview(emptyStateStack)
        
        seeAllButton.addTarget(self, action: #selector(handleSeeAllTapped), for: .touchUpInside)
        
        collectionView.delegate = self
        collectionView.dataSource = self
        collectionView.register(ContinueWatchingCollectionViewCell.self, forCellWithReuseIdentifier: ContinueWatchingCollectionViewCell.reuseIdentifier)
        
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            
            seeAllButton.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            seeAllButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            
            collectionView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            collectionView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            collectionView.heightAnchor.constraint(equalToConstant: 204),
            
            emptyStateStack.centerXAnchor.constraint(equalTo: collectionView.centerXAnchor),
            emptyStateStack.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),
            emptyStateStack.widthAnchor.constraint(equalTo: collectionView.widthAnchor, multiplier: 0.65)
        ])
    }
    
    private func updateVisibility() {
        let hasItems = !items.isEmpty
        collectionView.isHidden = !hasItems
        seeAllButton.isHidden = !hasItems
        emptyStateStack.isHidden = hasItems
    }
    
    @objc private func handleSeeAllTapped() {
        delegate?.continueWatchingCellDidTapSeeAll(self)
    }
}

extension ContinueWatchingTableViewCell: UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return items.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: ContinueWatchingCollectionViewCell.reuseIdentifier, for: indexPath) as? ContinueWatchingCollectionViewCell else {
            return UICollectionViewCell()
        }
        cell.configure(with: items[indexPath.item])
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 200, height: 190)
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard indexPath.item < items.count else { return }
        delegate?.continueWatchingCell(self, didSelect: items[indexPath.item])
    }
}

