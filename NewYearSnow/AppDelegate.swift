import AppKit
import SwiftUI
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// Оверлей одного монитора. Запоминаем, для какого экрана и геометрии он собран,
    /// чтобы не пересоздавать его (и не терять сугробы) без необходимости.
    private struct Overlay {
        let window: NSWindow
        let scene: SnowScene
        let displayID: CGDirectDisplayID
        let frame: CGRect
        let primaryHeight: CGFloat
    }
    private var overlays: [Overlay] = []
    private var overlayWindows: [NSWindow] { overlays.map(\.window) }
    private var controlWindow: NSWindow?
    private var statusItem: NSStatusItem?
    private var toggleOverlayItem: NSMenuItem?
    private var snowItem: NSMenuItem?
    private var tractorItem: NSMenuItem?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        applyAppIcon()
        setupMainMenu()
        setupStatusItem()
        rebuildOverlays()
        showControl()

        // Когда снег скрыт — убираем оверлей с экрана совсем, а не просто останавливаем анимацию
        Settings.shared.$overlayVisible
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] visible in self?.setOverlaysVisible(visible) }
            .store(in: &cancellables)
        Publishers.CombineLatest(Settings.shared.$snowOnWindows, Settings.shared.$overlayVisible)
            .receive(on: DispatchQueue.main)
            .sink { on, visible in WindowTracker.shared.setActive(on && visible) }
            .store(in: &cancellables)
        // смена языка: пересобираем меню приложения и меню значка снежинки
        Settings.shared.$language
            .dropFirst()
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.setupMainMenu()
                self?.statusItem?.menu = self?.makeStatusMenu()
            }
            .store(in: &cancellables)
        Settings.shared.$allSpaces
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.applySpaceBehavior() }
            .store(in: &cancellables)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(spaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        // после сна оверлей мог потеряться — пересобираем
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(screensChanged),
            name: NSWorkspace.didWakeNotification, object: nil)
        // окно настроек поверх всего — только пока приложение активно
        NotificationCenter.default.addObserver(
            self, selector: #selector(activeStateChanged),
            name: NSApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(activeStateChanged),
            name: NSApplication.didResignActiveNotification, object: nil)
    }

    /// Иконка в Dock и в окне настроек: берём из каталога ресурсов явно,
    /// чтобы она появлялась и при запуске из Xcode, и при устаревшем кэше иконок.
    private func applyAppIcon() {
        if let icon = NSImage(named: "AppIcon") ?? NSImage(named: NSImage.applicationIconName) {
            NSApp.applicationIconImage = icon
        }
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let m = NSMenu()
        let t = NSMenuItem(title: localized(.menuShowSnow), action: #selector(toggleOverlay), keyEquivalent: "")
        t.target = self
        t.state = Settings.shared.overlayVisible ? .on : .off
        m.addItem(t)
        let o = NSMenuItem(title: localized(.menuOpenSettings), action: #selector(showControl), keyEquivalent: "")
        o.target = self
        m.addItem(o)
        return m
    }

    @objc private func activeStateChanged() {
        controlWindow?.level = NSApp.isActive ? controlLevelActive : .normal
    }

    private var controlLevelActive: NSWindow.Level {
        NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    }

    private func activateApp() {
        if #available(macOS 14.0, *) { NSApp.activate() }
        else { NSApp.activate(ignoringOtherApps: true) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showControl()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Menus

    private func setupMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)

        let appMenu = NSMenu()
        let prefs = appMenu.addItem(withTitle: localized(.menuSettings), action: #selector(showControl), keyEquivalent: ",")
        prefs.target = self
        appMenu.addItem(.separator())
        let hide = appMenu.addItem(withTitle: localized(.menuHideSettings), action: #selector(hideControl), keyEquivalent: "h")
        hide.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: localized(.menuQuit), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        // меню «Окно»: Cmd+W закрывает окно настроек, Cmd+M сворачивает
        let winItem = NSMenuItem()
        main.addItem(winItem)
        let winMenu = NSMenu(title: localized(.menuWindow))
        winMenu.addItem(withTitle: localized(.close), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        winMenu.addItem(withTitle: localized(.menuMinimize), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        winItem.submenu = winMenu
        NSApp.windowsMenu = winMenu

        NSApp.mainMenu = main
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let img = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "New Year Snow") {
            img.isTemplate = true
            item.button?.image = img
        } else {
            item.button?.title = "❄️"
        }
        item.menu = makeStatusMenu()
        statusItem = item
    }

    /// Меню значка снежинки; пересобирается при смене языка.
    private func makeStatusMenu() -> NSMenu {
        let menu = NSMenu()
        menu.delegate = self
        let open = NSMenuItem(title: localized(.menuOpenSettings), action: #selector(showControl), keyEquivalent: "")
        open.target = self
        menu.addItem(open)
        menu.addItem(.separator())
        let toggle = NSMenuItem(title: localized(.menuShowSnowOnScreen), action: #selector(toggleOverlay), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        toggleOverlayItem = toggle
        let snow = NSMenuItem(title: localized(.snowfall), action: #selector(toggleSnow), keyEquivalent: "")
        snow.target = self
        menu.addItem(snow)
        snowItem = snow
        let tractor = NSMenuItem(title: localized(.tabTractor), action: #selector(toggleTractor), keyEquivalent: "")
        tractor.target = self
        menu.addItem(tractor)
        tractorItem = tractor
        menu.addItem(.separator())
        let quit = NSMenuItem(title: localized(.menuQuit), action: #selector(quitApp), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)
        return menu
    }

    /// Стандартное «Скрыть» (Cmd+H) прячет и снежный оверлей — прячем только окно настроек
    @objc private func hideControl() {
        controlWindow?.orderOut(nil)
    }

    @objc private func toggleOverlay() {
        Settings.shared.overlayVisible.toggle()
    }

    @objc private func toggleSnow() {
        Settings.shared.snowEnabled.toggle()
    }

    @objc private func toggleTractor() {
        Settings.shared.tractorEnabled.toggle()
    }

    /// Галочки в меню актуальны в момент открытия
    func menuNeedsUpdate(_ menu: NSMenu) {
        toggleOverlayItem?.state = Settings.shared.overlayVisible ? .on : .off
        snowItem?.state = Settings.shared.snowEnabled ? .on : .off
        tractorItem?.state = Settings.shared.tractorEnabled ? .on : .off
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Control window

    @objc private func showControl() {
        if controlWindow == nil {
            let w = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 440, height: 720),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            w.title = "New Year Snow"
            w.titleVisibility = .hidden
            w.titlebarAppearsTransparent = true
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.collectionBehavior = [.moveToActiveSpace]
            w.contentView = NSHostingView(rootView: ControlView())
            // ширина фиксирована, по высоте окно можно менять — содержимое прокручивается
            w.contentMinSize = NSSize(width: 440, height: 480)
            w.contentMaxSize = NSSize(width: 440, height: 1000)
            w.center()
            controlWindow = w
        }
        // окно настроек закрывает окна под собой — снег на их кромках под ним не рисуем
        if let number = controlWindow?.windowNumber, number > 0 {
            WindowTracker.shared.occluderWindowNumbers = [number]
        }
        // выше снежного оверлея (чтобы трактор не ездил по окну), но только пока приложение активно
        controlWindow?.level = controlLevelActive
        controlWindow?.makeKeyAndOrderFront(nil)
        activateApp()
    }

    // MARK: - Overlay windows

    private var spaceBehavior: NSWindow.CollectionBehavior {
        Settings.shared.allSpaces
            ? [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            : [.stationary, .ignoresCycle]
    }

    private func applySpaceBehavior() {
        for w in overlayWindows {
            w.collectionBehavior = spaceBehavior
            if Settings.shared.overlayVisible { w.orderOut(nil); w.orderFrontRegardless() }
        }
    }

    /// При смене рабочего стола / входе в полноэкранное приложение возвращаем снег наверх
    @objc private func spaceChanged() {
        guard Settings.shared.overlayVisible else { return }
        overlayWindows.forEach { $0.orderFrontRegardless() }
    }

    @objc private func screensChanged() {
        rebuildOverlays()
    }

    /// Пересоздаёт оверлеи только для изменившихся мониторов. Событие смены параметров экрана
    /// приходит и при пробуждении, и при перемещении Dock — раньше каждый раз пропадали
    /// все сугробы и снеговики.
    private func rebuildOverlays() {
        let screens = NSScreen.screens
        let primaryHeight = screens.first?.frame.height ?? 0
        var old = overlays
        var result: [Overlay] = []
        for screen in screens {
            let id = screen.displayID
            if let i = old.firstIndex(where: {
                $0.displayID == id && $0.frame == screen.frame && $0.primaryHeight == primaryHeight
            }) {
                let kept = old.remove(at: i)
                kept.scene.updateScreen(screen)
                result.append(kept)
            } else {
                result.append(makeOverlay(for: screen, primaryHeight: primaryHeight))
            }
        }
        for o in old {
            o.window.orderOut(nil)
            o.window.close()
        }
        overlays = result
        if Settings.shared.overlayVisible {
            overlayWindows.forEach { $0.orderFrontRegardless() }
        }
    }

    private func setOverlaysVisible(_ visible: Bool) {
        for w in overlayWindows {
            if visible { w.orderFrontRegardless() } else { w.orderOut(nil) }
        }
    }

    private func makeOverlay(for screen: NSScreen, primaryHeight: CGFloat) -> Overlay {
        let window = NSWindow(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.setFrame(screen.frame, display: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .statusBar            // выше Dock — трактор едет по самому низу экрана
        window.ignoresMouseEvents = true     // клики проходят насквозь
        window.isReleasedWhenClosed = false
        window.collectionBehavior = spaceBehavior
        window.hidesOnDeactivate = false

        // координаты левого верхнего угла этого экрана в системе CG (как у рамок окон)
        let origin = CGPoint(x: screen.frame.minX, y: primaryHeight - screen.frame.maxY)
        let scene = SnowScene(cgOrigin: origin, screen: screen)
        let host = NSHostingView(rootView: SnowView(scene: scene))
        host.frame = NSRect(origin: .zero, size: screen.frame.size)
        host.autoresizingMask = [.width, .height]
        // содержимое не должно менять размер окна-оверлея
        if #available(macOS 13.0, *) { host.sizingOptions = [] }
        window.contentView = host
        return Overlay(window: window, scene: scene, displayID: screen.displayID,
                       frame: screen.frame, primaryHeight: primaryHeight)
    }
}

private extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
