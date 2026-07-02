import AppKit
import SwiftUI

@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    let store = NoSleepStore()

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let popover = NSPopover()
    private var statusObservation: Any?

    override init() {
        super.init()

        configureStatusItem()
        configurePopover()

        statusObservation = store.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateStatusItem()
            }
        }
        updateStatusItem()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        button.action = #selector(togglePopover)
        button.target = self
        button.imagePosition = .imageLeading
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.delegate = self
        popover.contentSize = NSSize(width: 390, height: 620)
        popover.contentViewController = NSHostingController(rootView: ControlPanelView(store: store))
    }

    private func updateStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        let imageName = store.hasActiveFeature ? "moon.fill" : "moon"
        button.image = NSImage(systemSymbolName: imageName, accessibilityDescription: "NoSleep")
        button.contentTintColor = store.hasActiveFeature ? .systemBlue : .labelColor

        if let remaining = store.nearestRemainingText {
            button.title = " \(remaining)"
        } else {
            button.title = ""
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else {
            return
        }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
