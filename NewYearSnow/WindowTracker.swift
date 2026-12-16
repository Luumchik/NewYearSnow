import AppKit

struct TrackedWindow: Equatable {
    let id: Int
    let rect: CGRect   // глобальные координаты CG (начало — левый верхний угол главного экрана)
    /// Окно только закрывает чужие окна (наше окно настроек), снег на него не ложится
    var occluderOnly = false
}

/// Раз в 0.2 с узнаёт, где лежат окна других приложений (спереди назад).
/// Разрешение на запись экрана не нужно — берутся только рамки окон.
/// Сам запрос к WindowServer выполняется в фоне, главный поток получает готовый список.
final class WindowTracker {
    static let shared = WindowTracker()
    private(set) var windows: [TrackedWindow] = []
    /// Растёт при каждом изменении списка окон — сцене не нужно пересобирать полки, пока он тот же
    private(set) var generation = 0
    /// Номера наших окон, которые закрывают окна под собой (окно настроек)
    var occluderWindowNumbers: Set<Int> = []

    private var timer: Timer?
    private var lastDemand: TimeInterval = 0
    private var inFlight = false
    private let queue = DispatchQueue(label: "WindowTracker.poll", qos: .utility)

    /// Сцены сообщают, что им нужен актуальный список окон (идёт снег или на окнах лежит снег).
    /// Без спроса опрос пропускается.
    func noteDemand() {
        lastDemand = ProcessInfo.processInfo.systemUptime
    }

    func setActive(_ on: Bool) {
        if on {
            guard timer == nil else { return }
            noteDemand()
            poll()
            let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.poll() }
            t.tolerance = 0.05
            RunLoop.main.add(t, forMode: .common)
            timer = t
        } else {
            timer?.invalidate()
            timer = nil
            publish([])
        }
    }

    private func poll() {
        guard !inFlight, ProcessInfo.processInfo.systemUptime - lastDemand < 1 else { return }
        inFlight = true
        let occluders = occluderWindowNumbers
        queue.async { [weak self] in
            let list = WindowTracker.readWindows(occluders: occluders)
            DispatchQueue.main.async {
                guard let self else { return }
                self.inFlight = false
                // трекер могли выключить, пока шёл запрос
                if self.timer != nil { self.publish(list) }
            }
        }
    }

    private func publish(_ list: [TrackedWindow]) {
        guard list != windows else { return }
        windows = list
        generation &+= 1
    }

    private static func readWindows(occluders: Set<Int>) -> [TrackedWindow] {
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { return [] }
        let me = getpid()
        var out: [TrackedWindow] = []
        for w in list {
            guard let number = w[kCGWindowNumber as String] as? Int,
                  let bounds = w[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary)
            else { continue }
            let isOwn = (w[kCGWindowOwnerPID as String] as? Int32) == me
            if isOwn {
                // своё окно настроек участвует только как «крыша» над окнами под ним
                if occluders.contains(number) {
                    out.append(TrackedWindow(id: number, rect: rect, occluderOnly: true))
                }
                continue
            }
            guard (w[kCGWindowLayer as String] as? Int) == 0,
                  ((w[kCGWindowAlpha as String] as? Double) ?? 1) > 0.1,
                  rect.width >= 120, rect.height >= 60
            else { continue }
            out.append(TrackedWindow(id: number, rect: rect))
        }
        return out
    }
}
