import FirebaseAuth
import FirebaseCore
import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  // TAG-402: when a phone number is confirmed, Firebase may show a check in the
  // browser and come back with a link. The firebase_auth plugin gives that link
  // to the default app only, but a new number is confirmed on a second app
  // (kNewPhoneAppName in marketing_account.dart), which then waited for ever on
  // a white page. So every app is asked first. Links that are not Firebase's,
  // such as a rep's campaign link, go on to Flutter as before.
  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    let others = URLContexts.filter { !isForFirebaseAuth($0.url) }
    if !others.isEmpty {
      super.scene(scene, openURLContexts: others)
    }
  }

  private func isForFirebaseAuth(_ url: URL) -> Bool {
    let apps = FirebaseApp.allApps ?? [:]
    return apps.values.contains { Auth.auth(app: $0).canHandle(url) }
  }
}
