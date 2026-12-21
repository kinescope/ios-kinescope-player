//
//  KinescopeFullscreenViewController.swift
//  KinescopeSDK
//
//  Created by Никита Коробейников on 02.04.2021.
//
// swiftlint:disable implicitly_unwrapped_optional

import AVFoundation
import UIKit

final public class KinescopeFullscreenViewController: UIViewController {

    // MARK: - Private properties

    private weak var playerView: KinescopePlayerView?

    private var player: KinescopePlayer!

    private let config: KinescopeFullscreenConfiguration
    private let playerViewConfig: KinescopePlayerViewConfiguration
    weak var returnAnchor: UIView?
    /// The player view to move onto this controller as it appears (``InstantPresentation``).
    var pendingAdoption: KinescopePlayerView?
    /// Where the player stood on the page, in window coordinates, when fullscreen took it; the way back after a turn
    /// glides there.
    var returnFrameInWindow: CGRect?
    /// Where the inline player view lived. Fullscreen moves that same view, so the
    /// AVPlayerLayer is not recreated. A new layer keeps the audio and drops the picture.
    private var playerSlot: PlayerSlot?
    private var hostConstraints: [NSLayoutConstraint] = []
    /// The inline outlet is weak. Hold the view while it is between hierarchies.
    private var hostedPlayerView: KinescopePlayerView?
    /// Same orientation as the inline player. A different orientation uses the system rotation.
    var scalesFromSource = false
    /// While exiting a rotated fullscreen, report the inline orientation so the window
    /// turns upright before the video leaves the screen.
    var dismissOrientationMask: UIInterfaceOrientationMask?
    var pendingDismissActive = false
    var onRotationEnded: (() -> Void)?
    private var handTurnInPending = false
    private var keepsPortraitForHandTurn = false
    private var onHandTurnLanded: (() -> Void)?
    var handTurnOutAngle: CGFloat?
    var isRotationDriven = false
    /// Opened because the phone turned while the page stays upright: the turn animation runs as for the button.
    var turnsWithPhone = false

    // MARK: - Init

    public init(player: KinescopePlayer, 
                config: KinescopeFullscreenConfiguration,
                playerViewConfig: KinescopePlayerViewConfiguration) {
        self.player = player
        self.config = config
        self.playerViewConfig = playerViewConfig
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Orientation style

    public override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        if keepsPortraitForHandTurn {
            // Turned by the phone, the phone is already landscape: allowing landscape here would let
            // the system turn the window in the middle of the animation.
            return turnsWithPhone ? .portrait : config.orientationMask.union(.portrait)
        }
        return dismissOrientationMask ?? config.orientationMask
    }

    public override var preferredInterfaceOrientationForPresentation: UIInterfaceOrientation {
        config.orientation
    }

    public override var prefersHomeIndicatorAutoHidden: Bool {
        return true
    }

    public override var prefersStatusBarHidden: Bool {
        return true
    }

    public override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation {
        .fade
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        setNeedsStatusBarAppearanceUpdate()
        // Ask for the hidden home indicator before the first frame: asked later, the white bar
        // showed for a moment as fullscreen opened.
        setNeedsUpdateOfHomeIndicatorAutoHidden()
        setNeedsUpdateOfScreenEdgesDeferringSystemGestures()
    }

    /// The bottom edge belongs to the video: a first swipe there shows the home indicator
    /// instead of leaving the app, as in system video players.
    public override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge {
        .bottom
    }

