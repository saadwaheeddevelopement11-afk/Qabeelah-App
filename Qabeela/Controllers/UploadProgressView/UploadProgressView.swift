//
//  UploadProgressView.swift
//  Qabeela
//
//  Created by macbook pro on 23/12/2024.
//

import UIKit

class UploadProgressView: UIView {
    let thumbnailImageView = UIImageView()
    let titleLabel = UILabel()
    let progressView = UIProgressView(progressViewStyle: .default)
    let percentageLabel = UILabel()
    let successImageView = UIImageView(image: UIImage(systemName: "checkmark"))

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    private func setupView() {
        backgroundColor = .white
        layer.cornerRadius = 10
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.2
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 4

        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.clipsToBounds = true
        addSubview(thumbnailImageView)

        titleLabel.font = .systemFont(ofSize: 16, weight: .bold)
        titleLabel.textColor = .black
        addSubview(titleLabel)

        progressView.progress = 0.0
        progressView.tintColor = .systemBlue
        addSubview(progressView)

        percentageLabel.font = .systemFont(ofSize: 14)
        percentageLabel.textColor = .darkGray
        addSubview(percentageLabel)

        successImageView.tintColor = .systemGreen
        successImageView.isHidden = true
        addSubview(successImageView)

        // Layout the subviews
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        progressView.translatesAutoresizingMaskIntoConstraints = false
        percentageLabel.translatesAutoresizingMaskIntoConstraints = false
        successImageView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            thumbnailImageView.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            thumbnailImageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            thumbnailImageView.widthAnchor.constraint(equalToConstant: 60),
            thumbnailImageView.heightAnchor.constraint(equalToConstant: 60),

            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),

            progressView.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            progressView.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 16),
            progressView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),

            percentageLabel.topAnchor.constraint(equalTo: progressView.bottomAnchor, constant: 8),
            percentageLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),

            successImageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            successImageView.centerYAnchor.constraint(equalTo: centerYAnchor),
            successImageView.widthAnchor.constraint(equalToConstant: 40),
            successImageView.heightAnchor.constraint(equalToConstant: 40)
        ])
    }

    func updateProgress(_ progress: Float) {
        progressView.progress = progress
        percentageLabel.text = "Uploaded: \(Int(progress * 100))%"
    }

    func showSuccess() {
        successImageView.isHidden = false
        progressView.isHidden = true
        percentageLabel.isHidden = true
    }
}
