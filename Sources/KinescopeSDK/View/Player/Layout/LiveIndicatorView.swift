//
//  LiveIndicatorView.swift
//  KinescopeSDK
//
//  Created by Nikita Korobeinikov on 01.03.2024.
//

import UIKit

protocol LiveIndicatorInput {

    /// `true` while playback sits on the live edge: a steady red dot. `false`: a grey dot.
    func set(synced: Bool)

    /// While the timeline is dragged the dot blinks red, unless the finger is on the live edge.
    func set(scrubbing: Bool, atLiveEdge: Bool)
}

final class LiveIndicatorView: UIView {
    
    // MARK: - Properties

    private let titleLabel = UILabel()
    private let circleView = UIView()
    private let config: KinescopeLiveIndicatorConfiguration
    private let stackView = UIStackView()
    private var isSynced = false
    private var isScrubbing = false
    private var scrubsAtLiveEdge = false

    // MARK: - Lifecycle

    init(config: KinescopeLiveIndicatorConfiguration) {
        self.config = config
        super.init(frame: .zero)
        self.setupInitialState()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - LiveIndicatorInput

extension LiveIndicatorView: LiveIndicatorInput {

    func set(synced: Bool) {
        isSynced = synced
        render()
    }

    func set(scrubbing: Bool, atLiveEdge: Bool) {
        guard scrubbing != isScrubbing || atLiveEdge != scrubsAtLiveEdge else {
            return
        }
        isScrubbing = scrubbing
        scrubsAtLiveEdge = atLiveEdge
        render()
    }

    /// Steady red on the live edge, steady grey behind it, blinking red while scrubbing behind it.
    private func render() {
        let pulses = isScrubbing && !scrubsAtLiveEdge
        let onEdge = isScrubbing ? scrubsAtLiveEdge : isSynced
        circleView.backgroundColor = (pulses || onEdge) ? config.onColor : config.offColor
        guard pulses else {
            circleView.layer.removeAnimation(forKey: "pulse")
            circleView.alpha = 1
            return
        }
        guard circleView.layer.animation(forKey: "pulse") == nil else {
            return
        }
        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 1
        pulse.toValue = 0
        pulse.duration = 0.8
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        circleView.layer.add(pulse, forKey: "pulse")
    }
}

// MARK: - Private

private extension LiveIndicatorView {
    func setupInitialState() {
        configureStackView()
        configureCircle()
        configureTitleLabel()
    }

    func configureStackView() {
        stackView.axis = .horizontal
        stackView.distribution = .fill
        stackView.alignment = .center
        stackView.spacing = 4.0
        addSubview(stackView)
        stretch(view: stackView)
    }

    func configureTitleLabel() {
        titleLabel.font = config.titleFont
        titleLabel.numberOfLines = 1
        titleLabel.textColor = config.titleColor
        titleLabel.text = L10n.Player.live
        stackView.addArrangedSubview(titleLabel)
    }

    func configureCircle() {
        circleView.layer.cornerRadius = config.circleRadius
        circleView.clipsToBounds = true
        circleView.backgroundColor = config.offColor
        circleView.squareSize(with: config.circleRadius * 2)
        stackView.addArrangedSubview(circleView)
    }
}
