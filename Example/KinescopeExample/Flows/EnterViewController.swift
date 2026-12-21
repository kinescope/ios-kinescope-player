import AVFoundation
import Metal
import UIKit
import KinescopeSDK
import KinescopeShorts

final class EnterViewController: UIViewController {

    @IBOutlet weak var field: UITextField!
    @IBOutlet weak var uiSwitch: UISwitch!

    private enum Sample {
        static let custom = "b138bf19-72fc-474b-901b-00f323899598"
        static let drm = "eNWM8F6wbVTVa8fBeR66y6"
        static let subtitles = "4CCHqgs4MkL33akyL7jJtS"
        static let chapters = "mMLazQrkPgThuhB7kkzQ69"
    }

    private var pendingPlaylist: [KinescopePlaylistItem] = []
    /// Built while the menu is idle, so the first open does not assemble the screen mid-transition.
    private var preparedShorts: KinescopeShortsViewController?
    private var preparedPlaylist: PlaylistTestViewController?

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        .portrait
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Kinescope"  // back button text on pushed screens
        field.text = Sample.custom
        installCatalog()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        prefetchCatalog()
        PlaybackWarmup.start { [weak self] in
            self?.prepareDestinationScreens()
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard segue.identifier == "Player",
              let destination = segue.destination as? VideoViewController,
              let videoId = sender as? String else {
            return
        }
        destination.videoId = videoId
        destination.uiEnabled = true
        destination.demoPlaylist = pendingPlaylist
        destination.showsSubtitles = videoId == Sample.subtitles
        pendingPlaylist = []
    }

    @IBAction func didTapPlay(_ sender: Any) {
    }
    
}

private extension EnterViewController {

    struct DemoItem {
        let title: String
        let details: String
        let needsAPIKey: Bool
        /// Shows the API badge but still opens without a key (only part of the screen needs it).
        var opensWithoutKey = false
        let action: () -> Void
    }

    static let brand = UIColor(red: 0.20, green: 0.16, blue: 0.93, alpha: 1)

