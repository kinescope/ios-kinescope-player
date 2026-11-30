import UIKit
import KinescopeSDK
import AVFoundation

/// Demo settings. Nothing secret lives in the code: the dashboard token is typed in on the home screen
/// (Settings) and kept in `UserDefaults` on the device, or passed as `KINESCOPE_API_KEY` in the scheme
/// environment variables. The same goes for `KINESCOPE_PROJECT_ID` and `KINESCOPE_FOLDER_ID`.
enum KinescopeDemoConfig {

    private enum Key {
        static let apiKey = "kinescope.demo.apiKey"
        static let projectId = "kinescope.demo.projectId"
        static let folderId = "kinescope.demo.folderId"
    }

    /// Kinescope API token, `Authorization: Bearer`. Needed for the catalog (Playlist, Shorts, download list)
    /// and player templates. Playback of a public video does not need it.
    static var apiKey: String? {
        get { stored(Key.apiKey) ?? environment("KINESCOPE_API_KEY") }
        set { store(newValue, Key.apiKey) }
    }

    /// Catalog filter, `GET /v1/videos?project_id=`. `nil` loads every project of the token.
    static var projectId: String? {
        get { stored(Key.projectId) ?? environment("KINESCOPE_PROJECT_ID") }
        set { store(newValue, Key.projectId) }
    }

    /// Folder inside that project, `folder_id`. `nil` means any folder.
    static var folderId: String? {
        get { stored(Key.folderId) ?? environment("KINESCOPE_FOLDER_ID") }
        set { store(newValue, Key.folderId) }
    }

    static var hasAPIKey: Bool {
        apiKey != nil
    }

    /// Passes the token to the SDK. Called at launch and after the settings change.
    static func applyToSDK() {
        Kinescope.shared.setConfig(KinescopeConfig(apiKey: apiKey))
    }

    private static func stored(_ key: String) -> String? {
        clean(UserDefaults.standard.string(forKey: key))
    }

    private static func environment(_ name: String) -> String? {
        clean(ProcessInfo.processInfo.environment[name])
    }

    private static func store(_ value: String?, _ key: String) {
        if let value = clean(value) {
            UserDefaults.standard.set(value, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    private static func clean(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed?.isEmpty == false) ? trimmed : nil
    }
}

@UIApplicationMain
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        setupSDK()
        warmLaunchServices()
        return true
    }

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        guard let root = window?.rootViewController else {
            return .portrait
        }
        return topViewController(from: root).supportedInterfaceOrientations
    }

    private func topViewController(from controller: UIViewController) -> UIViewController {
        if let presented = controller.presentedViewController,
           !presented.isBeingDismissed,
           !(presented is UIAlertController) {
            return topViewController(from: presented)
        }
        if let navigation = controller as? UINavigationController, let visible = navigation.visibleViewController {
            return topViewController(from: visible)
        }
        if let tab = controller as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        return controller
    }
    
    private func setupSDK() {
        KinescopeDemoConfig.applyToSDK()
        Kinescope.shared.setAnalytics(delegate: self)
        // Every print goes through the debugger console on the calling thread, and the players log constantly.
        // Verbose output is opt-in: add KINESCOPE_VERBOSE=1 to the scheme's environment variables.
        Kinescope.shared.set(logger: KinescopeDefaultLogger(),
                             levels: Self.verbose ? KinescopeLoggerLevel.allCases : [.drm])
    }

    /// Audio session talks to the system audio process. It used to finish before this
    /// method returned, so the launch screen stayed up. The menu is usable before it completes.
    private func warmLaunchServices() {
        DispatchQueue.global(qos: .userInitiated).async {
            self.setupAudioSession()
        }
    }

    private func setupAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            if #available(iOS 11.0, *) {
                try audioSession.setCategory(
                    AVAudioSession.Category.playback,
                    mode: AVAudioSession.Mode.default,
                    policy: AVAudioSession.RouteSharingPolicy.longForm)
            } else {
                try audioSession.setCategory(.playback)
            }
        } catch {
            Kinescope.shared.logger?.log(error: error, level: KinescopeLoggerLevel.player)
        }
    }

}

extension AppDelegate {
    static let verbose = ProcessInfo.processInfo.environment["KINESCOPE_VERBOSE"] != nil
}

extension AppDelegate: KinescopeAnalyticsDelegate {

    func didSendAnalytics(event: String, with data: String) {
        guard Self.verbose else { return }
        debugPrint("Catched analytic event: \(event) with data \(data)")
    }

}
