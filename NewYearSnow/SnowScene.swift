import SwiftUI

/// Модель: снежинки (с глубиной), сугробы (карта высот) и трактор.
final class SnowScene {
    struct Flake {
        var x: CGFloat
        var y: CGFloat
        var z: CGFloat      // глубина: 0 — далеко (мелкая, медленная), 1 — близко
        var v: CGFloat      // случайный множитель скорости
        var phase: CGFloat
        var drift: CGFloat
        var spin: CGFloat   // скорость вращения кристалла, рад/с (знак — направление)
        var s: CGFloat      // индивидуальный размер: в основном мелкие, изредка крупные
    }

    struct Config {
        var snow = true
        var density: CGFloat = 1
        var flakeSize: CGFloat = 0.8
        var fall: CGFloat = 1
        var wind: CGFloat = 1
        var accum: CGFloat = 1
        var maxHeight: CGFloat = 30
        var tractorOn = true
        var tractorSpeed: CGFloat = 95
        var tractorScale: CGFloat = 0.8
        var windows = true
        var sculpt = true
        var plow = false
        var skin = "classic"
    }

    /// Верхний край окна, на котором лежит снег.
    struct Ledge {
        var id: Int
        var rect: CGRect                      // в координатах этого экрана
        var heights: [CGFloat]
        var segs: [ClosedRange<CGFloat>]      // видимые (не закрытые другими окнами) участки
        /// Крайние столбцы снега у открытых скруглённых углов: (столбец, сторона −1 слева / +1 справа).
        /// Угол, закрытый другим окном или краем экрана, сюда не попадает.
        var cornerColumns: [(column: Int, side: CGFloat)] = []
        func visible(_ x: CGFloat) -> Bool { segs.contains { $0.contains(x) } }
    }

    /// Снеговик: до трёх шаров (низ, середина, голова).
    struct Snowman {
        var id: Int
        var x: CGFloat
        var balls: Int       // 1...3 — сколько шаров уже стоит
        var pop: CGFloat     // 0...1 — анимация «посадки» последнего шара
    }

    /// Снежный ком, который катится за курсором.
    struct Roller { var x, r, angle: CGFloat }

    static let ballRadii: [CGFloat] = [20, 15, 11]
    static let rollerMax: CGFloat = 22
    private(set) var snowmen: [Snowman] = []
    private(set) var roller: Roller?
    private var lastMouseX: CGFloat?
    private var sculptIdle: CGFloat = 0
    private var nextSnowmanId = 0

    /// Комочек снега, осыпавшийся с окна.
    struct Crumb {
        var x, y, vx, vy, r: CGFloat
        /// Пока не nil — комочек скользит по скруглённому углу окна, а не летит
        var slide: CornerSlide? = nil
    }

    /// Скольжение по дуге скруглённого угла: угол отсчитывается от верхней точки дуги.
    struct CornerSlide {
        var centerX, centerY: CGFloat
        var radius: CGFloat          // радиус угла плюс радиус комочка
        var side: CGFloat            // −1 — левый угол, +1 — правый
        var angle: CGFloat
        var angularVelocity: CGFloat
    }

    static let gravity: CGFloat = 520
    private(set) var crumbs: [Crumb] = []

    let cgOrigin: CGPoint
    private(set) weak var screen: NSScreen?
    private var clickMonitor: Any?