    func installCatalog() {
        view.subviews.forEach { $0.removeFromSuperview() }
        view.backgroundColor = .systemGroupedBackground
        navigationItem.titleView = makeTitleView()

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -16)
        ])

        stack.addArrangedSubview(makeTokenCard())
        stack.setCustomSpacing(24, after: stack.arrangedSubviews.last!)

        let sections: [(String, [DemoItem])] = [
            ("Playback", [
                DemoItem(title: "Playlist", details: "Videos from your account with a playlist panel",
                         needsAPIKey: true) { [weak self] in self?.openPlaylist() },
                DemoItem(title: "Shorts", details: "Vertical swipe feed",
                         needsAPIKey: true) { [weak self] in self?.showShortsNotice() },
                DemoItem(title: "Live", details: "Live stream by ID, including DRM-protected",
                         needsAPIKey: false) { [weak self] in self?.openLive() }
            ]),
            ("Player features", [
                DemoItem(title: "Subtitles", details: "Subtitle tracks and styling",
                         needsAPIKey: false) { [weak self] in self?.showPlayer(for: Sample.subtitles) },
                DemoItem(title: "Chapters", details: "Chapter markers on the timeline",
                         needsAPIKey: false) { [weak self] in self?.showPlayer(for: Sample.chapters) },
                DemoItem(title: "Custom Player", details: "Player templates: colors, controls, features",
                         needsAPIKey: true, opensWithoutKey: true) { [weak self] in self?.openCustomPlayer() }
            ]),
            ("Protected content", [
                DemoItem(title: "DRM", details: "FairPlay-protected video, physical device only",
                         needsAPIKey: false) { [weak self] in self?.showPlayer(for: Sample.drm) },
                DemoItem(title: "Saved videos", details: "Download videos, DRM included, and play them offline",
                         needsAPIKey: false) { [weak self] in self?.showDownloaded() }
            ])
        ]
        for (title, items) in sections {
            stack.addArrangedSubview(makeSectionTitle(title))
            items.forEach { stack.addArrangedSubview(makeRow(for: $0)) }
            stack.setCustomSpacing(24, after: stack.arrangedSubviews.last!)
        }

        let footer = UILabel()
        footer.text = "Kinescope iOS SDK \(Kinescope.sdkVersion)"
        footer.font = .systemFont(ofSize: 12)
        footer.textColor = .secondaryLabel
        footer.textAlignment = .center
        stack.addArrangedSubview(footer)
    }

    func makeTitleView() -> UIView {
        let logo = UIImageView(image: UIImage(named: "LaunchLogo"))
        logo.contentMode = .scaleAspectFit
        logo.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            logo.widthAnchor.constraint(equalToConstant: 22),
            logo.heightAnchor.constraint(equalToConstant: 22)
        ])
        let title = UILabel()
        title.text = "Kinescope SDK Demo"
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        let row = UIStackView(arrangedSubviews: [logo, title])
        row.spacing = 8
        row.alignment = .center
        return row
    }

    func makeCard() -> UIView {
        let card = UIView()
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 12
        card.layer.cornerCurve = .continuous
        return card
    }

    func makeTokenCard() -> UIView {
        let card = makeCard()

        let title = UILabel()
        title.font = .systemFont(ofSize: 16, weight: .medium)
        let details = UILabel()
        details.font = .systemFont(ofSize: 13)
        details.textColor = .secondaryLabel
        details.numberOfLines = 0
        if let key = KinescopeDemoConfig.apiKey {
            title.text = "API token: …\(key.suffix(4))"
            details.text = "Used by screens marked API"
        } else {
            title.text = "API token: not set"
            details.text = "Required for screens marked API"
        }
        let texts = UIStackView(arrangedSubviews: [title, details])
        texts.axis = .vertical
        texts.spacing = 2

        var configuration = UIButton.Configuration.filled()
        configuration.title = KinescopeDemoConfig.hasAPIKey ? "CHANGE" : "ENTER"
        configuration.baseBackgroundColor = Self.brand
        configuration.cornerStyle = .medium
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)
        configuration.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer {
            var attributes = $0
            attributes.font = .systemFont(ofSize: 14, weight: .semibold)
            return attributes
        }
        let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
            self?.presentSettings()
        })
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [texts, button])
        row.spacing = 12
        row.alignment = .center
        pin(row, into: card)
        return card
    }

    func makeSectionTitle(_ text: String) -> UIView {
        let label = UILabel()
        label.text = text.uppercased()
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = .secondaryLabel
        let wrapper = UIView()
        label.translatesAutoresizingMaskIntoConstraints = false
        wrapper.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: wrapper.topAnchor),
            label.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor, constant: -2),
            label.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor, constant: 4),
            label.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor)
        ])
        return wrapper
    }

    func makeRow(for item: DemoItem) -> UIView {
        let row = DemoRowControl()
        row.backgroundColor = .secondarySystemGroupedBackground
        row.layer.cornerRadius = 12
        row.layer.cornerCurve = .continuous

        let title = UILabel()
        title.text = item.title
        title.font = .systemFont(ofSize: 16, weight: .medium)
        let titleLine = UIStackView(arrangedSubviews: [title])
        titleLine.spacing = 6
        titleLine.alignment = .center
        if item.needsAPIKey {
            titleLine.addArrangedSubview(makeAPIBadge())
        }
        titleLine.addArrangedSubview(UIView())

        let details = UILabel()
        details.text = item.details
        details.font = .systemFont(ofSize: 13)
        details.textColor = .secondaryLabel
        details.numberOfLines = 0

        let texts = UIStackView(arrangedSubviews: [titleLine, details])
        texts.axis = .vertical
        texts.spacing = 3

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right",
                                                 withConfiguration: UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)))
        chevron.tintColor = .tertiaryLabel
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let content = UIStackView(arrangedSubviews: [texts, chevron])
        content.spacing = 12
        content.alignment = .center
        content.isUserInteractionEnabled = false
        pin(content, into: row)

        let locked = item.needsAPIKey && !item.opensWithoutKey && !KinescopeDemoConfig.hasAPIKey
        row.accessibilityLabel = item.title
        row.accessibilityHint = locked ? "Needs an API key" : item.details
        row.addAction(UIAction { [weak self] _ in
            if locked {
                self?.askForAPIKey()
            } else {
                item.action()
            }
        }, for: .touchUpInside)
        return row
    }

    func makeAPIBadge() -> UIView {
        let label = UILabel()
        label.text = "API"
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = Self.brand
        let badge = UIView()
        badge.backgroundColor = Self.brand.withAlphaComponent(0.12)
        badge.layer.cornerRadius = 4
        label.translatesAutoresizingMaskIntoConstraints = false
        badge.addSubview(label)
        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: badge.topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: badge.bottomAnchor, constant: -2),
            label.leadingAnchor.constraint(equalTo: badge.leadingAnchor, constant: 5),
            label.trailingAnchor.constraint(equalTo: badge.trailingAnchor, constant: -5)
        ])
        badge.setContentHuggingPriority(.required, for: .horizontal)
        return badge
    }

    func pin(_ content: UIView, into card: UIView) {
        content.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 14),
            content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -14),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14)
        ])
    }

    func askForAPIKey() {
        let alert = UIAlertController(title: "API key needed",
                                      message: "This screen loads videos from your account. Add a Kinescope API key first.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add API key", style: .default) { [weak self] _ in
            self?.presentSettings()
        })
        present(alert, animated: true)
    }

    /// The key is kept on this device only (`UserDefaults`), never in the code.
    func presentSettings() {
        let alert = UIAlertController(title: "API key",
                                      message: "Paste an API key from your Kinescope account. It is kept on this device only.",
                                      preferredStyle: .alert)
        alert.addTextField {
            $0.placeholder = "API key"
            $0.text = KinescopeDemoConfig.apiKey
            $0.autocorrectionType = .no
            $0.autocapitalizationType = .none
            $0.clearButtonMode = .whileEditing
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Clear", style: .destructive) { [weak self] _ in
            self?.saveSettings(apiKey: nil)
        })
        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self, weak alert] _ in
            self?.saveSettings(apiKey: alert?.textFields?.first?.text)
        })
        present(alert, animated: true)
    }

    /// Project and folder are not asked for in the app; set them in the scheme if needed.
    func saveSettings(apiKey: String?) {
        KinescopeDemoConfig.apiKey = apiKey
        // Drops a project or folder saved by an older build of the example; the scheme values still apply.
        KinescopeDemoConfig.projectId = nil
        KinescopeDemoConfig.folderId = nil
        KinescopeDemoConfig.applyToSDK()
        // Screens built for the old token or project would show the old catalog.
        preparedShorts = nil
        preparedPlaylist = nil
        installCatalog()
        prefetchCatalog()
        prepareDestinationScreens()
    }

    func prefetchCatalog() {
        guard KinescopeDemoConfig.hasAPIKey else {
            return
        }
        KinescopeApiHelper.videos(perPage: 100,
                                  projectId: KinescopeDemoConfig.projectId,
                                  folderId: KinescopeDemoConfig.folderId) { _ in }
    }

    func openCustomPlayer() {
        navigationController?.pushViewController(CustomPlayerViewController(videoId: Sample.custom), animated: true)
    }

    func openPlaylist() {
        let playlist = preparedPlaylist ?? PlaylistTestViewController()
        preparedPlaylist = nil
        navigationController?.pushViewController(playlist, animated: true)
    }

    func showDownloaded() {
        let list = DownloadedListViewController()
        let nav = UINavigationController(rootViewController: list)
        // Full screen, not a sheet: the sheet's swipe-down took over seek drags in the saved-video player.
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    func openLive() {
        navigationController?.pushViewController(LiveTestViewController(), animated: true)
    }

    func showShortsNotice() {
        let shorts = preparedShorts ?? KinescopeShortsViewController(projectId: KinescopeDemoConfig.projectId,
                                                                     folderId: KinescopeDemoConfig.folderId)
        preparedShorts = nil
        navigationController?.pushViewController(shorts, animated: true)
    }

    /// Assembles the two heavy screens before the tap. Playback still starts only once a screen is shown.
    func prepareDestinationScreens() {
        // Without a token both screens would only show a catalog error.
        guard KinescopeDemoConfig.hasAPIKey else {
            return
        }
        if preparedShorts == nil {
            let shorts = KinescopeShortsViewController(projectId: KinescopeDemoConfig.projectId,
                                                       folderId: KinescopeDemoConfig.folderId)
            shorts.prepareForOpen()
            preparedShorts = shorts
        }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.preparedPlaylist == nil else { return }
            let playlist = PlaylistTestViewController()
            playlist.prepareForOpen()
            self.preparedPlaylist = playlist
        }
    }

    func showPlayer(for videoId: String) {
        performSegue(withIdentifier: "Player", sender: videoId)
    }

}