    public override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        // Rotation brings the navigation bar back. Keep the top band off until fullscreen is gone.
        hidePresenterChrome()
        // Keep the pause card and the seek bar off while the video is turning.
        playerView?.holdsControlReveal = true
        playerView?.dismissTransientChrome()
        // Leaving without animation: the turn back upright is instant too. Turned on again when the turn ends.
        let turnsInHand = handTurnInPending || (pendingDismissActive && handTurnOutAngle != nil)
        let turnsInstantly = turnsInHand || (pendingDismissActive && !playerViewConfig.animatesFullscreen)
        if turnsInstantly {
            UIView.setAnimationsEnabled(false)
        }
        coordinator.animate(alongsideTransition: { _ in
            self.hidePresenterChrome()
            guard turnsInHand, let moved = self.hostedPlayerView ?? self.playerView else {
                return
            }
            let bounds = CGRect(origin: .zero, size: size)
            if self.handTurnInPending {
                moved.transform = .identity
                moved.bounds = bounds
                moved.center = CGPoint(x: bounds.midX, y: bounds.midY)
            } else if let angle = self.handTurnOutAngle {
                self.unpinPlayer()
                moved.transform = .identity
                moved.bounds = CGRect(x: 0, y: 0, width: bounds.height, height: bounds.width)
                moved.center = CGPoint(x: bounds.midX, y: bounds.midY)
                moved.transform = CGAffineTransform(rotationAngle: angle)
            }
            moved.layoutIfNeeded()
        }, completion: { [weak self] context in
            if turnsInstantly {
                UIView.setAnimationsEnabled(true)
            }
            guard let self else {
                return
            }
            if self.handTurnInPending {
                self.handTurnInPending = false
                self.pinPlayer()
                let landed = self.onHandTurnLanded
                self.onHandTurnLanded = nil
                landed?()
            }
            if context.isCancelled {
                self.playerView?.holdsControlReveal = false
                self.playerView?.revealControls(autoHide: (self.player as? KinescopeVideoPlayer)?.isPlaying ?? false)
                return
            }
            let end = self.onRotationEnded
            self.onRotationEnded = nil
            if self.pendingDismissActive {
                end?()
                return
            }
            self.playerView?.holdsControlReveal = false
            end?()
        })
    }

    public override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard view.transform == .identity, let superview = view.superview else {
            return
        }
        if view.frame != superview.bounds {
            view.frame = superview.bounds
        }
    }

    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()

        setupInitialState()
    }

    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard let playerView else {
            return
        }
        if playerView.playerView.player == nil {
            player.attach(view: playerView)
        }
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        guard let playerView, playerView.isDescendant(of: view) else {
            return
        }
        player.detach(view: playerView)
    }
}

// MARK: - Present/dismiss helper

extension KinescopeFullscreenViewController {

    private static weak var presentedInstance: KinescopeFullscreenViewController?
    private static var orientationBeforePresentation: UIInterfaceOrientation?
    private static var hidNavigationBar = false
    private(set) static var isTransitioning = false
    static var rotationDriven = false
    /// Set by the player for the next presentation: the phone turned to landscape over a page that stays
    /// upright. The window turns to this side with the same animation as the fullscreen button.
    static var phoneTurnOrientation: UIInterfaceOrientation?

    /// The page in this window never turns to landscape (its top controller is portrait only),
    /// so turning the phone does not rotate the window by itself.
    static func pageStaysUpright(in window: UIWindow?) -> Bool {
        guard let top = topViewController(in: window) else {
            return false
        }
        return top.supportedInterfaceOrientations.isDisjoint(with: .landscape)
    }
    /// Black over the page while fullscreen comes up with a turn: the window can rotate before the fullscreen view is
    /// in it, and the page showed for a frame laid out in landscape (its sheet over the whole screen).
    private static var rotationCover: UIView?

    static var isPresented: Bool {
        presentedInstance?.presentingViewController != nil
    }

    static var canDismiss: Bool {
        presentedInstance?.presentingViewController != nil && !isTransitioning
    }

