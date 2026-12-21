import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  private var terminationPending = false

  // Cmd+Q 和菜单退出不经过关窗监听。
  override func applicationShouldTerminate(
    _ sender: NSApplication
  ) -> NSApplication.TerminateReply {
    if terminationPending { return .terminateLater }
    guard
      let window = NSApp.windows.first(where: {
        $0.contentViewController is FlutterViewController
      }),
      let controller = window.contentViewController as? FlutterViewController
    else {
      return .terminateNow
    }
    terminationPending = true
    var replied = false
    func replyTerminateOnce(_ allow: Bool) {
      if replied { return }
      replied = true
      self.terminationPending = false
      NSApp.reply(toApplicationShouldTerminate: allow)
    }
    let channel = FlutterMethodChannel(
      name: "inkframe/lifecycle",
      binaryMessenger: controller.engine.binaryMessenger)
    func confirm() {
      channel.invokeMethod("confirmTerminate", arguments: nil) { answer in
        if (answer as? Bool) == false {
          replyTerminateOnce(false)
          return
        }
        // 只给回收计时，用户确认不设时限。
        DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) {
          replyTerminateOnce(true)
        }
        channel.invokeMethod("requestTerminate", arguments: nil) { result in
          if let error = result as? FlutterError {
            NSLog("[InkFrame] AppTeardown failed: \(error.code) \(error.message ?? "")")
          } else if let r = result as? NSObject, r == FlutterMethodNotImplemented {
            NSLog("[InkFrame] AppTeardown handler not registered; terminating without teardown")
          }
          replyTerminateOnce(true)
        }
      }
    }
    // Dart 无应答时照常退出，有应答才不设时限地等用户。
    var responsive = false
    channel.invokeMethod("ping", arguments: nil) { _ in
      responsive = true
      if !replied { confirm() }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 15.0) {
      if !responsive { replyTerminateOnce(true) }
    }
    return .terminateLater
  }
}
