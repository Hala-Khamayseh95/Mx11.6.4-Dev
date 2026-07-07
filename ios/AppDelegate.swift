import MendixNative
// BEGIN SECURITY ADDITION (Anti-Debugging Imports)
// Reason: Required for sysctl debugger detection
import Darwin
import MachO
// END SECURITY ADDITION
// BEGIN SECURITY ADDITION (SSL Pinning Imports)
// Reason: Required for SSL Public Key Pinning using TrustKit
import TrustKit
// END SECURITY ADDITION
@UIApplicationMain
class AppDelegate: ReactAppProvider {
  
  var shouldOpenInLastApp = false
  var hasHandledLaunchAppWithOptions = false
  
  // BEGIN SECURITY ADDITION (Debugger Detection Function)
// Reason: Detects debugger using P_TRACED sysctl flag
private func isDebuggerAttached() -> Bool {
    var info = kinfo_proc()
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    
    var size = MemoryLayout<kinfo_proc>.stride

    let result = sysctl(&mib, 4, &info, &size, nil, 0)

    if result != 0 {
        return false
    }

    let isTraced = (info.kp_proc.p_flag & P_TRACED) != 0
    return isTraced
}
// END SECURITY ADDITION
  override func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    
         // BEGIN SECURITY CHECK (Anti-Debugging Guard)
        // Reason: Prevent runtime inspection in production builds
        #ifndef DEBUG
        if isDebuggerAttached() {
            exit(0)
        }
        // END SECURITY CHECK (Fail fast if debugger detected)
        #endif
            // START: SSL Public Key Pinning Configuration
    // Reason: Enforces SSL Public Key Pinning to prevent MITM attacks
    TrustKit.initSharedInstance(withConfiguration: [

        kTSKSwizzleNetworkDelegates: true,

        kTSKPinnedDomains: [
            "mbamendixproxy-uat.albarakaonline.co.za": [
                kTSKIncludeSubdomains: true,
                kTSKEnforcePinning: true,

                kTSKPublicKeyHashes: [
                    // Primary Pin
                    "msIjDIBm+fr9CJoFB9IP4/su/DCNuXFUaiGhdx62xAs=",
                    // BACKUP_PIN_HASH"
                    "yDu9og255NN5GEf+Bwa9rTrqFQ0EydZ0r1FCh9TdAW4="
                ]
            ]
        ]
    ])
    // END: SSL Public Key Pinning Configuration
    SessionCookieStore.restore() // iOS does not persist session cookies across app restarts, this helps persisting session cookies to match behaviour with Android
    MendixAppDelegate.application(application, didFinishLaunchingWithOptions: launchOptions)
    setupApp(application: application, launchOptions: launchOptions)
    changeRoot(to: UIViewController())
    
    guard let url = Bundle.main.object(forInfoDictionaryKey: "Runtime url") as? String, !url.isEmpty else {
      showUnrecoverableDialog(
        title: "The runtime URL is missing",
        message: "Missing the 'Runtime url' configuration within the Info.plist file. The app will close."
      )
      return false
    }
    
    if let bundleUrl = MendixAppDelegate.getJSBundleFile() {
      
      let runtimeUrl = AppUrl.forRuntime((url).replacingOccurrences(of: "\\", with: ""))
      
      let mendixApp = MendixApp(
        identifier: nil,
        bundleUrl: bundleUrl,
        runtimeUrl: runtimeUrl,
        warningsFilter: .none,
        isDeveloperApp: false,
        clearDataAtLaunch: false,
        splashScreenPresenter: SplashScreenPresenter(),
        reactLoading: nil,
        enableThreeFingerGestures: false
      )
      
      ReactNative.shared.setup(mendixApp, launchOptions: launchOptions)
      ReactNative.shared.start()
    } else {
      showUnrecoverableDialog(
        title: "No Mendix bundle found",
        message: "Missing the Mendix app bundle. Make sure that the index.ios.bundle file is available in ios/NativeTemplate/Bundle folder. If building locally consult the documentation on how to generate a bundle from your project."
      )
    }
    
    return true
  }
  
  override func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
    return MendixAppDelegate.application(app, openURL: url, options: options)
  }
  
  func getWarningFilterValue() -> WarningsFilter {
    return .none
  }
  
  override func applicationWillTerminate(_ application: UIApplication) {
    SessionCookieStore.persist() // iOS does not persist session cookies across app restarts, this helps persisting session cookies to match behaviour with Android
  }
  
  override func applicationDidEnterBackground(_ application: UIApplication) {
    SessionCookieStore.persist() // iOS does not persist session cookies across app restarts, this helps persisting session cookies to match behaviour with Android
  }
}