    @discardableResult
    static func dismiss(with done: @escaping () -> Void) -> Bool {
        guard let controller = presentedInstance,
              let presenting = controller.presentingViewController,
              !isTransitioning else {
            return false
        }
        isTransitioning = true
        // Captions are laid out for the screen, not the video: while the picture turns and shrinks they stood
        // apart from it, rewrapped and clipped. Hidden for the whole way back, shown once the player is on the page.
        let captions = (controller.hostedPlayerView ?? controller.playerView)?.subtitleOverlay
        hideCaptions(captions)
        let completion = {
            done()
            revealCaptions(captions)
        }
        let byRotation = rotationDriven
        rotationDriven = false
        let current = controller.view.window?.windowScene?.interfaceOrientation
        let target = orientationBeforePresentation ?? .portrait
        let needsRotate = current != nil && current != target && mask(for: target) != nil
        guard needsRotate, let targetMask = mask(for: target) else {
            let close = {
                controller.placePlayerBack()
                restoreNavigationBar(of: presenting)
                presenting.view.layoutIfNeeded()
                presenting.dismiss(animated: false) {
                    isTransitioning = false
                    presentedInstance = nil
                    restoreOrientation(of: presenting)
                    completion()
                }
            }
            guard controller.playerViewConfig.animatesFullscreen, !byRotation else {
                close()
                return true
            }
            restoreNavigationBar(of: presenting)
            presenting.view.layoutIfNeeded()
            controller.playerView?.dismissTransientChrome()
            controller.whenInlineFrameSettles { frame in
                controller.glideToReturnFrame(frame, then: close)
            }
            return true
        }

        // Turn the still-fullscreen video upright first. Dismissing before that
        // reveals the page and its top bar sideways, then rotates them.
        controller.pendingDismissActive = true
        controller.dismissOrientationMask = targetMask
        // Turned by the system, the picture landed upright in the middle of the screen and then floated up to the
        // page. Held as it is while the window turns, it turns, shrinks and moves to its place in one motion:
        // the way it came in, backwards. Also when the phone is already upright or was turned back.
        if controller.playerViewConfig.animatesFullscreen, controller.returnFrameInWindow != nil {
            controller.handTurnOutAngle = turnAngle(for: current)
        }
        controller.playerView?.holdsControlReveal = true
        controller.playerView?.dismissTransientChrome()
        controller.onRotationEnded = {
            finishDismiss(controller, presenting: presenting, completion: completion)
        }
        let turnsAtOnce = controller.handTurnOutAngle != nil || !controller.playerViewConfig.animatesFullscreen
        if turnsAtOnce {
            UIView.setAnimationsEnabled(false)
        }
        requestOrientation(targetMask, for: controller)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if turnsAtOnce {
                UIView.setAnimationsEnabled(true)
            }
            finishDismiss(controller, presenting: presenting, completion: completion)
        }
        return true
    }

    /// Removes fullscreen only once the window matches the inline orientation.
    private static func finishDismiss(_ controller: KinescopeFullscreenViewController,
                                      presenting: UIViewController,
                                      completion: @escaping () -> Void) {
        guard controller.pendingDismissActive else {
            return
        }
        controller.pendingDismissActive = false
        controller.onRotationEnded = nil
        presenting.navigationController?.setNavigationBarHidden(true, animated: false)
        let current = controller.view.window?.windowScene?.interfaceOrientation
        let target = orientationBeforePresentation ?? .portrait
        let upright = current == target || current == nil

        let close = {
            controller.placePlayerBack()
            presenting.dismiss(animated: false) {
                isTransitioning = false
                presentedInstance = nil
                if upright {
                    orientationBeforePresentation = nil
                } else {
                    restoreOrientation(of: presenting)
                }
                restoreNavigationBar(of: presenting)
                presenting.navigationController?.view.layoutIfNeeded()
                presenting.view.layoutIfNeeded()
                completion()
            }
        }

        // Turned back upright, the video stands letterboxed over the whole screen; put straight back on the page it
        // jumped there, and the page flashed in above and below it. It glides to where it stood instead while the
        // page shows through around it.
        if upright, controller.playerViewConfig.animatesFullscreen {
            controller.whenInlineFrameSettles { frame in
                controller.glideToReturnFrame(frame, then: close)
            }
        } else {
            close()
        }
    }

    /// Moves the hosted player to its place on the page (``returnFrameInWindow``), fading this controller's background
    /// so the page (in the window under an over-full-screen presentation) shows around it, then runs `completion`.
    func glideToReturnFrame(_ returnFrame: CGRect?, then completion: @escaping () -> Void) {
        // Only into a place on screen: a place outside the window (the page laid out differently meanwhile) would
        // send the video off the screen before the page shows it where it really is.
        guard let moved = hostedPlayerView ?? playerView, let frame = returnFrame, let window = view.window,
              frame.width > 1, frame.height > 1, window.bounds.insetBy(dx: -1, dy: -1).contains(frame) else {
            completion()
            return
        }
        let target = view.convert(frame, from: window)
        if moved.transform != .identity {
            let background = view.backgroundColor
            let scale = videoScale(from: moved.bounds.size, into: target.size, of: moved)
            UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut]) {
                moved.center = CGPoint(x: target.midX, y: target.midY)
                moved.transform = CGAffineTransform(scaleX: scale, y: scale)
                self.view.backgroundColor = background?.withAlphaComponent(0)
            } completion: { _ in
                UIView.performWithoutAnimation {
                    moved.transform = .identity
                    moved.frame = target
                    moved.layoutIfNeeded()
                }
                completion()
            }
            return
        }
        if !moved.translatesAutoresizingMaskIntoConstraints {
            NSLayoutConstraint.deactivate(hostConstraints)
            moved.translatesAutoresizingMaskIntoConstraints = true
            moved.autoresizingMask = []
            moved.frame = view.bounds
        }
        let background = view.backgroundColor
        UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut, .beginFromCurrentState]) {
            moved.frame = target
            moved.layoutIfNeeded()
            self.view.backgroundColor = background?.withAlphaComponent(0)
        } completion: { _ in
            // The background stays clear: the dismiss can leave this view on screen for one more frame, and a black
            // put back here showed as a full black frame between the glide and the page.
            completion()
        }
    }

    static func hideCaptions(_ captions: UIView?) {
        captions?.layer.removeAllAnimations()
        captions?.alpha = 0
    }

    static func revealCaptions(_ captions: UIView?) {
        UIView.animate(withDuration: 0.2, delay: 0.05) {
            captions?.alpha = 1
        }
    }

    static func turnAngle(for orientation: UIInterfaceOrientation?) -> CGFloat? {
        switch orientation {
        case .landscapeRight:
            return .pi / 2
        case .landscapeLeft:
            return -.pi / 2
        default:
            return nil
        }
    }

    @discardableResult
    func unpinPlayer() -> KinescopePlayerView? {
        guard let moved = hostedPlayerView ?? playerView else {
            return nil
        }
        if !moved.translatesAutoresizingMaskIntoConstraints {
            NSLayoutConstraint.deactivate(hostConstraints)
            moved.translatesAutoresizingMaskIntoConstraints = true
            moved.autoresizingMask = []
        }
        return moved
    }

    func pinPlayer() {
        guard let moved = hostedPlayerView ?? playerView, moved.translatesAutoresizingMaskIntoConstraints else {
            return
        }
        moved.transform = .identity
        moved.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate(hostConstraints)
        view.layoutIfNeeded()
    }

    func videoScale(from size: CGSize, into target: CGSize, of player: KinescopePlayerView) -> CGFloat {
        guard size.width > 1, size.height > 1 else {
            return 1
        }
        let video = player.playerView.player?.currentItem?.presentationSize ?? .zero
        guard video.width > 1, video.height > 1 else {
            return min(target.width / size.width, target.height / size.height)
        }
        let fit = { (box: CGSize) -> CGFloat in min(box.width / video.width, box.height / video.height) * video.width }
        return fit(target) / fit(size)
    }

    /// Before a turn into fullscreen: the player at its full landscape size, scaled down onto its place on the page.
    func prepareHandTurnIn() -> Bool {
        guard playerViewConfig.animatesFullscreen, !isRotationDriven,
              turnsWithPhone || !UIDevice.current.orientation.isLandscape,
              Self.turnAngle(for: config.orientation) != nil,
              let frame = returnFrameInWindow, frame.width > 1, frame.height > 1, let moved = unpinPlayer() else {
            return false
        }
        let screen = UIScreen.main.bounds.size
        let landscape = CGSize(width: max(screen.width, screen.height), height: min(screen.width, screen.height))
        moved.transform = .identity
        moved.bounds = CGRect(origin: .zero, size: landscape)
        moved.layoutIfNeeded()
        let scale = videoScale(from: landscape, into: frame.size, of: moved)
        moved.center = CGPoint(x: frame.midX, y: frame.midY)
        moved.transform = CGAffineTransform(scaleX: scale, y: scale)
        view.backgroundColor = view.backgroundColor?.withAlphaComponent(0)
        keepsPortraitForHandTurn = true
        return true
    }

    /// Turns and grows the player over the upright page, then switches the window to landscape at once:
    /// the picture is already where landscape puts it, so the switch does not show.
    func runHandTurnIn(then finish: @escaping () -> Void) {
        guard let moved = hostedPlayerView ?? playerView, let angle = Self.turnAngle(for: config.orientation) else {
            keepsPortraitForHandTurn = false
            pinPlayer()
            finish()
            return
        }
        // Laid out for the inline player, the captions rewrapped and stood off the turning picture: hidden while
        // it turns, shown once it fills the screen.
        let captions = moved.subtitleOverlay
        Self.hideCaptions(captions)
        let done = {
            finish()
            Self.revealCaptions(captions)
        }
        let background = config.backgroundColor
        UIView.animate(withDuration: 0.3, delay: 0, options: [.curveEaseInOut]) {
            moved.center = CGPoint(x: self.view.bounds.midX, y: self.view.bounds.midY)
            moved.transform = CGAffineTransform(rotationAngle: angle)
            self.view.backgroundColor = background
        } completion: { _ in
            self.handTurnInPending = true
            self.keepsPortraitForHandTurn = false
            self.onHandTurnLanded = done
            let target = Self.mask(for: self.config.orientation) ?? self.config.orientationMask
            UIView.setAnimationsEnabled(false)
            Self.requestOrientation(target, for: self)
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                guard let self, self.handTurnInPending else {
                    return
                }
                UIView.setAnimationsEnabled(true)
                self.handTurnInPending = false
                UIView.animate(withDuration: 0.25) {
                    moved.transform = .identity
                    moved.bounds = self.view.bounds
                    moved.center = CGPoint(x: self.view.bounds.midX, y: self.view.bounds.midY)
                } completion: { _ in
                    self.pinPlayer()
                    let landed = self.onHandTurnLanded
                    self.onHandTurnLanded = nil
                    landed?()
                }
            }
        }
    }

    /// The place on the page to glide back to, once it stops moving.
    ///
    /// UIKit lays the page out again as soon as the window turns upright, so there the first reading already holds.
    /// A host that draws the page itself (Flutter, React Native) moves the player's container a few frames later:
    /// gliding to the first reading landed on the old place, and the player jumped to the right one at the end.
    /// Waits until the place reads the same for a few frames in a row, at most about 0.4 s.
    func whenInlineFrameSettles(_ body: @escaping (CGRect?) -> Void) {
        let interval = 1.0 / 60
        let stableReadings = 4
        let maxReadings = 24
        var previous = inlineFrameInWindow()
        var stable = 0
        var readings = 0
        var step: (() -> Void)?
        step = { [weak self] in
            guard let self else {
                step = nil
                return
            }
            readings += 1
            let current = self.inlineFrameInWindow()
            stable = current == previous ? stable + 1 : 0
            previous = current
            if stable >= stableReadings || readings >= maxReadings {
                step = nil
                body(current)
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + interval) { step?() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + interval) { step?() }
    }

    func inlineFrameInWindow() -> CGRect? {
        if let slot = playerSlot, let superview = slot.superview, let window = view.window, superview.window === window {
            return superview.convert(slot.frame, to: window)
        }
        return returnFrameInWindow
    }

    func expandFromInlineFrame(then done: @escaping () -> Void) {
        guard playerViewConfig.animatesFullscreen, scalesFromSource, !isRotationDriven,
              let moved = hostedPlayerView ?? playerView, let frame = returnFrameInWindow, let window = view.window,
              frame.width > 1, frame.height > 1, window.bounds.insetBy(dx: -1, dy: -1).contains(frame) else {
            done()
            return
        }
        let captions = moved.subtitleOverlay
        Self.hideCaptions(captions)
        let completion = {
            done()
            Self.revealCaptions(captions)
        }
        NSLayoutConstraint.deactivate(hostConstraints)
        moved.translatesAutoresizingMaskIntoConstraints = true
        moved.autoresizingMask = []
        moved.frame = view.convert(frame, from: window)
        moved.layoutIfNeeded()
        let background = view.backgroundColor
        view.backgroundColor = background?.withAlphaComponent(0)
        UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseInOut]) {
            moved.frame = self.view.bounds
            moved.layoutIfNeeded()
            self.view.backgroundColor = background
        } completion: { _ in
            moved.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate(self.hostConstraints)
            self.view.layoutIfNeeded()
            completion()
        }
    }

    /// Puts the same player view back into the screen it was taken from.
    func placePlayerBack() {
        guard let moved = hostedPlayerView ?? playerView else {
            return
        }
        NSLayoutConstraint.deactivate(hostConstraints)
        hostConstraints = []
        moved.removeFromSuperview()
        let restored = playerSlot?.restore(moved) ?? false
        playerSlot = nil
        hostedPlayerView = nil
        if !restored {
            Self.lostInlineContainer = true
            Kinescope.shared.logger?.log(message: "Fullscreen closed, but the inline container of the player view is gone. "
                                            + "The view is out of the window until the app adds it again.",
                                         level: KinescopeLoggerLevel.player)
        }
    }

    static var lostInlineContainer = false

    static func present(player: KinescopePlayer,
                        video: KinescopeVideo,
                        from source: KinescopePlayerView,
                        with playerViewConfig: KinescopePlayerViewConfiguration,
                        and completion: @escaping () -> Void) {
        guard !isTransitioning, presentedInstance == nil else {
            return
        }
        isTransitioning = true
        let byRotation = rotationDriven
        rotationDriven = false
        let phoneTurn = phoneTurnOrientation
        phoneTurnOrientation = nil
        let open: (KinescopeFullscreenConfiguration) -> Void = { chosen in
            // Turned by the phone: land on the side the phone is turned to.
            var configuration = chosen
            if let phoneTurn, chosen.orientation.isLandscape {
                configuration = KinescopeFullscreenConfiguration(orientation: phoneTurn,
                                                                 orientationMask: chosen.orientationMask,
                                                                 backgroundColor: chosen.backgroundColor)
            }
            guard let presenting = topViewController(in: source.window) ?? ForegroundWindow.topViewController else {
                isTransitioning = false
                return
            }
            let playerVC = KinescopeFullscreenViewController(player: player,
                                                             config: configuration,
                                                             playerViewConfig: playerViewConfig)
            playerVC.loadViewIfNeeded()
            playerVC.returnAnchor = source
            playerVC.isRotationDriven = byRotation
            playerVC.turnsWithPhone = phoneTurn != nil
            playerVC.returnFrameInWindow = source.window.map { source.convert(source.bounds, to: $0) }
            let windowLandscape = presenting.view.window?.windowScene?.interfaceOrientation.isLandscape ?? false
            let targetLandscape = configuration.orientation.isLandscape
            playerVC.scalesFromSource = windowLandscape == targetLandscape
            playerVC.modalPresentationStyle = .overFullScreen
            playerVC.transitioningDelegate = playerVC
            playerVC.modalPresentationCapturesStatusBarAppearance = true
            presentedInstance = playerVC
            orientationBeforePresentation = presenting.view.window?.windowScene?.interfaceOrientation
            if let navigation = presenting.navigationController, !navigation.isNavigationBarHidden {
                navigation.setNavigationBarHidden(true, animated: false)
                hidNavigationBar = true
            }
            source.suppressControlReveal = true
            source.dismissTransientChrome()
            if !playerVC.scalesFromSource {
                source.holdsControlReveal = true
            }
            // Same orientation: the controls stay as they are. Hidden here and shown again on completion they blinked,
            // plainly when the inline player already filled the screen (a portrait video in a host's full-screen card).
            // The view moves onto the fullscreen controller in the same pass that puts the controller on screen
            // (``InstantPresentation``). Moved first and presented after, the page showed one frame without its
            // player, a blink plainly seen on a portrait video whose fullscreen looks like the page's player.
            // A turn (a landscape video from portrait) keeps the old order: the view moves first and the rotation
            // is asked for right after the presentation, which hides the moment; asked for later it changed the turn.
            playerVC.pendingAdoption = source
            var turnsByHand = false
            if !playerVC.scalesFromSource {
                playerVC.adoptPendingView()
                turnsByHand = playerVC.prepareHandTurnIn()
                if !turnsByHand {
                    coverPage(of: presenting)
                }
            }
            // `animated` only with the view still waiting: then ``InstantPresentation`` runs, without a movement.
            // With nothing to take over UIKit's default would run, the controller rising from the bottom.
            presenting.present(playerVC, animated: playerVC.pendingAdoption != nil) {
                playerVC.adoptPendingView()
                guard turnsByHand else {
                    isTransitioning = false
                    removeRotationCover()
                    completion()
                    return
                }
                playerVC.runHandTurnIn {
                    isTransitioning = false
                    completion()
                }
            }
            // The surface is already on the fullscreen view. Landscape only rotates after that,
            // so the player rectangle does not travel into the new orientation.
            if !playerVC.scalesFromSource, !turnsByHand {
                requestOrientation(configuration.orientationMask, for: playerVC)
            }
        }

        let item = source.playerView.player?.currentItem
        let size = item?.presentationSize ?? .zero
        let playsFile = (item?.asset as? AVURLAsset)?.url.isFileURL ?? false
        if size.width > 1, size.height > 1 {
            open(size.width > size.height ? .landscape : .portrait)
        } else if playsFile {
            // A saved video: reading the HLS master would wait on the network, offline until it times out,
            // and every tap is ignored while fullscreen is on its way.
            open(.landscape)
        } else {
            KinescopeFullscreenConfiguration.preferred(for: video, completion: open)
        }
    }

    private static func topViewController(in window: UIWindow?) -> UIViewController? {
        var top = window?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }

    private static func coverPage(of presenting: UIViewController) {
        removeRotationCover()
        let cover = UIView(frame: presenting.view.bounds)
        cover.backgroundColor = .black
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cover.isUserInteractionEnabled = false
        presenting.view.addSubview(cover)
        rotationCover = cover
        // Never left over the page: the presentation's completion removes it, this covers a presentation that never
        // completes. By then fullscreen is on screen and hides the page itself.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak cover] in
            guard let cover, cover === rotationCover else {
                return
            }
            removeRotationCover()
        }
    }

    private static func removeRotationCover() {
        rotationCover?.removeFromSuperview()
        rotationCover = nil
    }

    private static func restoreNavigationBar(of presenting: UIViewController) {
        guard hidNavigationBar else {
            return
        }
        hidNavigationBar = false
        presenting.navigationController?.setNavigationBarHidden(false, animated: false)
    }

    /// Since iOS 16 system doesn't rotate interface back after dismissing
    /// controller with different supported orientations, so ask it explicitly.
    private static func restoreOrientation(of presenting: UIViewController) {
        let supported = presenting.navigationController?.supportedInterfaceOrientations
            ?? presenting.supportedInterfaceOrientations
        let previous = orientationBeforePresentation.flatMap { mask(for: $0) }
        orientationBeforePresentation = nil

        let target: UIInterfaceOrientationMask
        if let previous, supported.contains(previous) {
            target = previous
        } else if supported.contains(.portrait) {
            target = .portrait
        } else {
            target = supported
        }
        requestOrientation(target, for: presenting)
    }

    private static func mask(for orientation: UIInterfaceOrientation) -> UIInterfaceOrientationMask? {
        switch orientation {
        case .portrait:
            return .portrait
        case .portraitUpsideDown:
            return .portraitUpsideDown
        case .landscapeLeft:
            return .landscapeLeft
        case .landscapeRight:
            return .landscapeRight
        default:
            return nil
        }
    }

    private static func requestOrientation(_ mask: UIInterfaceOrientationMask, for controller: UIViewController) {
        guard #available(iOS 16.0, *) else {
            UIViewController.attemptRotationToDeviceOrientation()
            return
        }
        controller.setNeedsUpdateOfSupportedInterfaceOrientations()
        controller.navigationController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        controller.view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { error in
            Kinescope.shared.logger?.log(error: error, level: KinescopeLoggerLevel.player)
        }
    }
}

