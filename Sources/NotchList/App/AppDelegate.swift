import AppKit
import Carbon.HIToolbox

final class AppDelegate: NSObject, NSApplicationDelegate {
    static let toggleNotification = Notification.Name("local.notchlist.toggle")

    let controller = NotchController()
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        BackgroundCursor.enable()
        controller.start()

        hotKey = HotKey(keyCode: kVK_ANSI_N, modifiers: controlKey | optionKey) { [weak self] in
            self?.controller.toggle()
        }
        controller.hotKeyActive = hotKey?.isRegistered ?? false
        if !controller.hotKeyActive {
            NSLog("NotchList: could not register ⌃⌥N, another app may own it")
        }

        DistributedNotificationCenter.default().addObserver(
            forName: Self.toggleNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.controller.toggle() }
    }
}