/// A list row that dims while pressed, like a table cell.
private final class DemoRowControl: UIControl {
    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.15) {
                self.backgroundColor = self.isHighlighted ? .tertiarySystemGroupedBackground : .secondarySystemGroupedBackground
            }
        }
    }
}

/// The first launch after install pays for the media server, fonts and the first HLS open.
/// Doing that while the menu is idle makes the first shorts open feel like the next launch.
enum PlaybackWarmup {
    private static var started = false

    /// Keeps the media process up so the first real player does not start it.
    private static var idlePlayer: AVPlayer?

    /// `ready` runs on the main thread once the decoded art exists, so screens built next use it.
    static func start(ready: @escaping () -> Void = {}) {
        guard !started else {
            DispatchQueue.main.async(execute: ready)
            return
        }
        started = true
        DispatchQueue.main.async {
            idlePlayer = AVPlayer()
            let width = UIScreen.main.bounds.width
            // Playlist opens with the full control chrome at 211pt. Build that once while the menu is idle.
            warm(layout: .default, size: CGSize(width: width, height: 211))
            let shortsLayout = KinescopePlayerViewConfiguration.builder()
                .setGravity(.resizeAspect)
                .setOverlay(nil)
                .setControlPanel(nil)
                .setShadowOverlay(nil)
                .setPictureInPicture(false)
                .build()
            warm(layout: shortsLayout, size: CGSize(width: width, height: UIScreen.main.bounds.height))
        }
        DispatchQueue.global(qos: .utility).async {
            // The first image decode with scaling creates the Metal device. Create it here, off the main thread.
            _ = MTLCreateSystemDefaultDevice()
            DispatchQueue.main.async(execute: ready)
        }
    }

    private static func warm(layout: KinescopePlayerViewConfiguration, size: CGSize) {
        let view = KinescopePlayerView()
        view.frame = CGRect(origin: .zero, size: size)
        view.setLayout(with: layout)
        view.layoutIfNeeded()
    }
}