    init(cgOrigin: CGPoint = .zero, screen: NSScreen? = nil) {
        self.cgOrigin = cgOrigin
        self.screen = screen
        // Оверлей пропускает клики насквозь, поэтому нажатия ловим глобальным монитором
        // (для мыши разрешение на мониторинг ввода не нужно). Клик при этом доходит и до
        // приложения под снеговиком.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in
            self?.handleClick()
        }
    }

    deinit {
        if let m = clickMonitor { NSEvent.removeMonitor(m) }
    }

    /// После смены конфигурации экранов AppKit может выдать новый объект NSScreen
    /// для того же монитора — оверлей сохраняется, обновляем только ссылку.
    func updateScreen(_ screen: NSScreen) {
        self.screen = screen
        ledgeGeneration = -1      // строка меню могла измениться — пересобрать полки
    }

    /// Высота строки меню сверху экрана (0, если она скрыта). Окна, прижатые к ней,
    /// считаются развёрнутыми — снег на них не ложится.
    private var topInset: CGFloat {
        guard let s = screen else { return 30 }
        return max(0, s.frame.maxY - s.visibleFrame.maxY)
    }
    private(set) var ledges: [Ledge] = []
    /// Версия списка окон и размер сцены, по которым собраны полки
    private var ledgeGeneration = -1
    private var ledgeSize: CGSize = .zero
    /// Когда полки пересобирались в последний раз — чтобы оценить скорость сдвига окна
    private var ledgeRebuildTime: CGFloat = 0

    let colW: CGFloat = 3
    let baseH: CGFloat = 6            // утоптанный снег у самого низа экрана
    let bladeBase: CGFloat = 128      // вынос ковша вперёд (при масштабе 1)

    private(set) var cfg = Config()
    private(set) var size: CGSize = .zero
    private(set) var flakes: [Flake] = []
    private(set) var activeCount = 0
    private(set) var heights: [CGFloat] = []
    private(set) var time: CGFloat = 0
    private(set) var tx: CGFloat = -200
    private(set) var dir: CGFloat = 1
    private(set) var carried: CGFloat = 0
    private(set) var wheelAngle: CGFloat = 0
    private(set) var pause: CGFloat = 0
    // Статичная геометрия: считается один раз при смене размера, а не на каждом кадре
    private(set) var hillFar = Path()
    private(set) var hillNear = Path()
    private(set) var lipPath = Path()
    private var lastTime: TimeInterval?
    private var seenClear = 0
    private var seenRestart = 0

    var scale: CGFloat { cfg.tractorScale }
    var groundY: CGFloat { size.height - baseH }
    var bladeX: CGFloat { tx + dir * bladeBase * scale }
    var offscreenMargin: CGFloat { 200 * scale }

    /// Трактор (или его куча снега) хоть частично на экране? Если нет — не рисуем.
    var tractorVisible: Bool {
        let front: CGFloat = carried > 5 ? 250 : 200
        let a = tx - 90 * scale * dir
        let b = tx + front * scale * dir
        return max(a, b) >= 0 && min(a, b) <= size.width
    }

    // MARK: - Update

    func update(_ now: TimeInterval, size newSize: CGSize) {
        readSettings()
        if newSize != size, newSize.width > 1, newSize.height > 1 { resize(newSize) }
        guard size.width > 1 else { return }

        var dt = lastTime.map { now - $0 } ?? 0
        lastTime = now
        dt = min(max(dt, 0), 0.12)
        let d = CGFloat(dt)
        time += d

        syncLedges()
        stepFlakes(d)
        relax(d)
        spillOverCorners(d)
        stepCrumbs(d)
        stepSculpt(d)
        stepTractor(d)
    }

    private func readSettings() {
        let s = Settings.shared
        cfg = Config(
            snow: s.snowEnabled,
            density: CGFloat(s.density),
            flakeSize: CGFloat(s.flakeSize),
            fall: CGFloat(s.fallSpeed),
            wind: CGFloat(s.wind),
            accum: CGFloat(s.accumulation),
            maxHeight: CGFloat(s.maxHeight),
            tractorOn: s.tractorEnabled,
            tractorSpeed: CGFloat(s.tractorSpeed),
            tractorScale: CGFloat(s.tractorScale),
            windows: s.snowOnWindows,
            sculpt: s.sculpt,
            plow: s.plowSnowmen,
            skin: s.tractorSkin
        )
        if s.clearToken != seenClear {
            seenClear = s.clearToken
            for i in heights.indices { heights[i] = 0 }
            for k in ledges.indices { for i in ledges[k].heights.indices { ledges[k].heights[i] = 0 } }
            carried = 0
            for m in snowmen { crumble(m, push: 0) }
            snowmen = []
            roller = nil
        }
        if s.restartToken != seenRestart {
            seenRestart = s.restartToken
            resetTractor()
        }
    }

    private func resize(_ s: CGSize) {
        size = s
        buildStaticPaths()
        heights = Array(repeating: 0, count: Int(s.width / colW) + 3)
        snowmen = []
        roller = nil
        lastMouseX = nil
        let n = Int(s.width / 4 * 2.6) + 1
        flakes = (0..<n).map { _ in makeFlake(randomY: true) }
        resetTractor()
    }

    private func makeFlake(randomY: Bool) -> Flake {
        Flake(
            x: CGFloat.random(in: 0...max(size.width, 1)),
            y: randomY ? CGFloat.random(in: 0...max(size.height, 1)) : CGFloat.random(in: -30...0),
            z: pow(CGFloat.random(in: 0...1), 1.4),
            v: CGFloat.random(in: 0.85...1.15),
            phase: CGFloat.random(in: 0...6.28),
            drift: CGFloat.random(in: 4...14),
            spin: CGFloat.random(in: 0.15...1.1) * (Bool.random() ? 1 : -1),
            s: 0.7 + 0.8 * pow(CGFloat.random(in: 0...1), 2.2)
        )
    }

    // MARK: - Snow

    private func stepFlakes(_ dt: CGFloat) {
        guard cfg.snow else { activeCount = 0; return }
        activeCount = min(flakes.count, Int(size.width / 4 * cfg.density))

        let wind = (sin(time * 0.3) * 18 + sin(time * 0.83 + 1.7) * 6) * cfg.wind
        let gy = groundY

        for i in 0..<activeCount {
            var f = flakes[i]
            let prevY = f.y
            f.y += (18 + f.z * 48) * f.v * cfg.fall * dt
            f.x += (wind * (0.4 + f.z) + sin(time * 1.3 + f.phase) * f.drift
                    + sin(time * 0.55 + f.phase * 2.1) * f.drift * 0.6) * dt
            f.y += sin(time * 2.3 + f.phase * 1.3) * 5 * f.z * dt

            if f.x < -10 { f.x += size.width + 20 }
            else if f.x > size.width + 10 { f.x -= size.width + 20 }

            if landOnLedge(f, prevY: prevY) { flakes[i] = makeFlake(randomY: false); continue }

            let col = Int(f.x / colW)
            if col >= 0, col < heights.count, f.y >= gy - heights[col] - 1 {
                if cfg.accum > 0 {
                    let r = (0.55 + f.z * 1.9) * cfg.flakeSize * f.s
                    land(col: col, amount: (0.9 + r) * 1.2 * cfg.accum)
                }
                f = makeFlake(randomY: false)
            } else if f.y > size.height + 10 {
                f = makeFlake(randomY: false)
            }
            flakes[i] = f
        }
    }

    private func land(col: Int, amount: CGFloat) {
        func add(_ c: Int, _ v: CGFloat) {
            guard c >= 0, c < heights.count else { return }
            heights[c] = min(cfg.maxHeight, heights[c] + v)
        }
        add(col, amount * 0.5)
        add(col - 1, amount * 0.2)
        add(col + 1, amount * 0.2)
        add(col - 2, amount * 0.05)
        add(col + 2, amount * 0.05)
    }

    /// Сугробы «оседают», чтобы не было острых пиков.
    /// Коэффициент рассчитан на 60 кадров/с и масштабируется по dt,
    /// чтобы вид не зависел от выбранной частоты кадров.
    private func relax(_ dt: CGFloat) {
        let k = min(0.45, 0.2 * dt * 60)
        relaxArray(&heights, k, cfg.maxHeight)
        for j in ledges.indices { relaxArray(&ledges[j].heights, k, ledgeMax) }
    }

    private func relaxArray(_ h: inout [CGFloat], _ k: CGFloat, _ cap: CGFloat) {
        guard h.count > 1 else { return }
        for i in 0..<(h.count - 1) {
            let d = h[i] - h[i + 1]
            if abs(d) > 3 {
                let m = (abs(d) - 3) * k * (d > 0 ? 1 : -1)
                h[i] -= m
                h[i + 1] += m
            }
            if h[i] > cap { h[i] = cap }
        }
        if let last = h.indices.last, h[last] > cap { h[last] = cap }
    }

    // MARK: - Windows

    /// Отступ от края окна на радиус скругления угла
    private let cornerInset: CGFloat = 20

    private var ledgeMax: CGFloat { max(4, cfg.maxHeight * 0.4) }

    /// Пересобирает список «полок» из актуальных окон. Снег к окну не прилипает:
    /// стоит окну сдвинуться, снег остаётся на месте по инерции и падает.
    private func syncLedges() {
        guard cfg.windows else {
            if !ledges.isEmpty { ledges.forEach { burst($0) }; ledges = [] }
            ledgeGeneration = -1
            return
        }
        let tracker = WindowTracker.shared
        // опрос окон нужен, пока идёт снег или на окнах что-то лежит
        if cfg.snow || ledges.contains(where: { $0.heights.contains { $0 > 0.3 } }) { tracker.noteDemand() }
        // окна не менялись — полки те же, высоты снега меняются на месте
        guard tracker.generation != ledgeGeneration || size != ledgeSize else { return }
        ledgeGeneration = tracker.generation
        ledgeSize = size
        let elapsed = max(0.05, time - ledgeRebuildTime)
        ledgeRebuildTime = time

        let wins = tracker.windows.map {
            (id: $0.id, r: $0.rect.offsetBy(dx: -cgOrigin.x, dy: -cgOrigin.y), occluderOnly: $0.occluderOnly)
        }
        let topInset = self.topInset
        var result: [Ledge] = []
        for (i, w) in wins.enumerated() {
            if w.occluderOnly { continue }   // окно настроек только закрывает окна под собой
            let r = w.r
            // окно прижато к строке меню (развёрнуто) или вообще вне экрана — пропускаем
            guard r.minY > topInset + 6, r.minY < size.height - 40, r.maxX > 0, r.minX < size.width else { continue }
            // окно на весь экран (в т.ч. в режиме split/tile по ширине) — тоже без снега
            if r.width >= size.width - 2 && r.height >= size.height - topInset - 60 { continue }
            // скруглённые углы окна не трогаем: снег лежит только на ровной части кромки
            let inset = cornerInset
            guard r.width > inset * 2 + 12 else { continue }
            let lo = max(0, r.minX + inset)
            let hi = min(size.width, r.maxX - inset)
            // окно у самого края экрана: lo > hi ранее приводило к крашу (невалидный ClosedRange)
            guard hi - lo > 12 else { continue }
            var segs: [ClosedRange<CGFloat>] = [lo...hi]
            for o in wins[0..<i].map({ $0.r }) where o.minY <= r.minY + 1 && o.maxY > r.minY + 1 {
                var next: [ClosedRange<CGFloat>] = []
                for s in segs {
                    if o.maxX < s.lowerBound || o.minX > s.upperBound { next.append(s); continue }
                    if o.minX > s.lowerBound { next.append(s.lowerBound...o.minX) }
                    if o.maxX < s.upperBound { next.append(o.maxX...s.upperBound) }
                }
                segs = next
            }
            segs = segs.filter { $0.upperBound - $0.lowerBound > 12 }
            let n = Int(r.width / colW) + 2
            var hs = ledges.first(where: { $0.id == w.id })?.heights ?? []
            if hs.count != n { hs = Array(hs.prefix(n)) + Array(repeating: 0, count: max(0, n - hs.count)) }
            // открытые скруглённые углы: край снега совпадает с началом закругления
            var corners: [(column: Int, side: CGFloat)] = []
            if r.minX + inset >= 0, segs.first?.lowerBound == lo {
                corners.append((column: Int((lo - r.minX) / colW), side: -1))
            }
            if r.maxX - inset <= size.width, segs.last?.upperBound == hi {
                corners.append((column: min(n - 1, Int((hi - r.minX) / colW)), side: 1))
            }
            result.append(Ledge(id: w.id, rect: r, heights: hs, segs: segs, cornerColumns: corners))
        }
        for old in ledges {
            guard let k = result.firstIndex(where: { $0.id == old.id }) else {
                burst(old)                    // окно закрылось или свернулось
                continue
            }
            let dx = result[k].rect.minX - old.rect.minX
            let dy = result[k].rect.minY - old.rect.minY
            if abs(dx) > 1.5 || abs(dy) > 1.5 {
                // окно поехало: снег остаётся в воздухе там, где лежал, и падает,
                // а движение окна немного подталкивает его в ту же сторону
                let push = CGVector(dx: max(-260, min(260, dx / elapsed * 0.35)),
                                    dy: max(-220, min(80, dy / elapsed * 0.35)))
                burst(old, push: push)
                for i in result[k].heights.indices { result[k].heights[i] = 0 }
            } else if result[k].heights.count < old.heights.count {
                burst(old, from: result[k].heights.count)   // окно стало уже
            }
        }
        ledges = result
    }

    /// Снег у скруглённого угла окна не держится: излишек на краю соскальзывает
    /// по закруглению и срывается вниз. Из-за этого к краям сугроб плавно сходит на нет.
    private func spillOverCorners(_ dt: CGFloat) {
        let holdHeight: CGFloat = 1.2      // столько снега удерживается на самом краю
        let flowPerSecond: CGFloat = 18    // сколько высоты может стечь за секунду
        let crumbVolume: CGFloat = 0.6     // сколько высоты уносит один комочек
        for k in ledges.indices {
            for corner in ledges[k].cornerColumns where corner.column < ledges[k].heights.count {
                let excess = ledges[k].heights[corner.column] - holdHeight
                guard excess > 0 else { continue }
                let flow = min(excess, flowPerSecond * dt)
                ledges[k].heights[corner.column] -= flow
                guard crumbs.count < 900, CGFloat.random(in: 0..<1) < flow / crumbVolume else { continue }
                let rect = ledges[k].rect
                let crumbRadius = CGFloat.random(in: 0.8...1.7)
                let centerX = corner.side < 0 ? rect.minX + cornerInset : rect.maxX - cornerInset
                let slide = CornerSlide(centerX: centerX, centerY: rect.minY + cornerInset,
                                        radius: cornerInset + crumbRadius, side: corner.side,
                                        angle: 0.08, angularVelocity: CGFloat.random(in: 0.8...1.6))
                crumbs.append(Crumb(x: centerX, y: rect.minY - crumbRadius, vx: 0, vy: 0,
                                    r: crumbRadius, slide: slide))
            }
        }
    }

    private func burst(_ L: Ledge, from: Int = 0, push: CGVector = .zero) {
        guard L.heights.count > from else { return }
        for c in max(0, from)..<L.heights.count {
            let h = L.heights[c]
            guard h > 0.6 else { continue }
            for _ in 0..<min(3, 1 + Int(h / 4)) {
                guard crumbs.count < 900 else { return }
                crumbs.append(Crumb(
                    x: L.rect.minX + (CGFloat(c) + CGFloat.random(in: 0...1)) * colW,
                    y: L.rect.minY - h * CGFloat.random(in: 0...1),
                    vx: CGFloat.random(in: -35...35) + push.dx,
                    vy: CGFloat.random(in: 0...60) + push.dy,
                    r: CGFloat.random(in: 0.8...1.9)))
            }
        }
    }

    /// Осыпавшийся снег падает с ускорением и ложится на нижние окна или на землю.
    private func stepCrumbs(_ dt: CGFloat) {
        guard !crumbs.isEmpty else { return }
        let gy = groundY
        var keep: [Crumb] = []
        keep.reserveCapacity(crumbs.count)
        for var c in crumbs {
            if var slide = c.slide {
                // скольжение по дуге: гравитация разгоняет вдоль поверхности угла
                slide.angularVelocity += Self.gravity * sin(slide.angle) / slide.radius * dt
                slide.angle += slide.angularVelocity * dt
                c.x = slide.centerX + slide.side * slide.radius * sin(slide.angle)
                c.y = slide.centerY - slide.radius * cos(slide.angle)
                let speed = slide.angularVelocity * slide.radius
                // отрыв: скорость стала слишком большой, чтобы держаться на дуге, или дуга кончилась
                if speed * slide.angularVelocity >= Self.gravity * cos(slide.angle) || slide.angle >= .pi / 2 {
                    c.vx = slide.side * speed * cos(slide.angle)
                    c.vy = speed * sin(slide.angle)
                    c.slide = nil
                } else {
                    c.slide = slide
                }
                keep.append(c)
                continue
            }
            let py = c.y
            c.vy += Self.gravity * dt
            c.vx *= max(0, 1 - 1.5 * dt)
            c.x += c.vx * dt
            c.y += c.vy * dt
            if c.x < 0 || c.x > size.width || c.y > size.height + 10 { continue }
            if depositOnLedge(c, prevY: py) { continue }
            let col = Int(c.x / colW)
            if col >= 0, col < heights.count, c.y >= gy - heights[col] - 1 {
                if cfg.accum > 0 { land(col: col, amount: 0.9 * cfg.accum) }
                continue
            }
            keep.append(c)
        }
        crumbs = keep
    }

    private func depositOnLedge(_ c: Crumb, prevY: CGFloat) -> Bool {
        for k in ledges.indices {
            let L = ledges[k]
            guard c.x >= L.rect.minX, c.x < L.rect.maxX else { continue }
            let col = Int((c.x - L.rect.minX) / colW)
            guard col < L.heights.count else { continue }
            let surface = L.rect.minY - L.heights[col]
            guard prevY <= surface + 1, c.y >= surface, L.visible(c.x) else { continue }
            let n = L.heights.count
            for (dc, v) in [(0, 0.45), (-1, 0.15), (1, 0.15)] as [(Int, CGFloat)] {
                let i = col + dc
                if i >= 0, i < n { ledges[k].heights[i] = min(ledgeMax, ledges[k].heights[i] + v) }
            }
            return true
        }
        return false
    }

    private func landOnLedge(_ f: Flake, prevY: CGFloat) -> Bool {
        for k in ledges.indices {
            let L = ledges[k]
            guard f.x >= L.rect.minX, f.x < L.rect.maxX else { continue }
            let col = Int((f.x - L.rect.minX) / colW)
            guard col < L.heights.count else { continue }
            let surface = L.rect.minY - L.heights[col]
            // снежинка была выше кромки окна и достигла сугроба (не пролетает сквозь при просадке кадров)
            guard f.y >= surface - 1, prevY < L.rect.minY + 2, L.visible(f.x) else { continue }
            if cfg.accum > 0 {
                let n = L.heights.count
                let taper = min(1, CGFloat(min(col, n - 1 - col) + 1) / 5)
                let r = (0.55 + f.z * 1.9) * cfg.flakeSize * f.s
                let amount = (0.9 + r) * 1.2 * cfg.accum * 0.6 * taper
                func add(_ c: Int, _ v: CGFloat) {
                    guard c >= 0, c < n else { return }
                    ledges[k].heights[c] = min(ledgeMax, ledges[k].heights[c] + v)
                }
                add(col, amount * 0.5); add(col - 1, amount * 0.2); add(col + 1, amount * 0.2)
            }
            return true
        }
        return false
    }

    /// Холмы и передний край снега не меняются между кадрами — строим пути заранее.
    private func buildStaticPaths() {
        let W = size.width
        let H = size.height

        func hill(_ h: (CGFloat) -> CGFloat) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: H))
            var x: CGFloat = 0
            while x <= W + 8 {
                p.addLine(to: CGPoint(x: x, y: H - h(x)))
                x += 8
            }
            p.addLine(to: CGPoint(x: W + 8, y: H))
            p.closeSubpath()
            return p
        }

        hillFar = hill { x in
            15 + 5 * sin(x * 0.004) + 3 * sin(x * 0.013 + 1)
        }
        hillNear = hill { x in
            10 + 3 * sin(x * 0.007 + 2) + 2 * sin(x * 0.021)
        }

        let gy = groundY
        var lip = Path()
        lip.move(to: CGPoint(x: 0, y: H + 2))
        var x: CGFloat = 0
        while x <= W + 6 {
            lip.addLine(to: CGPoint(x: x, y: gy - 1.5 + 1.5 * sin(x * 0.045)))
            x += 6
        }
        lip.addLine(to: CGPoint(x: W + 6, y: H + 2))
        lip.closeSubpath()
        lipPath = lip
    }

    // MARK: - Tractor

    private func resetTractor() {
        dir = 1
        tx = -offscreenMargin
        carried = 0
        pause = 0
    }

    private func stepTractor(_ dt: CGFloat) {
        guard cfg.tractorOn else { resetTractor(); return }
        if pause > 0 { pause -= dt; return }

        let prevBlade = bladeX
        let step = cfg.tractorSpeed * dt
        tx += dir * step
        wheelAngle += step / (36 * scale)

        clear(prevBlade, bladeX)
        if cfg.plow { plow(prevBlade, bladeX) }

        let m = offscreenMargin
        if dir > 0, tx > size.width + m {
            dir = -1; carried = 0; pause = 2
        } else if dir < 0, tx < -m {
            dir = 1; carried = 0; pause = 2
        }
    }

    private func clear(_ a: CGFloat, _ b: CGFloat) {
        let lo = max(0, Int(min(a, b) / colW) - 1)
        let hi = min(heights.count - 1, Int(max(a, b) / colW) + 1)
        guard lo <= hi else { return }
        for c in lo...hi {
            carried = min(6000, carried + heights[c] * colW)
            heights[c] = 0
        }
    }

    // MARK: - Snowmen

    /// Положение курсора в координатах этого экрана (начало — левый верхний угол).
    /// Разрешение на мониторинг ввода не нужно — читается только позиция.
    private func mouseInScene() -> CGPoint? {
        guard let s = screen else { return nil }
        let m = NSEvent.mouseLocation
        guard s.frame.contains(m) else { return nil }
        return CGPoint(x: m.x - s.frame.minX, y: s.frame.maxY - m.y)
    }

    /// Центры и радиусы первых `count` шаров снеговика (снизу вверх).
    func snowmanBalls(count: Int) -> [(y: CGFloat, r: CGFloat)] {
        var out: [(y: CGFloat, r: CGFloat)] = []
        var top = groundY + 2
        for i in 0..<min(max(count, 0), SnowScene.ballRadii.count) {
            let r = SnowScene.ballRadii[i]
            let cy = top - r
            out.append((y: cy, r: r))
            top = cy - r + 6
        }
        return out
    }

    /// Курсор у земли и движется — катится ком и растёт, забирая снег из сугроба.
    /// Остановился (или ушёл с сугроба) — ком ложится на место.
    private func stepSculpt(_ dt: CGFloat) {
        for i in snowmen.indices where snowmen[i].pop < 1 {
            snowmen[i].pop = min(1, snowmen[i].pop + dt * 3.5)
        }
        guard cfg.sculpt, !heights.isEmpty, let m = mouseInScene() else {
            finishRoller(); lastMouseX = nil; return
        }
        let last = heights.count - 1
        let col = min(last, max(0, Int(m.x / colW)))
        guard m.y >= groundY - heights[col] - 12, m.y <= size.height else {
            finishRoller(); lastMouseX = nil; return
        }
        guard let px = lastMouseX else { lastMouseX = m.x; return }
        lastMouseX = m.x
        let dx = m.x - px
        if abs(dx) < 0.5 {
            if roller != nil {
                sculptIdle += dt
                if sculptIdle > 0.45 { finishRoller() }
            }
            return
        }
        sculptIdle = 0
        var r = roller ?? Roller(x: m.x, r: 3, angle: 0)
        let a = min(last, max(0, Int(min(px, m.x) / colW)))
        let b = min(last, max(0, Int(max(px, m.x) / colW)))
        var gathered: CGFloat = 0
        for c in a...b {
            let t = min(heights[c], 0.5)
            heights[c] -= t
            gathered += t
        }
        r.r = min(SnowScene.rollerMax, r.r + gathered * 0.3)
        r.x = m.x
        r.angle += dx / max(r.r, 4)
        roller = r
    }

    /// Ком кладётся: на недостроенного снеговика рядом (до 70 px) или как основание нового.
    private func finishRoller() {
        guard let r = roller else { return }
        roller = nil
        sculptIdle = 0
        guard r.r >= 8 else { return }    // слишком маленький комок не считается

        var best: Int?
        for i in snowmen.indices where snowmen[i].balls < 3 && abs(snowmen[i].x - r.x) < 70 {
            if best == nil || abs(snowmen[i].x - r.x) < abs(snowmen[best!].x - r.x) { best = i }
        }
        if let i = best {
            snowmen[i].balls += 1
            snowmen[i].pop = 0
            return
        }
        let x = min(size.width - 26, max(26, r.x))
        // новое основание не ставим вплотную к другому снеговику
        if snowmen.contains(where: { abs($0.x - x) < 36 }) { return }
        if snowmen.count >= 10 {
            crumble(snowmen[0], push: 0)
            snowmen.removeFirst()
        }
        snowmen.append(Snowman(id: nextSnowmanId, x: x, balls: 1, pop: 0))
        nextSnowmanId += 1
    }

    /// Снеговик рассыпается на комочки, которые падают на землю.
    private func crumble(_ m: Snowman, push: CGFloat) {
        var top = groundY + 2
        for i in 0..<min(m.balls, SnowScene.ballRadii.count) {
            let r = SnowScene.ballRadii[i]
            let cy = top - r
            top = cy - r + 6
            for _ in 0..<10 {
                guard crumbs.count < 900 else { return }
                crumbs.append(Crumb(
                    x: m.x + CGFloat.random(in: -r...r) * 0.8,
                    y: cy + CGFloat.random(in: -r...r) * 0.8,
                    vx: push * CGFloat.random(in: 10...110) + CGFloat.random(in: -30...30),
                    vy: CGFloat.random(in: -140 ... -20),
                    r: CGFloat.random(in: 1.2...2.6)))
            }
        }
    }

    /// Клик по снеговику — он разваливается на комки, которые летят в сторону от места клика.
    private func handleClick() {
        guard Settings.shared.overlayVisible, !snowmen.isEmpty, let p = mouseInScene() else { return }
        for i in snowmen.indices.reversed() {
            let m = snowmen[i]
            let balls = snowmanBalls(count: m.balls)
            guard let topBall = balls.last else { continue }
            let hatExtra: CGFloat = m.balls >= 3 ? 14 : 0
            let topY = topBall.y - topBall.r - hatExtra
            let halfW = (balls.first?.r ?? 20) + 6
            guard abs(p.x - m.x) <= halfW, p.y >= topY, p.y <= size.height else { continue }
            crumble(m, push: m.x >= p.x ? 1 : -1)
            snowmen.remove(at: i)
            return
        }
    }

    /// Ковш трактора сносит снеговиков на своём пути.
    private func plow(_ a: CGFloat, _ b: CGFloat) {
        guard !snowmen.isEmpty else { return }
        let lo = min(a, b) - 18
        let hi = max(a, b) + 18
        var keep: [Snowman] = []
        for m in snowmen {
            if m.x >= lo && m.x <= hi { crumble(m, push: dir) } else { keep.append(m) }
        }
        snowmen = keep
    }
}
