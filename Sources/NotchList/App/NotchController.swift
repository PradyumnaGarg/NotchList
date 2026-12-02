import AppKit
import Carbon.HIToolbox
import ServiceManagement
import SwiftUI

final class NotchController: ObservableObject {
    private enum Mode { case collapsed, peek, expanded }

    @Published private(set) var expanded = false
    @Published private(set) var hovering = false
    @Published private(set) var notchSize = CGSize(width: 190, height: 32)
    @Published private(set) var claudeSessions: [ClaudeSession] = []
    @Published private(set) var launchAtLogin = SMAppService.mainApp.status == .enabled
    @Published var editingID: UUID?
    @Published var hotKeyActive = false

    let store = Store()
    private var panel: NotchPanel!
    private var monitors: [Any] = []
    private var hoverTarget = false
    private var opening = false

    var collapsedSize: CGSize {
        CGSize(width: notchSize.width + Metrics.earRadius * 2, height: notchSize.height)
    }

    var peekSize: CGSize {
        CGSize(width: collapsedSize.width + Metrics.peekGrowth.width,
               height: collapsedSize.height + Metrics.peekGrowth.height)
    }

    func start() {
        panel = NotchPanel()
        let host = FirstMouseHostingView(rootView: NotchRootView(controller: self, store: store))
        host.sizingOptions = []
        host.safeAreaRegions = []
        panel.contentView = host

        layout(.collapsed)
        panel.orderFrontRegardless()

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in self?.layout() }

        if let monitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown],
            handler: { [weak self] _ in self?.collapse() }) {
            monitors.append(monitor)
        }

        if let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            guard let self, self.expanded, event.keyCode == UInt16(kVK_Escape) else { return event }
            if self.editingID != nil { self.editingID = nil } else { self.collapse() }
            return nil
        }) {
            monitors.append(monitor)
        }
    }

    func toggle() {
        expanded ? collapse() : expand()
    }

    func expand() {
        guard !expanded, !opening else { return }
        opening = true
        hoverTarget = false
        ClaudeSession.loadRecent { [weak self] in self?.claudeSessions = $0 }
        NSCursor.arrow.set()
        resize(.expanded)
        panel.makeKeyAndOrderFront(nil)
        DispatchQueue.main.async { [self] in
            opening = false
            withAnimation(.spring(response: 0.38, dampingFraction: 0.8)) {
                hovering = false
                expanded = true
            }
        }
    }

    func collapse() {
        guard expanded else { return }
        editingID = nil
        hoverTarget = false
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) {
            expanded = false
            hovering = false
        }
        settle()
    }

    func setHovering(_ inside: Bool) {
        guard !expanded, !opening else { return }
        if inside { NSCursor.pointingHand.set() }
        guard inside != hoverTarget else { return }
        hoverTarget = inside
        if inside {
            resize(.peek)
            DispatchQueue.main.async { [self] in
                guard hoverTarget, !expanded, !opening else { return }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { hovering = true }
            }
        } else {
            NSCursor.arrow.set()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.9)) { hovering = false }
            settle()
        }
    }

    /// Resizes the window and commits the new layout before any animation starts,
    /// so the shape grows from the notch instead of sliding with the window.
    private func resize(_ mode: Mode) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            layout(mode)
            panel.contentView?.layoutSubtreeIfNeeded()
        }
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("NotchList: launch at login failed: \(error.localizedDescription)")
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    private func settle() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self, !self.opening, !self.hoverTarget || self.expanded || self.hovering else { return }
            self.resize(self.expanded ? .expanded : self.hovering ? .peek : .collapsed)
        }
    }

    private var screen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.main ?? NSScreen.screens.first
    }

    private func layout(_ requested: Mode? = nil) {
        guard let screen else { return }
        let frame = screen.frame
        var notch = CGSize(width: 190, height: max(frame.maxY - screen.visibleFrame.maxY, 24))
        if screen.safeAreaInsets.top > 0,
           let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            notch = CGSize(width: frame.width - left.width - right.width, height: screen.safeAreaInsets.top)
        }
        if notch != notchSize { notchSize = notch }

        let mode = requested ?? (expanded ? .expanded : (hovering || hoverTarget) ? .peek : .collapsed)
        let size: CGSize = switch mode {
        case .expanded: Metrics.expandedWindow
        case .peek: CGSize(width: peekSize.width + 56, height: peekSize.height + 32)
        case .collapsed: CGSize(width: collapsedSize.width + 4, height: collapsedSize.height + 2)
        }
        panel.setFrame(
            NSRect(x: frame.midX - size.width / 2, y: frame.maxY - size.height,
                   width: size.width, height: size.height),
            display: true)
    }
}
