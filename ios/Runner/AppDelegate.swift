import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  let engine = FlutterEngine(name: "imdaesomun")

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    engine.run()
    GeneratedPluginRegistrant.register(with: engine)

    let envChannel = FlutterMethodChannel(
      name: "com.jmj.imdaesomun/environment",
      binaryMessenger: engine.binaryMessenger
    )
    envChannel.setMethodCallHandler { call, result in
      if call.method == "getEnvironment" {
        result(Bundle.main.object(forInfoDictionaryKey: "Bundle env") as? String ?? "prod")
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene,
          let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }

    let window = UIWindow(windowScene: windowScene)
    window.rootViewController = FlutterViewController(
      engine: appDelegate.engine, nibName: nil, bundle: nil
    )
    self.window = window
    // Flutter 3.32 and legacy plugins still look up the app delegate's window.
    appDelegate.window = window
    window.makeKeyAndVisible()
  }

  func sceneDidDisconnect(_ scene: UIScene) {
    guard let appDelegate = UIApplication.shared.delegate as? AppDelegate,
          appDelegate.window === window else { return }
    appDelegate.engine.viewController = nil
    appDelegate.window = nil
    window = nil
  }
}