// MARK: - Transition

extension KinescopeFullscreenViewController: UIViewControllerTransitioningDelegate {

    public func animationController(forPresented presented: UIViewController,
                                    presenting: UIViewController,
                                    source: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        guard pendingAdoption != nil else {
            return nil
        }
        return InstantPresentation(prepare: { [weak self] in
            self?.adoptPendingView()
        }, animate: { [weak self] done in
            guard let self else {
                done()
                return
            }
            self.expandFromInlineFrame(then: done)
        })
    }

    public func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        nil
    }

}

// MARK: - Private

private extension KinescopeFullscreenViewController {

    func hidePresenterChrome() {
        presentingViewController?.navigationController?.setNavigationBarHidden(true, animated: false)
        setNeedsStatusBarAppearanceUpdate()
        setNeedsUpdateOfHomeIndicatorAutoHidden()
    }

    func setupInitialState() {
        view.backgroundColor = config.backgroundColor
        view.insetsLayoutMarginsFromSafeArea = false
    }

    /// Takes the view waiting for the presentation, if it has not been taken yet.
    func adoptPendingView() {
        guard let source = pendingAdoption else {
            return
        }
        pendingAdoption = nil
        adopt(source)
    }

    func adopt(_ source: KinescopePlayerView) {
        playerSlot = PlayerSlot.capture(source)
        hostedPlayerView = source
        source.removeFromSuperview()
        view.addSubview(source)
        source.translatesAutoresizingMaskIntoConstraints = false
        let pinned = [
            source.topAnchor.constraint(equalTo: view.topAnchor),
            source.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            source.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            source.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ]
        hostConstraints = pinned
        NSLayoutConstraint.activate(pinned)
        playerView = source
        view.layoutIfNeeded()
    }

}

