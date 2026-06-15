import AppKit
import SwiftUI
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private var panel: NSPanel!
    private var hostingView: NSHostingView<AnyView>!
    private let state = ColorState()
    private var globalClickMonitor: Any?
    private var globalDismiss: Any?
    private var localDismiss: Any?
    private var sizeObserver: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar only — no Dock icon, no main window.
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = PencilIcon.image()
            button.toolTip = "Color Drop — Shift+click anywhere to copy a color"
            button.target = self
            button.action = #selector(handleClick)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        buildPanel()

        state.hasPermission = ColorSampler.hasScreenRecordingPermission()
        if !state.hasPermission {
            ColorSampler.requestPermission()   // register + prompt at launch
        }

        // Capture only on Shift+click — never continuously — so the screen-recording
        // indicator doesn't stay on the whole time the app is running.
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] event in
            if event.modifierFlags.contains(.shift) { self?.captureAndCopy() }
        }

        // Show the panel attached to the menu bar on launch.
        DispatchQueue.main.async { [weak self] in self?.showPanel() }
    }

    // MARK: Panel (borderless, no arrow, flush under the menu bar)

    private func buildPanel() {
        let root = PopoverView(
            state: state,
            onGrantPermission: { [weak self] in self?.openPermissionSettings() },
            onQuit: { NSApp.terminate(nil) }
        )
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

        hostingView = NSHostingView(rootView: AnyView(root))

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 264, height: 200),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = hostingView

        // Re-size/re-position when the SwiftUI content changes (e.g. first capture
        // adds the value rows, or the permission view swaps in).
        sizeObserver = state.objectWillChange.sink { [weak self] in
            DispatchQueue.main.async { self?.layoutPanelIfVisible() }
        }
    }

    private func showPanel() {
        guard !panel.isVisible else { return }
        state.hasPermission = ColorSampler.hasScreenRecordingPermission()
        layoutPanel()
        panel.orderFrontRegardless()
        installDismissMonitors()
    }

    private func hidePanel() {
        panel.orderOut(nil)
        removeDismissMonitors()
    }

    private func togglePanel() {
        if panel.isVisible { hidePanel() } else { showPanel() }
    }

    private func layoutPanelIfVisible() {
        if panel.isVisible { layoutPanel() }
    }

    /// Size the panel to its content and pin its top edge just under the menu bar,
    /// horizontally centered on the status item (clamped to the screen).
    private func layoutPanel() {
        let size = hostingView.fittingSize
        panel.setContentSize(size)

        let screen = statusItem.button?.window?.screen ?? NSScreen.main
        var x: CGFloat
        let topY: CGFloat
        if let bw = statusItem.button?.window?.frame {
            x = bw.midX - size.width / 2
            topY = bw.minY            // bottom edge of the menu-bar window = flush under the bar
        } else if let f = screen?.frame {
            x = f.maxX - size.width - 8
            topY = f.maxY - 24
        } else {
            x = 0; topY = 0
        }
        if let f = screen?.frame {
            x = min(max(x, f.minX + 8), f.maxX - size.width - 8)
        }
        panel.setFrameTopLeftPoint(NSPoint(x: x, y: topY))
    }

    // Dismiss when clicking outside the panel (but not on a Shift+click capture,
    // and not on the status item itself which toggles the panel).
    private func installDismissMonitors() {
        globalDismiss = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            if event.modifierFlags.contains(.shift) { return }
            self?.dismissIfOutside()
        }
        localDismiss = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            if event.modifierFlags.contains(.shift) == false { self?.dismissIfOutside() }
            return event
        }
    }

    private func removeDismissMonitors() {
        [globalDismiss, localDismiss].forEach { if let m = $0 { NSEvent.removeMonitor(m) } }
        globalDismiss = nil; localDismiss = nil
    }

    private func dismissIfOutside() {
        let p = NSEvent.mouseLocation
        if panel.frame.contains(p) { return }
        if let bw = statusItem.button?.window?.frame, bw.contains(p) { return }
        hidePanel()
    }

    // MARK: Shift+click capture

    private func captureAndCopy() {
        state.hasPermission = ColorSampler.hasScreenRecordingPermission()
        ColorSampler.sampleUnderCursor { [weak self] color in
            guard let self else { return }
            guard let color else {
                self.state.hasPermission = ColorSampler.hasScreenRecordingPermission()
                if !self.state.hasPermission { self.showPanel() }
                return
            }
            self.state.color = color
            self.state.hasCaptured = true
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(color.hexString, forType: .string)
        }
    }

    // MARK: Click handling — left toggles the panel, right shows the Exit menu.

    @objc private func handleClick() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            togglePanel()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.delegate = self
        let exit = menu.addItem(withTitle: "Exit", action: #selector(quit), keyEquivalent: "q")
        exit.target = self
        statusItem.menu = menu                 // assigning makes the next click open the menu
        statusItem.button?.performClick(nil)
    }

    func menuDidClose(_ menu: NSMenu) {
        statusItem.menu = nil                  // detach so left-click works again
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func openPermissionSettings() {
        ColorSampler.requestPermission()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }
}
