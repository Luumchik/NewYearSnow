import SwiftUI

/// Все настройки приложения. Сохраняются в UserDefaults.
final class Settings: ObservableObject {
    static let shared = Settings()

    static let defaults: [String: Any] = [
        "snowEnabled": true,
        "density": 1.0,
        "flakeSize": 0.8,
        "fallSpeed": 1.0,
        "wind": 1.0,
        "accumulation": 1.0,
        "maxHeight": 30.0,
        "tractorEnabled": true,
        "tractorSpeed": 95.0,
        "tractorScale": 0.8,
        "fps": 30,
        "snowOnWindows": true,
        "allSpaces": true,
        "sculpt": true,
        "plowSnowmen": false,
        "tractorSkin": "classic",
        "language": "system"
    ]

    @Published var snowEnabled: Bool { didSet { save(snowEnabled, "snowEnabled") } }
    @Published var density: Double { didSet { save(density, "density") } }
    @Published var flakeSize: Double { didSet { save(flakeSize, "flakeSize") } }
    @Published var fallSpeed: Double { didSet { save(fallSpeed, "fallSpeed") } }
    @Published var wind: Double { didSet { save(wind, "wind") } }
    @Published var accumulation: Double { didSet { save(accumulation, "accumulation") } }
    @Published var maxHeight: Double { didSet { save(maxHeight, "maxHeight") } }
    @Published var tractorEnabled: Bool { didSet { save(tractorEnabled, "tractorEnabled") } }
    @Published var tractorSpeed: Double { didSet { save(tractorSpeed, "tractorSpeed") } }
    @Published var tractorScale: Double { didSet { save(tractorScale, "tractorScale") } }
    /// Целевая частота кадров. Главный рычаг энергопотребления.
    @Published var fps: Int { didSet { save(fps, "fps") } }
    /// Снег ложится на верхние края окон
    @Published var snowOnWindows: Bool { didSet { save(snowOnWindows, "snowOnWindows") } }
    /// Снег на всех рабочих столах и в полноэкранных приложениях
    @Published var allSpaces: Bool { didSet { save(allSpaces, "allSpaces") } }
    /// Курсор катает снежный ком по сугробу, из комов получается снеговик
    @Published var sculpt: Bool { didSet { save(sculpt, "sculpt") } }
    /// Трактор сносит снеговиков ковшом
    @Published var plowSnowmen: Bool { didSet { save(plowSnowmen, "plowSnowmen") } }
    /// Скин трактора (id из TractorSkin.all)
    @Published var tractorSkin: String { didSet { save(tractorSkin, "tractorSkin") } }
    /// Язык интерфейса (AppLanguage.rawValue); «Сбросить настройки» его не трогает
    @Published var language: String { didSet { save(language, "language") } }

    // Не сохраняются
    @Published var overlayVisible = true
    @Published var lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Published var clearToken = 0
    @Published var restartToken = 0

    private func save(_ value: Any, _ key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    private init() {
        let d = UserDefaults.standard
        d.register(defaults: Settings.defaults)
        snowEnabled = d.bool(forKey: "snowEnabled")
        density = d.double(forKey: "density")
        flakeSize = d.double(forKey: "flakeSize")
        fallSpeed = d.double(forKey: "fallSpeed")
        wind = d.double(forKey: "wind")
        accumulation = d.double(forKey: "accumulation")
        maxHeight = d.double(forKey: "maxHeight")
        tractorEnabled = d.bool(forKey: "tractorEnabled")
        tractorSpeed = d.double(forKey: "tractorSpeed")
        tractorScale = d.double(forKey: "tractorScale")
        fps = min(60, max(10, d.integer(forKey: "fps")))
        snowOnWindows = d.bool(forKey: "snowOnWindows")
        allSpaces = d.bool(forKey: "allSpaces")
        sculpt = d.bool(forKey: "sculpt")
        plowSnowmen = d.bool(forKey: "plowSnowmen")
        tractorSkin = d.string(forKey: "tractorSkin") ?? "classic"
        language = d.string(forKey: "language") ?? "system"

        // следим за режимом энергосбережения macOS
        NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            self?.lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    /// Интервал между кадрами (сек). Автоматически снижается, когда это незаметно:
    /// в режиме энергосбережения и когда на экране ничего не движется.
    var frameInterval: Double {
        var f = Double(fps)
        if lowPowerMode { f = min(f, 20) }
        if !snowEnabled && !tractorEnabled { f = min(f, 10) }
        return 1.0 / max(f, 5)
    }

    /// Значения берутся из того же словаря `defaults`, что регистрируется при запуске, —
    /// раньше они были продублированы вручную и могли разойтись.
    func resetToDefaults() {
        let d = Settings.defaults
        snowEnabled = d["snowEnabled"] as! Bool
        density = d["density"] as! Double
        flakeSize = d["flakeSize"] as! Double
        fallSpeed = d["fallSpeed"] as! Double
        wind = d["wind"] as! Double
        accumulation = d["accumulation"] as! Double
        maxHeight = d["maxHeight"] as! Double
        tractorEnabled = d["tractorEnabled"] as! Bool
        tractorSpeed = d["tractorSpeed"] as! Double
        tractorScale = d["tractorScale"] as! Double
        fps = d["fps"] as! Int
        snowOnWindows = d["snowOnWindows"] as! Bool
        allSpaces = d["allSpaces"] as! Bool
        sculpt = d["sculpt"] as! Bool
        plowSnowmen = d["plowSnowmen"] as! Bool
        tractorSkin = d["tractorSkin"] as! String
    }
}