/// Inline position of the player view, so fullscreen can give it back unchanged.
private struct PlayerSlot {
    weak var superview: UIView?
    let constraints: [NSLayoutConstraint]
    let sizeConstraints: [NSLayoutConstraint]
    let index: Int
    let translates: Bool
    let autoresizing: UIView.AutoresizingMask
    let frame: CGRect

    static func capture(_ view: UIView) -> PlayerSlot {
        let superview = view.superview
        let external = superview?.constraints.filter { constraint in
            constraint.firstItem as AnyObject === view || constraint.secondItem as AnyObject === view
        } ?? []
        let size = view.constraints.filter { constraint in
            constraint.secondItem == nil
                && (constraint.firstAttribute == .height || constraint.firstAttribute == .width)
        }
        NSLayoutConstraint.deactivate(external + size)
        let index = superview?.subviews.firstIndex(of: view) ?? 0
        return PlayerSlot(superview: superview,
                          constraints: external,
                          sizeConstraints: size,
                          index: index,
                          translates: view.translatesAutoresizingMaskIntoConstraints,
                          autoresizing: view.autoresizingMask,
                          frame: view.frame)
    }

    @discardableResult
    func restore(_ view: UIView) -> Bool {
        guard let superview else {
            return false
        }
        view.translatesAutoresizingMaskIntoConstraints = translates
        view.autoresizingMask = autoresizing
        superview.insertSubview(view, at: min(index, superview.subviews.count))
        if translates {
            view.frame = frame
        } else {
            NSLayoutConstraint.activate(constraints + sizeConstraints)
        }
        superview.layoutIfNeeded()
        return true
    }
}

/// Presentation without an animation in which the player view moves onto the fullscreen controller in the same pass
/// as the controller's view goes on screen, so no frame shows the page without its player.
private final class InstantPresentation: NSObject, UIViewControllerAnimatedTransitioning {

    private let prepare: () -> Void
    private let animate: (@escaping () -> Void) -> Void

    init(prepare: @escaping () -> Void, animate: @escaping (@escaping () -> Void) -> Void) {
        self.prepare = prepare
        self.animate = animate
    }

    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval {
        0.25
    }

    func animateTransition(using transitionContext: UIViewControllerContextTransitioning) {
        let presented = transitionContext.viewController(forKey: .to)
        guard let presented, let presentedView = transitionContext.view(forKey: .to) ?? presented.view else {
            prepare()
            transitionContext.completeTransition(true)
            return
        }
        presentedView.frame = transitionContext.finalFrame(for: presented)
        transitionContext.containerView.addSubview(presentedView)
        UIView.performWithoutAnimation {
            prepare()
            presentedView.layoutIfNeeded()
        }
        animate {
            transitionContext.completeTransition(!transitionContext.transitionWasCancelled)
        }
    }
}
