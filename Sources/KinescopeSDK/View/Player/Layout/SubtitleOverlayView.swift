import UIKit

/// Captions drawn by the player from an external WebVTT or SubRip file.
///
/// The text size follows the player's size: a share of the player's shorter side (4.5 % inline,
/// 5.5 % in fullscreen) times the style's size percent, capped at 18 pt inline and 28 pt in fullscreen. A player
/// that grows or shrinks (a host's sheet dragged under it) scales its captions with it.
/// Inline, lines wrap at a width that follows the text size; in fullscreen they run across the screen.
final class SubtitleOverlayView: UIView {

    private enum Sizing {
        static let inlineFraction: CGFloat = 0.045
        static let fullscreenFraction: CGFloat = 0.055
        static let inlineCap: CGFloat = 18
        static let fullscreenCap: CGFloat = 28
        /// Before the player has a size.
        static let fallback: CGFloat = 15
        /// The caption's widest line at the reference size, and that size: the width grows and shrinks with the text.
        static let referenceWidth: CGFloat = 280
        static let referenceSize: CGFloat = 16
    }

    var onTap: (() -> Void)?

    private let label = PaddingLabel(insets: UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8))
    private var bottomConstraint: NSLayoutConstraint?
    private var widthConstraint: NSLayoutConstraint?
    private var fontSizePercent: CGFloat = 100

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(captionTapped))
        addGestureRecognizer(tap)
        label.font = .systemFont(ofSize: 16)
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        label.layer.cornerRadius = 2
        label.layer.masksToBounds = true
        label.isHidden = true
        addSubview(label)
        label.translatesAutoresizingMaskIntoConstraints = false
        let bottom = label.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -16)
        bottomConstraint = bottom
        let width = label.widthAnchor.constraint(lessThanOrEqualToConstant: Sizing.referenceWidth)
        widthConstraint = width
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            bottom,
            label.leadingAnchor.constraint(greaterThanOrEqualTo: safeAreaLayoutGuide.leadingAnchor, constant: 12),
            label.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -12),
            width
        ])
    }

    override func layoutSubviews() {
        updateTextSize()
        super.layoutSubviews()
    }

    /// Recomputed on every change of the player's size.
    private func updateTextSize() {
        let shorter = min(bounds.width, bounds.height)
        let percent = fontSizePercent / 100
        let size: CGFloat
        let fullscreen = isInFullscreen
        if shorter > 1 {
            let fraction = fullscreen ? Sizing.fullscreenFraction : Sizing.inlineFraction
            let cap = fullscreen ? Sizing.fullscreenCap : Sizing.inlineCap
            size = min(shorter * fraction * percent, cap)
        } else {
            size = Sizing.fallback * percent
        }
        if abs(label.font.pointSize - size) > 0.05 {
            label.font = .systemFont(ofSize: size)
        }
        widthConstraint?.isActive = !fullscreen
        widthConstraint?.constant = Sizing.referenceWidth * size / Sizing.referenceSize
    }

    /// The player is on the fullscreen controller.
    private var isInFullscreen: Bool {
        var responder = next
        while let current = responder {
            if current is KinescopeFullscreenViewController {
                return true
            }
            responder = current.next
        }
        return false
    }

    /// `inset` is the distance from the safe-area bottom. Larger while the seek bar is on screen.
    func setBottomInset(_ inset: CGFloat, animated: Bool) {
        let constant = -inset
        guard let bottomConstraint, abs(bottomConstraint.constant - constant) > 0.5 else {
            return
        }
        bottomConstraint.constant = constant
        let updates = { self.layoutIfNeeded() }
        guard animated else {
            updates()
            return
        }
        UIView.animate(withDuration: 0.2, animations: updates)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let labelPoint = convert(point, to: label)
        guard !label.isHidden, label.bounds.contains(labelPoint) else {
            return nil
        }
        return self
    }

    @objc
    func captionTapped() {
        onTap?()
    }

    func set(text: String?) {
        let value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        label.text = value
        label.isHidden = value.isEmpty
    }

    func apply(_ style: SubtitleStyle) {
        label.textColor = style.fontColor
        fontSizePercent = CGFloat(style.fontSizePercent)
        updateTextSize()
        let alpha = CGFloat(style.backgroundOpacityPercent) / 100
        label.backgroundColor = style.backgroundColor.withAlphaComponent(alpha)
    }

}
