import SwiftUI

struct SnowView: View {
    let scene: SnowScene
    @ObservedObject private var settings = Settings.shared

    var body: some View {
        // minimumInterval — не рисуем чаще, чем нужно (вместо 60/120 кадров/с дисплея)
        TimelineView(.animation(minimumInterval: settings.frameInterval,
                                paused: !settings.overlayVisible)) { timeline in
            Canvas { context, size in
                guard settings.overlayVisible else { return }
                scene.update(timeline.date.timeIntervalSinceReferenceDate, size: size)
                scene.draw(context)
            }
        }
        .ignoresSafeArea()
        .background(Color.clear)
    }
}

// MARK: - Helpers

private func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
    Color(red: r, green: g, blue: b)
}

private func hash(_ n: CGFloat) -> CGFloat {
    let v = sin(n * 12.9898) * 43758.5453
    return v - floor(v)
}

private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

// MARK: - Tractor skins

/// Скин трактора: не только цвет, но и «дизайн» — украшение на крыше, узор на капоте,
/// водитель, цвет ковша, гирлянды и фары.
struct TractorSkin: Identifiable {
    enum Roof { case beacon, tree, antlers, tophat }
    enum Pattern { case none, stripes, icing, spots, buttons }
    enum Driver { case santa, elf, snowman }
    /// Вид техники: у каждого свой рисунок, а не просто другой цвет.
    enum Kind {
        case tractor, sleigh, snowmobile, train, snowcat

        /// Значок на образце в настройках
        var symbol: String {
            switch self {
            case .tractor:    return "truck.box.fill"
            case .sleigh:     return "gift.fill"
            case .snowmobile: return "figure.skiing.downhill"
            case .train:      return "tram.fill"
            case .snowcat:    return "gearshape.2.fill"
            }
        }
    }

    let id: String
    let nameKey: TextKey
    /// Название на текущем языке интерфейса
    var name: String { localized(nameKey) }
    let light: Color        // светлый тон корпуса
    let mid: Color          // основной цвет
    let dark: Color         // тень
    let chassisTop: Color
    let chassisBottom: Color
    let deep: Color         // контуры и крылья
    let suit: Color         // одежда водителя
    let rim: Color          // диски колёс
    let blade: [Color]      // ковш: светлый, средний, тёмный
    let bulbs: [Color]      // лампочки гирлянды
    let beam: Color         // луч и свечение фары
    let headlight: Color    // сама фара
    let roof: Roof
    let pattern: Pattern
    let driver: Driver
    var kind: Kind = .tractor

    private static let yellowBlade = [rgb(1.0, 0.92, 0.40), rgb(0.96, 0.72, 0.10), rgb(0.68, 0.42, 0.04)]
    private static let classicBulbs = [rgb(1, 0.2, 0.2), rgb(1, 0.85, 0.2), rgb(0.3, 0.9, 0.4), rgb(0.3, 0.6, 1.0)]
    private static let warmBeam = Color.yellow
    private static let warmLight = rgb(1, 0.97, 0.6)

    static let all: [TractorSkin] = [
        // Классика: красный трактор с Сантой и мигалкой
        TractorSkin(id: "classic", nameKey: .skinClassic,
                    light: rgb(1.0, 0.40, 0.36), mid: rgb(0.85, 0.12, 0.13), dark: rgb(0.50, 0.03, 0.06),
                    chassisTop: rgb(0.70, 0.07, 0.09), chassisBottom: rgb(0.35, 0.03, 0.05),
                    deep: rgb(0.55, 0.05, 0.07), suit: rgb(0.88, 0.10, 0.12), rim: rgb(0.97, 0.78, 0.12),
                    blade: TractorSkin.yellowBlade, bulbs: TractorSkin.classicBulbs,
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .santa),
        // Ёлочный: зелёный, на крыше наряженная ёлка, за рулём эльф
        TractorSkin(id: "forest", nameKey: .skinForest,
                    light: rgb(0.45, 0.85, 0.50), mid: rgb(0.10, 0.55, 0.25), dark: rgb(0.03, 0.28, 0.12),
                    chassisTop: rgb(0.08, 0.45, 0.20), chassisBottom: rgb(0.02, 0.20, 0.08),
                    deep: rgb(0.03, 0.30, 0.12), suit: rgb(0.80, 0.12, 0.15), rim: rgb(0.90, 0.15, 0.15),
                    blade: [rgb(1.0, 0.45, 0.40), rgb(0.85, 0.15, 0.15), rgb(0.50, 0.05, 0.08)],
                    bulbs: [rgb(1, 0.25, 0.25), rgb(1, 0.85, 0.25), rgb(1, 1, 1)],
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .tree, pattern: .none, driver: .elf),
        // Ледяной: голубой, за рулём снеговик
        TractorSkin(id: "ice", nameKey: .skinIce,
                    light: rgb(0.65, 0.90, 1.0), mid: rgb(0.20, 0.55, 0.90), dark: rgb(0.08, 0.25, 0.55),
                    chassisTop: rgb(0.15, 0.45, 0.80), chassisBottom: rgb(0.05, 0.18, 0.40),
                    deep: rgb(0.06, 0.22, 0.50), suit: rgb(0.93, 0.97, 1.0), rim: rgb(0.92, 0.97, 1.0),
                    blade: [rgb(0.88, 0.97, 1.0), rgb(0.55, 0.80, 0.96), rgb(0.30, 0.55, 0.82)],
                    bulbs: [rgb(1, 1, 1), rgb(0.6, 0.9, 1.0), rgb(0.4, 0.7, 1.0)],
                    beam: rgb(0.7, 0.9, 1.0), headlight: rgb(0.9, 0.98, 1.0),
                    roof: .beacon, pattern: .none, driver: .snowman),
        // Золотой: с цилиндром на крыше и серебряным ковшом
        TractorSkin(id: "gold", nameKey: .skinGold,
                    light: rgb(1.0, 0.92, 0.55), mid: rgb(0.92, 0.70, 0.15), dark: rgb(0.60, 0.38, 0.04),
                    chassisTop: rgb(0.80, 0.58, 0.10), chassisBottom: rgb(0.42, 0.26, 0.03),
                    deep: rgb(0.50, 0.32, 0.04), suit: rgb(0.85, 0.10, 0.12), rim: rgb(0.85, 0.12, 0.13),
                    blade: [rgb(0.97, 0.97, 0.99), rgb(0.72, 0.74, 0.80), rgb(0.45, 0.47, 0.54)],
                    bulbs: [rgb(1, 0.9, 0.4), rgb(1, 1, 0.8), rgb(1, 0.7, 0.2)],
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .tophat, pattern: .none, driver: .santa),
        // Конфетный: розовый в белую полоску, за рулём эльф
        TractorSkin(id: "candy", nameKey: .skinCandy,
                    light: rgb(1.0, 0.70, 0.85), mid: rgb(0.95, 0.35, 0.65), dark: rgb(0.60, 0.12, 0.38),
                    chassisTop: rgb(0.85, 0.25, 0.55), chassisBottom: rgb(0.45, 0.08, 0.28),
                    deep: rgb(0.55, 0.10, 0.35), suit: rgb(0.30, 0.80, 0.70), rim: rgb(0.55, 0.95, 0.85),
                    blade: [rgb(0.82, 1.0, 0.93), rgb(0.45, 0.90, 0.75), rgb(0.20, 0.60, 0.50)],
                    bulbs: [rgb(1, 0.6, 0.8), rgb(0.6, 1, 0.9), rgb(1, 0.95, 0.5), rgb(0.7, 0.7, 1)],
                    beam: rgb(1.0, 0.8, 0.9), headlight: rgb(1, 0.95, 0.97),
                    roof: .beacon, pattern: .stripes, driver: .elf),
        // Пряничный: глазурь по капоту, разноцветные леденцы-лампочки
        TractorSkin(id: "gingerbread", nameKey: .skinGingerbread,
                    light: rgb(0.92, 0.70, 0.45), mid: rgb(0.70, 0.43, 0.22), dark: rgb(0.40, 0.22, 0.10),
                    chassisTop: rgb(0.60, 0.36, 0.18), chassisBottom: rgb(0.30, 0.16, 0.07),
                    deep: rgb(0.35, 0.19, 0.08), suit: rgb(0.85, 0.15, 0.20), rim: rgb(1.0, 0.95, 0.85),
                    blade: [rgb(1.0, 0.98, 0.90), rgb(0.93, 0.86, 0.70), rgb(0.70, 0.60, 0.42)],
                    bulbs: [rgb(1, 0.3, 0.4), rgb(0.4, 0.9, 0.5), rgb(1, 0.85, 0.3), rgb(0.5, 0.6, 1)],
                    beam: rgb(1.0, 0.9, 0.6), headlight: rgb(1, 0.97, 0.8),
                    roof: .beacon, pattern: .icing, driver: .elf),
        // Олень: рога на крыше и красный нос-фара
        TractorSkin(id: "reindeer", nameKey: .skinReindeer,
                    light: rgb(0.85, 0.65, 0.45), mid: rgb(0.60, 0.38, 0.22), dark: rgb(0.32, 0.18, 0.09),
                    chassisTop: rgb(0.50, 0.30, 0.17), chassisBottom: rgb(0.26, 0.14, 0.07),
                    deep: rgb(0.30, 0.16, 0.08), suit: rgb(0.85, 0.10, 0.12), rim: rgb(0.95, 0.85, 0.60),
                    blade: TractorSkin.yellowBlade, bulbs: TractorSkin.classicBulbs,
                    beam: rgb(1.0, 0.25, 0.25), headlight: rgb(1.0, 0.25, 0.22),
                    roof: .antlers, pattern: .spots, driver: .santa),
        // Снеговик: белый с «пуговицами», цилиндр, ковш-морковка
        TractorSkin(id: "snowman", nameKey: .skinSnowman,
                    light: rgb(1.0, 1.0, 1.0), mid: rgb(0.90, 0.94, 0.99), dark: rgb(0.60, 0.70, 0.85),
                    chassisTop: rgb(0.78, 0.86, 0.96), chassisBottom: rgb(0.50, 0.60, 0.78),
                    deep: rgb(0.45, 0.57, 0.78), suit: rgb(0.93, 0.97, 1.0), rim: rgb(1.0, 0.60, 0.15),
                    blade: [rgb(1.0, 0.78, 0.38), rgb(0.95, 0.50, 0.10), rgb(0.65, 0.30, 0.04)],
                    bulbs: [rgb(0.9, 0.2, 0.2), rgb(0.2, 0.7, 0.3), rgb(1, 0.85, 0.2)],
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .tophat, pattern: .buttons, driver: .snowman),
        // Ночной: неоновый
        TractorSkin(id: "night", nameKey: .skinNight,
                    light: rgb(0.45, 0.40, 0.70), mid: rgb(0.20, 0.17, 0.38), dark: rgb(0.07, 0.06, 0.16),
                    chassisTop: rgb(0.17, 0.14, 0.32), chassisBottom: rgb(0.05, 0.04, 0.12),
                    deep: rgb(0.05, 0.04, 0.14), suit: rgb(0.45, 0.30, 0.85), rim: rgb(0.30, 0.95, 1.0),
                    blade: [rgb(0.65, 1.0, 1.0), rgb(0.20, 0.80, 0.95), rgb(0.05, 0.40, 0.60)],
                    bulbs: [rgb(0.3, 1, 1), rgb(1, 0.3, 0.9), rgb(0.6, 0.4, 1)],
                    beam: rgb(0.4, 0.9, 1.0), headlight: rgb(0.8, 1.0, 1.0),
                    roof: .beacon, pattern: .none, driver: .santa),
        // ---- Другая техника ----
        // Сани Деда Мороза: красные с золотыми полозьями, мешок и подарки
        TractorSkin(id: "sleigh", nameKey: .skinSleigh,
                    light: rgb(1.0, 0.40, 0.36), mid: rgb(0.85, 0.12, 0.13), dark: rgb(0.50, 0.03, 0.06),
                    chassisTop: rgb(0.70, 0.07, 0.09), chassisBottom: rgb(0.35, 0.03, 0.05),
                    deep: rgb(0.55, 0.05, 0.07), suit: rgb(0.88, 0.10, 0.12), rim: rgb(0.97, 0.78, 0.12),
                    blade: TractorSkin.yellowBlade, bulbs: TractorSkin.classicBulbs,
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .santa, kind: .sleigh),
        // Снежные сани: ледяные, за «рулём» снеговик
        TractorSkin(id: "snowsleigh", nameKey: .skinSnowSleigh,
                    light: rgb(0.92, 0.98, 1.0), mid: rgb(0.60, 0.82, 0.97), dark: rgb(0.30, 0.55, 0.85),
                    chassisTop: rgb(0.50, 0.72, 0.92), chassisBottom: rgb(0.25, 0.45, 0.75),
                    deep: rgb(0.20, 0.42, 0.72), suit: rgb(0.93, 0.97, 1.0), rim: rgb(0.80, 0.86, 0.93),
                    blade: [rgb(0.88, 0.97, 1.0), rgb(0.55, 0.80, 0.96), rgb(0.30, 0.55, 0.82)],
                    bulbs: [rgb(1, 1, 1), rgb(0.6, 0.9, 1.0), rgb(0.4, 0.7, 1.0)],
                    beam: rgb(0.7, 0.9, 1.0), headlight: rgb(0.9, 0.98, 1.0),
                    roof: .beacon, pattern: .none, driver: .snowman, kind: .sleigh),
        // Снегоход: оранжевый, эльф за рулём
        TractorSkin(id: "snowmobile", nameKey: .skinSnowmobile,
                    light: rgb(1.0, 0.72, 0.35), mid: rgb(0.96, 0.46, 0.08), dark: rgb(0.55, 0.20, 0.02),
                    chassisTop: rgb(0.85, 0.38, 0.06), chassisBottom: rgb(0.45, 0.16, 0.02),
                    deep: rgb(0.50, 0.18, 0.02), suit: rgb(0.30, 0.75, 0.40), rim: rgb(0.97, 0.97, 1.0),
                    blade: [rgb(0.97, 0.97, 0.99), rgb(0.72, 0.74, 0.80), rgb(0.45, 0.47, 0.54)],
                    bulbs: TractorSkin.classicBulbs,
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .elf, kind: .snowmobile),
        // Неоновый снегоход
        TractorSkin(id: "neonmobile", nameKey: .skinNeonMobile,
                    light: rgb(0.45, 0.40, 0.70), mid: rgb(0.20, 0.17, 0.38), dark: rgb(0.07, 0.06, 0.16),
                    chassisTop: rgb(0.17, 0.14, 0.32), chassisBottom: rgb(0.05, 0.04, 0.12),
                    deep: rgb(0.05, 0.04, 0.14), suit: rgb(0.45, 0.30, 0.85), rim: rgb(0.30, 0.95, 1.0),
                    blade: [rgb(0.65, 1.0, 1.0), rgb(0.20, 0.80, 0.95), rgb(0.05, 0.40, 0.60)],
                    bulbs: [rgb(0.3, 1, 1), rgb(1, 0.3, 0.9), rgb(0.6, 0.4, 1)],
                    beam: rgb(0.4, 0.9, 1.0), headlight: rgb(0.8, 1.0, 1.0),
                    roof: .beacon, pattern: .none, driver: .santa, kind: .snowmobile),
        // Паровозик: зелёный с золотыми поясами и красным ковшом
        TractorSkin(id: "train", nameKey: .skinTrain,
                    light: rgb(0.45, 0.85, 0.50), mid: rgb(0.10, 0.55, 0.25), dark: rgb(0.03, 0.28, 0.12),
                    chassisTop: rgb(0.30, 0.30, 0.34), chassisBottom: rgb(0.10, 0.10, 0.13),
                    deep: rgb(0.03, 0.30, 0.12), suit: rgb(0.80, 0.12, 0.15), rim: rgb(0.97, 0.78, 0.12),
                    blade: [rgb(1.0, 0.45, 0.40), rgb(0.85, 0.15, 0.15), rgb(0.50, 0.05, 0.08)],
                    bulbs: TractorSkin.classicBulbs,
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .elf, kind: .train),
        // Чёрный экспресс с красными поясами, машинист-снеговик
        TractorSkin(id: "express", nameKey: .skinExpress,
                    light: rgb(0.55, 0.55, 0.62), mid: rgb(0.22, 0.22, 0.27), dark: rgb(0.08, 0.08, 0.11),
                    chassisTop: rgb(0.25, 0.25, 0.30), chassisBottom: rgb(0.08, 0.08, 0.10),
                    deep: rgb(0.05, 0.05, 0.08), suit: rgb(0.93, 0.97, 1.0), rim: rgb(0.90, 0.15, 0.15),
                    blade: [rgb(1.0, 0.92, 0.55), rgb(0.92, 0.70, 0.15), rgb(0.60, 0.38, 0.04)],
                    bulbs: [rgb(1, 0.9, 0.4), rgb(1, 1, 0.8), rgb(1, 0.7, 0.2)],
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .snowman, kind: .train),
        // Ратрак: оранжевый на гусеницах, Санта в кабине
        TractorSkin(id: "snowcat", nameKey: .skinSnowcat,
                    light: rgb(1.0, 0.70, 0.30), mid: rgb(0.95, 0.42, 0.08), dark: rgb(0.55, 0.20, 0.03),
                    chassisTop: rgb(0.80, 0.35, 0.06), chassisBottom: rgb(0.40, 0.14, 0.02),
                    deep: rgb(0.50, 0.18, 0.03), suit: rgb(0.88, 0.10, 0.12), rim: rgb(0.20, 0.20, 0.24),
                    blade: [rgb(0.97, 0.97, 0.99), rgb(0.72, 0.74, 0.80), rgb(0.45, 0.47, 0.54)],
                    bulbs: [rgb(1, 0.9, 0.4), rgb(1, 1, 0.8), rgb(1, 0.7, 0.2)],
                    beam: TractorSkin.warmBeam, headlight: TractorSkin.warmLight,
                    roof: .beacon, pattern: .none, driver: .santa, kind: .snowcat),
        // Арктика: бирюзовый ратрак с оранжевым ковшом
        TractorSkin(id: "arctic", nameKey: .skinArctic,
                    light: rgb(0.50, 0.92, 0.88), mid: rgb(0.10, 0.62, 0.64), dark: rgb(0.03, 0.30, 0.36),
                    chassisTop: rgb(0.08, 0.50, 0.52), chassisBottom: rgb(0.02, 0.22, 0.26),
                    deep: rgb(0.03, 0.30, 0.34), suit: rgb(0.85, 0.15, 0.20), rim: rgb(1.0, 0.60, 0.15),
                    blade: [rgb(1.0, 0.78, 0.38), rgb(0.95, 0.50, 0.10), rgb(0.65, 0.30, 0.04)],
                    bulbs: [rgb(1, 1, 1), rgb(0.6, 0.9, 1.0), rgb(1, 0.7, 0.3)],
                    beam: rgb(0.7, 0.95, 1.0), headlight: rgb(0.9, 1.0, 1.0),
                    roof: .beacon, pattern: .none, driver: .elf, kind: .snowcat)
    ]

    static func named(_ id: String) -> TractorSkin {
        all.first { $0.id == id } ?? all[0]
    }
}

// MARK: - Drawing

extension SnowScene {
    func draw(_ context: GraphicsContext) {
        guard size.width > 1 else { return }

        let showTractor = cfg.tractorOn && tractorVisible

        drawFlakes(context, near: false)   // дальние снежинки — за всем
        drawHills(context)
        drawGround(context)
        drawSnowmen(context)
        if showTractor {
            drawPile(context)
            drawVehicle(context)
        }
        drawLip(context)
        if showTractor { drawShadow(context) }
        drawSparkles(context)
        drawLedges(context)                // снег на окнах
        drawFlakes(context, near: true)    // ближние — поверх трактора
    }

    // MARK: Flakes

    /// Три «глубины» снега:
    /// • дальние и самые мелкие — точки;
    /// • средние — кристаллы (шестилучевые звёздочки трёх форм), которые вращаются и кувыркаются;
    /// • самые близкие — расфокусированные мягкие пятна, как на фотографии.
    /// Всё группируется в несколько путей, чтобы не делать по вызову отрисовки на каждую снежинку.
    private func drawFlakes(_ ctx: GraphicsContext, near: Bool) {
        guard activeCount > 0 else { return }

        var dots = [Path](repeating: Path(), count: 3)
        var crystals = [Path](repeating: Path(), count: 2)
        var blurOuter = Path()
        var blurMid = Path()
        var blurCore = Path()

        for i in 0..<activeCount {
            let f = flakes[i]
            if (f.z > 0.45) != near { continue }
            let r = (0.55 + f.z * 1.9) * cfg.flakeSize * f.s

            if f.z < 0.6 {
                let b = near ? 0 : min(2, Int(f.z / 0.45 * 3))
                dots[b].addEllipse(in: CGRect(x: f.x - r, y: f.y - r, width: r * 2, height: r * 2))
            } else if f.z < 0.88 {
                addCrystal(to: &crystals[f.z < 0.75 ? 0 : 1], f, arm: r * 3.2)
            } else {
                for (path, k) in [(0, CGFloat(2.4)), (1, 1.5), (2, 0.9)] {
                    let rr = r * k
                    let rect = CGRect(x: f.x - rr, y: f.y - rr, width: rr * 2, height: rr * 2)
                    if path == 0 { blurOuter.addEllipse(in: rect) }
                    else if path == 1 { blurMid.addEllipse(in: rect) }
                    else { blurCore.addEllipse(in: rect) }
                }
            }
        }

        let white = rgb(0.97, 0.99, 1.0)
        for b in 0..<3 where !dots[b].isEmpty {
            let z: CGFloat = near ? 0.52 : (CGFloat(b) + 0.5) / 3 * 0.45
            ctx.fill(dots[b], with: .color(white.opacity(0.30 + 0.65 * Double(z))))
        }

        // Кристаллы: тонкая голубоватая подложка + белая линия сверху — видно и на светлом фоне
        let under = rgb(0.50, 0.66, 0.90)
        for b in 0..<2 where !crystals[b].isEmpty {
            let lw: CGFloat = b == 0 ? 0.9 : 1.2
            ctx.stroke(crystals[b], with: .color(under.opacity(0.30)),
                       style: StrokeStyle(lineWidth: lw + 1.4, lineCap: .round, lineJoin: .round))
            ctx.stroke(crystals[b], with: .color(white.opacity(b == 0 ? 0.62 : 0.85)),
                       style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
        }

        if !blurOuter.isEmpty {
            ctx.fill(blurOuter, with: .color(rgb(0.80, 0.88, 1.0).opacity(0.10)))
            ctx.fill(blurMid, with: .color(white.opacity(0.14)))
            ctx.fill(blurCore, with: .color(white.opacity(0.22)))
        }
    }

    /// Кристаллик: шесть лучей с боковыми веточками, форма зависит от снежинки (звезда, дендрит,
    /// пластинка с шестигранником). Вращается в своей плоскости, а проекция сплющивается вдоль
    /// оси кувыркания — так выглядит настоящая снежинка, падающая в воздухе.
    private func addCrystal(to p: inout Path, _ f: SnowScene.Flake, arm R: CGFloat) {
        let rot = f.phase + time * f.spin
        let axis = f.phase * 1.7 + time * f.spin * 0.35
        let tilt = 0.4 + 0.6 * abs(cos(time * 0.8 * abs(f.spin) + f.phase * 2.3))
        let ca = cos(axis), sa = sin(axis)
        let shape = Int(f.phase * 10) % 3

        func P(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            let vv = v * tilt
            return CGPoint(x: f.x + u * ca - vv * sa, y: f.y + u * sa + vv * ca)
        }

        // (где на луче, длина веточки) — в долях длины луча
        let twigs: [(CGFloat, CGFloat)]
        switch shape {
        case 0:  twigs = [(0.55, 0.38)]
        case 1:  twigs = [(0.38, 0.30), (0.68, 0.26)]
        default: twigs = [(0.78, 0.20)]
        }

        for k in 0..<6 {
            let th = rot + CGFloat(k) * CGFloat.pi / 3
            let ct = cos(th), st = sin(th)
            p.move(to: P(0, 0))
            p.addLine(to: P(ct * R, st * R))
            for (at, len) in twigs {
                let bx = ct * R * at, by = st * R * at
                for side in [CGFloat(-1), CGFloat(1)] {
                    let a2 = th + side * CGFloat.pi / 3
                    p.move(to: P(bx, by))
                    p.addLine(to: P(bx + cos(a2) * R * len, by + sin(a2) * R * len))
                }
            }
        }
        if shape == 2 {
            for k in 0...6 {
                let th = rot + CGFloat(k) * CGFloat.pi / 3
                let pt = P(cos(th) * R * 0.42, sin(th) * R * 0.42)
                if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
        }
    }

    // MARK: Ground

    private func drawHills(_ ctx: GraphicsContext) {
        ctx.fill(hillFar, with: .color(rgb(0.76, 0.86, 0.97).opacity(0.85)))
        ctx.fill(hillNear, with: .color(rgb(0.88, 0.94, 1.0).opacity(0.95)))
    }

    private func groundPath() -> Path {
        let gy = groundY
        var p = Path()
        p.move(to: CGPoint(x: 0, y: size.height + 2))
        for (i, h) in heights.enumerated() {
            p.addLine(to: CGPoint(x: CGFloat(i) * colW, y: gy - h))
        }
        p.addLine(to: CGPoint(x: CGFloat(heights.count - 1) * colW, y: size.height + 2))
        p.closeSubpath()
        return p
    }

    private func drawGround(_ ctx: GraphicsContext) {
        // Путь строится один раз: тень-кромка — это тот же путь, сдвинутый на 2.5 px вниз
        let path = groundPath()

        var shade = ctx
        shade.translateBy(x: 0, y: 2.5)
        shade.fill(path, with: .color(rgb(0.62, 0.76, 0.92)))

        let top = groundY - cfg.maxHeight
        ctx.fill(
            path,
            with: .linearGradient(
                Gradient(colors: [rgb(1, 1, 1), rgb(0.93, 0.97, 1.0), rgb(0.80, 0.89, 0.98)]),
                startPoint: CGPoint(x: 0, y: top),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    /// Снег на окнах: «сыпучая» шапка — неровный гребень, мягкое свечение кромки,
    /// искрящиеся крупинки сверху и голубоватые вкрапления внутри.
    private func drawLedges(_ ctx: GraphicsContext) {
        var grains = Path()
        var specks = Path()
        for L in ledges {
            let n = L.heights.count
            let maxH = L.heights.max() ?? 0
            guard maxH > 0.3 else { continue }
            let y0 = L.rect.minY
            let seed = CGFloat(L.id % 97)

            func h(_ x: CGFloat) -> CGFloat {
                let c = min(n - 1, max(0, Int((x - L.rect.minX) / colW)))
                let base = L.heights[c]
                guard base > 0.3 else { return 0 }
                return base * (0.9 + 0.2 * hash(CGFloat(c) * 1.31 + seed))
            }

            var body = Path()
            var crest = Path()
            for seg in L.segs {
                let a = seg.lowerBound, b = seg.upperBound
                body.move(to: CGPoint(x: a, y: y0 + 1.5))
                crest.move(to: CGPoint(x: a, y: y0 - h(a)))
                var x = a
                while x < b {
                    let hh = h(x)
                    let y = y0 - hh
                    body.addLine(to: CGPoint(x: x, y: y))
                    crest.addLine(to: CGPoint(x: x, y: y))
                    if hh > 1.5 {
                        let g = hash(x * 0.37 + seed)
                        if g > 0.55 {
                            let d = 1.2 + g
                            grains.addEllipse(in: CGRect(x: x - d / 2, y: y - 0.8 - g * 1.6, width: d, height: d))
                        } else if g < 0.3 {
                            let yy = y0 - hh * (0.2 + 0.6 * hash(x * 2.3 + seed))
                            specks.addEllipse(in: CGRect(x: x, y: yy, width: 1.4, height: 1.4))
                        }
                    }
                    x += colW
                }
                let yb = y0 - h(b)
                body.addLine(to: CGPoint(x: b, y: yb))
                crest.addLine(to: CGPoint(x: b, y: yb))
                body.addLine(to: CGPoint(x: b, y: y0 + 1.5))
                body.closeSubpath()
            }

            // мягкая тень на окне под сугробом
            var shade = ctx
            shade.translateBy(x: 0, y: 3)
            shade.fill(body, with: .color(rgb(0.30, 0.45, 0.78).opacity(0.28)))
            // тело сугроба: белый сверху, холодный голубой у основания
            ctx.fill(body, with: .linearGradient(
                Gradient(colors: [rgb(1, 1, 1), rgb(0.95, 0.98, 1.0), rgb(0.82, 0.90, 0.99)]),
                startPoint: CGPoint(x: 0, y: y0 - maxH),
                endPoint: CGPoint(x: 0, y: y0 + 1.5)))
            // свечение и блик гребня
            ctx.stroke(crest, with: .color(rgb(1, 1, 1).opacity(0.28)), lineWidth: 3.5)
            ctx.stroke(crest, with: .color(rgb(1, 1, 1).opacity(0.95)), lineWidth: 1.2)
        }
        ctx.fill(specks, with: .color(rgb(0.60, 0.75, 0.93).opacity(0.40)))
        ctx.fill(grains, with: .color(rgb(1, 1, 1)))

        // осыпающиеся комочки
        if !crumbs.isEmpty {
            var p = Path()
            for c in crumbs {
                p.addEllipse(in: CGRect(x: c.x - c.r, y: c.y - c.r, width: c.r * 2, height: c.r * 2))
            }
            var sh = ctx
            sh.translateBy(x: 0.6, y: 0.8)
            sh.fill(p, with: .color(rgb(0.55, 0.70, 0.92).opacity(0.5)))
            ctx.fill(p, with: .color(rgb(1, 1, 1)))
        }
    }

    /// Передний край утоптанного снега — перекрывает низ колёс.
    private func drawLip(_ ctx: GraphicsContext) {
        let gy = groundY
        ctx.fill(
            lipPath,
            with: .linearGradient(
                Gradient(colors: [rgb(1, 1, 1), rgb(0.84, 0.91, 0.99)]),
                startPoint: CGPoint(x: 0, y: gy - 3),
                endPoint: CGPoint(x: 0, y: size.height)
            )
        )
    }

    private func drawSparkles(_ ctx: GraphicsContext) {
        guard !heights.isEmpty else { return }
        for i in 0..<40 {
            let x = hash(CGFloat(i)) * size.width
            let col = min(heights.count - 1, max(0, Int(x / colW)))
            let tw = pow(max(0, sin(time * 2.2 + CGFloat(i) * 1.7)), 6)
            if tw < 0.08 { continue }
            let y = groundY - heights[col] - 2
            let s = 2 + 3 * tw
            var p = Path()
            p.move(to: CGPoint(x: x - s, y: y)); p.addLine(to: CGPoint(x: x + s, y: y))
            p.move(to: CGPoint(x: x, y: y - s)); p.addLine(to: CGPoint(x: x, y: y + s))
            ctx.stroke(p, with: .color(rgb(0.45, 0.70, 1.0).opacity(Double(tw))), lineWidth: 1)
        }
    }

    // MARK: Snowmen

    private func drawSnowmen(_ ctx: GraphicsContext) {
        for m in snowmen { drawSnowman(ctx, m) }
        if let r = roller {
            let cy = groundY + 2 - r.r
            drawBall(ctx, x: r.x, y: cy, r: r.r, shadow: true)
            // «швы» на катящемся коме — видно, что он вращается
            for k in 0..<3 {
                let a = r.angle + CGFloat(k) * 2.1
                let px = r.x + cos(a) * r.r * 0.55
                let py = cy + sin(a) * r.r * 0.55
                ctx.fill(circle(px, py, max(0.8, r.r * 0.07)),
                         with: .color(rgb(0.62, 0.76, 0.94).opacity(0.7)))
            }
        }
    }

    private func drawBall(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, r: CGFloat, shadow: Bool) {
        if shadow {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r * 1.05, y: y + r - r * 0.16, width: r * 2.1, height: r * 0.34)),
                     with: .color(rgb(0.45, 0.60, 0.85).opacity(0.35)))
        }
        let body = circle(x, y, r)
        ctx.fill(body, with: .radialGradient(
            Gradient(colors: [rgb(1, 1, 1), rgb(0.91, 0.95, 1.0), rgb(0.70, 0.82, 0.96)]),
            center: CGPoint(x: x - r * 0.35, y: y - r * 0.4), startRadius: 0, endRadius: r * 1.5))
        ctx.stroke(body, with: .color(rgb(0.55, 0.70, 0.92).opacity(0.5)), lineWidth: 0.8)
    }

    private func drawSnowman(_ ctx: GraphicsContext, _ m: SnowScene.Snowman) {
        let base = snowmanBalls(count: m.balls)
        let e = 1 - pow(1 - m.pop, 3)
        let face: CGFloat = m.id % 2 == 0 ? 1 : -1
        let dark = Color(white: 0.12)

        var pos: [(y: CGFloat, r: CGFloat)] = []
        for (i, b) in base.enumerated() {
            var y = b.y
            var r = b.r
            if i == base.count - 1 {          // последний шар «садится» сверху
                y -= (1 - e) * 26
                r *= 0.65 + 0.35 * e
            }
            pos.append((y: y, r: r))
            drawBall(ctx, x: m.x, y: y, r: r, shadow: i == 0)
        }

        // пуговицы
        if pos.count >= 2 {
            let b = pos[1]
            for k in -1...1 {
                ctx.fill(circle(m.x, b.y + CGFloat(k) * b.r * 0.42, 1.8), with: .color(dark))
            }
        }
        guard m.balls >= 3, pos.count == 3 else { return }
        let mid = pos[1]
        let head = pos[2]

        // руки-веточки
        var arms = Path()
        for side in [-1, 1] as [CGFloat] {
            let sx = m.x + side * mid.r * 0.85
            let sy = mid.y - mid.r * 0.1
            let ex = m.x + side * (mid.r + 17)
            let ey = sy - 13
            arms.move(to: CGPoint(x: sx, y: sy))
            arms.addLine(to: CGPoint(x: ex, y: ey))
            let mx = (sx + ex) / 2
            let my = (sy + ey) / 2
            arms.move(to: CGPoint(x: mx, y: my))
            arms.addLine(to: CGPoint(x: mx + side * 3, y: my - 9))
        }
        ctx.stroke(arms, with: .color(rgb(0.42, 0.27, 0.13)),
                   style: StrokeStyle(lineWidth: 2, lineCap: .round))

        // шарф
        let hy = head.y + head.r * 0.78
        ctx.fill(Path(roundedRect: CGRect(x: m.x - head.r * 0.9, y: hy - 2.5, width: head.r * 1.8, height: 5), cornerRadius: 2.5),
                 with: .color(rgb(0.85, 0.12, 0.15)))
        ctx.fill(Path(roundedRect: CGRect(x: m.x - face * head.r * 0.5 - 2.5, y: hy, width: 5, height: 13), cornerRadius: 2),
                 with: .color(rgb(0.72, 0.08, 0.12)))

        // глаза, нос-морковка, улыбка
        for side in [-1, 1] as [CGFloat] {
            ctx.fill(circle(m.x + side * head.r * 0.36, head.y - head.r * 0.18, 1.5), with: .color(dark))
        }
        var nose = Path()
        nose.move(to: CGPoint(x: m.x, y: head.y - 1))
        nose.addLine(to: CGPoint(x: m.x + face * (head.r + 6), y: head.y + 2))
        nose.addLine(to: CGPoint(x: m.x, y: head.y + 3.5))
        nose.closeSubpath()
        ctx.fill(nose, with: .color(rgb(1.0, 0.55, 0.10)))
        for k in 0..<5 {
            let t = CGFloat(k) / 4
            let sx = m.x + (t - 0.5) * head.r * 1.1
            let sy = head.y + head.r * 0.45 - pow(2 * t - 1, 2) * 2.2
            ctx.fill(circle(sx, sy, 0.9), with: .color(dark))
        }

        // цилиндр
        let top = head.y - head.r
        ctx.fill(Path(roundedRect: CGRect(x: m.x - head.r * 0.58, y: top - 11, width: head.r * 1.16, height: 14), cornerRadius: 2),
                 with: .color(dark))
        ctx.fill(Path(CGRect(x: m.x - head.r * 0.58, y: top - 1, width: head.r * 1.16, height: 3)),
                 with: .color(rgb(0.85, 0.12, 0.15)))
        ctx.fill(Path(roundedRect: CGRect(x: m.x - head.r * 0.95, y: top + 2, width: head.r * 1.9, height: 3.5), cornerRadius: 1.5),
                 with: .color(dark))
    }

    // MARK: Pile + spray

    private func drawPile(_ ctx: GraphicsContext) {
        guard carried > 5 else { return }
        let gy = groundY
        let mh = min(65 * scale, sqrt(carried) * 0.9 * scale)
        let mw = mh * 1.8
        let x0 = bladeX
        let x1 = bladeX + dir * mw

        var p = Path()
        p.move(to: CGPoint(x: x0, y: gy + 2))
        p.addQuadCurve(to: CGPoint(x: x1, y: gy + 2), control: CGPoint(x: x0 + dir * mw * 0.2, y: gy - mh * 2))
        p.closeSubpath()

        var shade = p
        shade = shade.applying(CGAffineTransform(translationX: 0, y: 2))
        ctx.fill(shade, with: .color(rgb(0.62, 0.76, 0.92)))
        ctx.fill(
            p,
            with: .linearGradient(
                Gradient(colors: [rgb(1, 1, 1), rgb(0.85, 0.92, 0.99)]),
                startPoint: CGPoint(x: 0, y: gy - mh),
                endPoint: CGPoint(x: 0, y: gy + 2)
            )
        )

        // брызги снега от ковша
        if pause <= 0 {
            for k in 0..<12 {
                let kk = CGFloat(k)
                let ph = (time * 1.8 + kk * 0.083).truncatingRemainder(dividingBy: 1)
                let reach = (20 + 50 * hash(kk + 1)) * scale
                let px = bladeX + dir * (4 + ph * reach)
                let py = gy - 8 * scale - sin(ph * .pi) * (25 + 35 * hash(kk + 7)) * scale
                ctx.fill(circle(px, py, 1.4), with: .color(Color.white.opacity(Double(1 - ph))))
            }
        }
    }

    // MARK: Tractor

    /// Мягкая тень без blur-фильтра (он требует отдельного прохода рендера на каждом кадре):
    /// круг с радиальным градиентом, сплющенный по вертикали в эллипс 225×12.
    private func drawShadow(_ ctx: GraphicsContext) {
        var c = ctx
        c.translateBy(x: tx, y: groundY)
        c.scaleBy(x: dir * scale, y: scale)
        c.translateBy(x: 27.5, y: 3)
        c.scaleBy(x: 1, y: 12.0 / 225.0)

        let R: CGFloat = 112.5
        c.fill(
            Path(ellipseIn: CGRect(x: -R, y: -R, width: R * 2, height: R * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: Color.black.opacity(0.22), location: 0),
                    .init(color: Color.black.opacity(0.20), location: 0.5),
                    .init(color: Color.black.opacity(0), location: 1)
                ]),
                center: .zero, startRadius: 0, endRadius: R
            )
        )
    }

    private func drawTractor(_ context: GraphicsContext) {
        let sk = TractorSkin.named(cfg.skin)
        let darkRed = sk.deep
        let dark = Color(white: 0.16)

        var c = context
        c.translateBy(x: tx, y: groundY)
        c.scaleBy(x: dir * scale, y: scale)

        // Луч фары
        var beam = Path()
        beam.move(to: CGPoint(x: 86, y: -53))
        beam.addLine(to: CGPoint(x: 200, y: -100))
        beam.addLine(to: CGPoint(x: 200, y: -10))
        beam.closeSubpath()
        c.fill(beam, with: .linearGradient(
            Gradient(colors: [sk.beam.opacity(0.32), sk.beam.opacity(0)]),
            startPoint: CGPoint(x: 86, y: -53), endPoint: CGPoint(x: 200, y: -53)))

        // Дым из трубы
        for k in 0..<3 {
            let t = (Double(time) * 0.8 + Double(k) / 3.0).truncatingRemainder(dividingBy: 1.0)
            let x = 63 - CGFloat(t) * 34
            let y = -92 - CGFloat(t) * 42
            c.fill(circle(x, y, 3 + CGFloat(t) * 7), with: .color(Color(white: 0.88).opacity((1 - t) * 0.6)))
        }

        // Выхлопная труба
        c.fill(Path(roundedRect: CGRect(x: 59, y: -90, width: 7, height: 28), cornerRadius: 2),
               with: .linearGradient(Gradient(colors: [Color(white: 0.5), Color(white: 0.15)]),
                                     startPoint: CGPoint(x: 59, y: 0), endPoint: CGPoint(x: 66, y: 0)))

        // Шасси
        c.fill(Path(roundedRect: CGRect(x: -45, y: -52, width: 112, height: 20), cornerRadius: 4),
               with: .linearGradient(Gradient(colors: [sk.chassisTop, sk.chassisBottom]),
                                     startPoint: CGPoint(x: 0, y: -52), endPoint: CGPoint(x: 0, y: -32)))

        // Капот
        let hood = Path(roundedRect: CGRect(x: 5, y: -68, width: 82, height: 38), cornerRadius: 9)
        c.fill(hood, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -68), endPoint: CGPoint(x: 0, y: -30)))
        c.stroke(hood, with: .color(darkRed.opacity(0.6)), lineWidth: 1)
        drawHoodPattern(c, hood: hood, sk: sk)
        c.fill(Path(roundedRect: CGRect(x: 12, y: -64, width: 66, height: 5), cornerRadius: 2.5),
               with: .color(Color.white.opacity(0.35)))
        for i in 0..<4 {
            c.fill(Path(roundedRect: CGRect(x: 78, y: -60 + CGFloat(i) * 7, width: 6, height: 3), cornerRadius: 1.5),
                   with: .color(dark))
        }

        // Гирлянда на капоте
        var wire = Path()
        wire.move(to: CGPoint(x: 8, y: -70))
        wire.addQuadCurve(to: CGPoint(x: 84, y: -70), control: CGPoint(x: 46, y: -58))
        c.stroke(wire, with: .color(Color(white: 0.1)), lineWidth: 1)
        let bulbs = sk.bulbs
        for i in 0..<7 {
            let t = CGFloat(i) / 6
            let x = 8 + 76 * t
            let y = -70 + 12 * (1 - pow(2 * t - 1, 2)) * 0.5 + 1
            let glow = 0.55 + 0.45 * Double(sin(time * 4 + CGFloat(i) * 1.7))
            let col = bulbs[i % bulbs.count]
            c.fill(circle(x, y + 3, 6), with: .color(col.opacity(0.25 * glow)))
            c.fill(circle(x, y + 3, 2.4), with: .color(col.opacity(0.5 + 0.5 * glow)))
        }

        // Кабина
        var cab = Path()
        cab.move(to: CGPoint(x: -58, y: -52))
        cab.addLine(to: CGPoint(x: -54, y: -112))
        cab.addLine(to: CGPoint(x: 2, y: -112))
        cab.addLine(to: CGPoint(x: 10, y: -52))
        cab.closeSubpath()
        c.fill(cab, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: -58, y: 0), endPoint: CGPoint(x: 10, y: 0)))

        // Окно и Санта-водитель
        let glass = Path(roundedRect: CGRect(x: -46, y: -104, width: 46, height: 38), cornerRadius: 5)
        c.fill(glass, with: .linearGradient(
            Gradient(colors: [rgb(0.80, 0.94, 1.0), rgb(0.35, 0.60, 0.88)]),
            startPoint: CGPoint(x: 0, y: -104), endPoint: CGPoint(x: 0, y: -66)))
        drawDriver(c, sk)
        var glare = Path()
        glare.move(to: CGPoint(x: -42, y: -100)); glare.addLine(to: CGPoint(x: -30, y: -100))
        glare.addLine(to: CGPoint(x: -40, y: -70)); glare.addLine(to: CGPoint(x: -45, y: -70))
        glare.closeSubpath()
        c.fill(glare, with: .color(Color.white.opacity(0.28)))
        c.stroke(glass, with: .color(dark), lineWidth: 2)

        // Крыша со снежной шапкой
        c.fill(Path(roundedRect: CGRect(x: -64, y: -121, width: 72, height: 10), cornerRadius: 4),
               with: .linearGradient(Gradient(colors: [Color(white: 0.4), Color(white: 0.12)]),
                                     startPoint: CGPoint(x: 0, y: -121), endPoint: CGPoint(x: 0, y: -111)))
        c.fill(Path(roundedRect: CGRect(x: -62, y: -128, width: 68, height: 9), cornerRadius: 4.5), with: .color(.white))
        c.fill(circle(-44, -128, 5), with: .color(.white))
        c.fill(circle(-22, -129, 6), with: .color(.white))
        c.fill(circle(-2, -128, 4.5), with: .color(.white))

        // Украшение крыши
        drawRoofItem(c, sk)

        // Фара
        let bigNose = sk.roof == .antlers          // у оленя фара — большой красный нос
        let glowR: CGFloat = bigNose ? 14 : 8
        c.fill(circle(85, -53, glowR), with: .radialGradient(
            Gradient(colors: [sk.beam.opacity(0.6), sk.beam.opacity(0)]),
            center: CGPoint(x: 85, y: -53), startRadius: 0, endRadius: glowR))
        c.fill(circle(85, -53, bigNose ? 6.5 : 4), with: .color(sk.headlight))

        // Гидравлика и ковш
        var arm = Path()
        arm.move(to: CGPoint(x: 70, y: -40)); arm.addLine(to: CGPoint(x: 108, y: -30))
        c.stroke(arm, with: .color(dark), style: StrokeStyle(lineWidth: 8, lineCap: .round))
        var piston = Path()
        piston.move(to: CGPoint(x: 72, y: -54)); piston.addLine(to: CGPoint(x: 112, y: -44))
        c.stroke(piston, with: .color(Color(white: 0.7)), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        c.stroke(piston, with: .color(Color(white: 0.35)), style: StrokeStyle(lineWidth: 1, lineCap: .round))

        var blade = Path()
        blade.move(to: CGPoint(x: 104, y: -2))
        blade.addLine(to: CGPoint(x: 124, y: -2))
        blade.addLine(to: CGPoint(x: bladeBase + 2, y: -60))
        blade.addLine(to: CGPoint(x: 110, y: -64))
        blade.closeSubpath()
        c.fill(blade, with: .linearGradient(
            Gradient(colors: sk.blade),
            startPoint: CGPoint(x: 104, y: 0), endPoint: CGPoint(x: 132, y: 0)))
        c.stroke(blade, with: .color(dark), lineWidth: 1.5)
        var shine = Path()
        shine.move(to: CGPoint(x: 112, y: -8)); shine.addLine(to: CGPoint(x: 118, y: -56))
        c.stroke(shine, with: .color(Color.white.opacity(0.45)), lineWidth: 2)

        // Колёса и крылья
        drawWheel(c, center: CGPoint(x: 62, y: -22), r: 22, rimColor: sk.rim)
        drawWheel(c, center: CGPoint(x: -35, y: -36), r: 36, rimColor: sk.rim)
        drawFender(c, center: CGPoint(x: 62, y: -22), r: 26, dark: sk.deep, light: sk.light)
        drawFender(c, center: CGPoint(x: -35, y: -36), r: 40, dark: sk.deep, light: sk.light)
    }

    // MARK: Skin details

    private func drawHoodPattern(_ c: GraphicsContext, hood: Path, sk: TractorSkin) {
        switch sk.pattern {
        case .none:
            return
        case .stripes:
            var cl = c
            cl.clip(to: hood)
            var p = Path()
            for i in 0..<9 {
                let x = 5 + CGFloat(i) * 13 - 14
                p.move(to: CGPoint(x: x, y: -30))
                p.addLine(to: CGPoint(x: x + 30, y: -68))
            }
            cl.stroke(p, with: .color(Color.white.opacity(0.6)), lineWidth: 5)
        case .icing:
            var cl = c
            cl.clip(to: hood)
            var p = Path()
            p.move(to: CGPoint(x: 5, y: -34))
            var x: CGFloat = 5
            var up = false
            while x < 90 {
                x += 6
                p.addLine(to: CGPoint(x: x, y: up ? -36 : -31))
                up.toggle()
            }
            cl.stroke(p, with: .color(.white),
                      style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
            let xs: [CGFloat] = [20, 38, 56, 72]
            for (i, px) in xs.enumerated() {
                cl.fill(circle(px, -50, 3), with: .color(sk.bulbs[i % sk.bulbs.count]))
            }
        case .spots:
            let spots: [(CGFloat, CGFloat, CGFloat)] = [(18, -52, 4), (34, -60, 3.2), (50, -45, 4.2), (64, -58, 3), (70, -40, 3.5)]
            for sp in spots {
                c.fill(circle(sp.0, sp.1, sp.2), with: .color(Color.white.opacity(0.45)))
            }
        case .buttons:
            for k in 0..<3 {
                c.fill(circle(44, -60 + CGFloat(k) * 11, 2.6), with: .color(Color(white: 0.15)))
            }
        }
    }

    private func drawDriver(_ c: GraphicsContext, _ sk: TractorSkin) {
        let skinTone = rgb(0.99, 0.80, 0.68)
        c.fill(Path(roundedRect: CGRect(x: -34, y: -77, width: 24, height: 11), cornerRadius: 4),
               with: .color(sk.suit))
        switch sk.driver {
        case .santa:
            c.fill(circle(-22, -85, 7), with: .color(skinTone))
            c.fill(Path(ellipseIn: CGRect(x: -28, y: -82, width: 12, height: 10)), with: .color(.white))
            var hat = Path()
            hat.move(to: CGPoint(x: -30, y: -90))
            hat.addLine(to: CGPoint(x: -14, y: -90))
            hat.addLine(to: CGPoint(x: -11, y: -100))
            hat.closeSubpath()
            c.fill(hat, with: .color(sk.suit))
            c.fill(Path(roundedRect: CGRect(x: -31, y: -93, width: 18, height: 4), cornerRadius: 2), with: .color(.white))
            c.fill(circle(-10.5, -100, 3), with: .color(.white))
        case .elf:
            c.fill(circle(-29, -85, 2), with: .color(skinTone))
            c.fill(circle(-15, -85, 2), with: .color(skinTone))
            c.fill(circle(-22, -85, 7), with: .color(skinTone))
            c.fill(circle(-24.5, -86, 0.9), with: .color(Color(white: 0.15)))
            c.fill(circle(-19.5, -86, 0.9), with: .color(Color(white: 0.15)))
            var hat = Path()
            hat.move(to: CGPoint(x: -30, y: -90))
            hat.addLine(to: CGPoint(x: -14, y: -90))
            hat.addLine(to: CGPoint(x: -6, y: -107))
            hat.closeSubpath()
            c.fill(hat, with: .color(sk.suit))
            c.fill(Path(roundedRect: CGRect(x: -31, y: -93, width: 18, height: 4), cornerRadius: 2), with: .color(sk.rim))
            c.fill(circle(-6, -107, 2.8), with: .color(rgb(1.0, 0.85, 0.2)))
        case .snowman:
            let head = circle(-22, -85, 7.5)
            c.fill(head, with: .color(.white))
            c.stroke(head, with: .color(rgb(0.60, 0.72, 0.90)), lineWidth: 0.8)
            c.fill(circle(-24.5, -87, 1), with: .color(Color(white: 0.12)))
            c.fill(circle(-19.5, -87, 1), with: .color(Color(white: 0.12)))
            var nose = Path()
            nose.move(to: CGPoint(x: -17, y: -85))
            nose.addLine(to: CGPoint(x: -8.5, y: -83.5))
            nose.addLine(to: CGPoint(x: -17, y: -82.5))
            nose.closeSubpath()
            c.fill(nose, with: .color(rgb(1.0, 0.55, 0.10)))
            c.fill(Path(roundedRect: CGRect(x: -30, y: -93, width: 16, height: 2.5), cornerRadius: 1), with: .color(Color(white: 0.12)))
            c.fill(Path(roundedRect: CGRect(x: -27, y: -103, width: 10, height: 11), cornerRadius: 1.5), with: .color(Color(white: 0.12)))
            c.fill(Path(CGRect(x: -27, y: -95, width: 10, height: 2)), with: .color(rgb(0.85, 0.12, 0.15)))
        }
    }

    private func drawRoofItem(_ c: GraphicsContext, _ sk: TractorSkin) {
        switch sk.roof {
        case .beacon:
            let blinkOn = sin(time * 8) > 0
            if blinkOn { c.fill(circle(-71, -127, 12), with: .color(Color.orange.opacity(0.35))) }
            c.fill(Path(roundedRect: CGRect(x: -75, y: -131, width: 8, height: 8), cornerRadius: 2),
                   with: .color(blinkOn ? Color.orange : rgb(0.55, 0.30, 0.05)))
        case .tree:
            let green = rgb(0.12, 0.55, 0.25)
            let layers: [(CGFloat, CGFloat, CGFloat)] = [(-128, 20, 17), (-141, 15, 16), (-153, 10, 16)]
            for l in layers {
                var p = Path()
                p.move(to: CGPoint(x: -28 - l.1, y: l.0))
                p.addLine(to: CGPoint(x: -28 + l.1, y: l.0))
                p.addLine(to: CGPoint(x: -28, y: l.0 - l.2))
                p.closeSubpath()
                c.fill(p, with: .color(green))
                c.stroke(p, with: .color(rgb(0.05, 0.35, 0.14)), lineWidth: 0.8)
            }
            let lights: [(CGFloat, CGFloat)] = [(-36, -132), (-20, -134), (-31, -146), (-24, -148), (-28, -160)]
            for (i, pt) in lights.enumerated() {
                let glow = 0.5 + 0.5 * Double(sin(time * 4 + CGFloat(i) * 1.9))
                let col = sk.bulbs[i % sk.bulbs.count]
                c.fill(circle(pt.0, pt.1, 4.5), with: .color(col.opacity(0.25 * glow)))
                c.fill(circle(pt.0, pt.1, 1.8), with: .color(col.opacity(0.5 + 0.5 * glow)))
            }
            c.fill(circle(-28, -172, 3.2), with: .color(rgb(1.0, 0.88, 0.25)))
        case .antlers:
            let brown = rgb(0.40, 0.25, 0.12)
            let sides: [(x: CGFloat, s: CGFloat)] = [(-48, -1), (-8, 1)]
            var p = Path()
            for a in sides {
                p.move(to: CGPoint(x: a.x, y: -126))
                p.addLine(to: CGPoint(x: a.x + a.s * 8, y: -150))
                p.addLine(to: CGPoint(x: a.x + a.s * 4, y: -163))
                p.move(to: CGPoint(x: a.x + a.s * 3, y: -137))
                p.addLine(to: CGPoint(x: a.x + a.s * 15, y: -144))
                p.move(to: CGPoint(x: a.x + a.s * 7, y: -149))
                p.addLine(to: CGPoint(x: a.x + a.s * 17, y: -158))
            }
            c.stroke(p, with: .color(brown), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        case .tophat:
            let black = Color(white: 0.12)
            c.fill(Path(roundedRect: CGRect(x: -45, y: -158, width: 34, height: 28), cornerRadius: 3), with: .color(black))
            c.fill(Path(CGRect(x: -45, y: -138, width: 34, height: 6)), with: .color(rgb(0.85, 0.12, 0.15)))
            c.fill(Path(roundedRect: CGRect(x: -53, y: -133, width: 50, height: 5), cornerRadius: 2), with: .color(black))
            c.fill(Path(CGRect(x: -41, y: -154, width: 4, height: 16)), with: .color(Color.white.opacity(0.18)))
        }
    }

    private func drawFender(_ c: GraphicsContext, center: CGPoint, r: CGFloat, dark: Color, light: Color) {
        var p = Path()
        var a: CGFloat = 195
        var first = true
        while a <= 345 {
            let rad = a * CGFloat.pi / 180
            let pt = CGPoint(x: center.x + r * cos(rad), y: center.y + r * sin(rad))
            if first { p.move(to: pt); first = false } else { p.addLine(to: pt) }
            a += 6
        }
        c.stroke(p, with: .color(dark), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        c.stroke(p, with: .color(light.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
    }

    private func drawWheel(_ c: GraphicsContext, center: CGPoint, r: CGFloat, rimColor: Color) {
        // вращающаяся часть
        var w = c
        w.translateBy(x: center.x, y: center.y)
        w.rotate(by: .radians(Double(wheelAngle)))

        w.fill(circle(0, 0, r), with: .color(Color(white: 0.09)))
        // все 14 шипов — одним путём и одной заливкой
        let lugs = 14
        let lug = Path(roundedRect: CGRect(x: -3, y: -r - 1, width: 6, height: 5), cornerRadius: 1)
        var lugsPath = Path()
        for i in 0..<lugs {
            let rot = CGAffineTransform(rotationAngle: CGFloat(i) * 2 * CGFloat.pi / CGFloat(lugs))
            lugsPath.addPath(lug, transform: rot)
        }
        w.fill(lugsPath, with: .color(Color(white: 0.14)))
        let rim = r * 0.58
        w.fill(circle(0, 0, rim), with: .color(rimColor))
        w.fill(Path(CGRect(x: -rim, y: -2, width: rim * 2, height: 4)), with: .color(Color(white: 0.25)))
        w.fill(Path(CGRect(x: -2, y: -rim, width: 4, height: rim * 2)), with: .color(Color(white: 0.25)))
        w.fill(circle(0, 0, 4), with: .color(Color(white: 0.15)))

        // неподвижное освещение — даёт объём
        var o = c
        o.translateBy(x: center.x, y: center.y)
        o.fill(circle(0, 0, r), with: .radialGradient(
            Gradient(colors: [Color.black.opacity(0), Color.black.opacity(0.4)]),
            center: CGPoint(x: -r * 0.2, y: -r * 0.3), startRadius: r * 0.45, endRadius: r * 1.1))
        o.fill(Path(ellipseIn: CGRect(x: -rim * 0.75, y: -rim * 0.85, width: rim * 0.9, height: rim * 0.45)),
               with: .color(Color.white.opacity(0.22)))
    }
}

// MARK: - Другая техника: сани, снегоход, паровозик, ратрак

/// Всё рисуется в той же системе координат, что и трактор: земля — y = 0, «вперёд» — +x,
/// ковш стоит на x = 104…130 (bladeBase). Поэтому уборка снега работает одинаково для любой техники.
extension SnowScene {
    private func drawVehicle(_ context: GraphicsContext) {
        let sk = TractorSkin.named(cfg.skin)
        if sk.kind == .tractor { drawTractor(context); return }

        var c = context
        c.translateBy(x: tx, y: groundY)
        c.scaleBy(x: dir * scale, y: scale)
        switch sk.kind {
        case .tractor:    break
        case .sleigh:     drawSleigh(c, sk)
        case .snowmobile: drawSnowmobile(c, sk)
        case .train:      drawTrain(c, sk)
        case .snowcat:    drawSnowcat(c, sk)
        }
    }

    // MARK: Общие детали

    /// Луч, свечение и сама фара.
    private func drawLamp(_ c: GraphicsContext, _ sk: TractorSkin, x: CGFloat, y: CGFloat) {
        var beam = Path()
        beam.move(to: CGPoint(x: x, y: y))
        beam.addLine(to: CGPoint(x: x + 115, y: y - 47))
        beam.addLine(to: CGPoint(x: x + 115, y: y + 43))
        beam.closeSubpath()
        c.fill(beam, with: .linearGradient(
            Gradient(colors: [sk.beam.opacity(0.32), sk.beam.opacity(0)]),
            startPoint: CGPoint(x: x, y: y), endPoint: CGPoint(x: x + 115, y: y)))
        c.fill(circle(x, y, 8), with: .radialGradient(
            Gradient(colors: [sk.beam.opacity(0.6), sk.beam.opacity(0)]),
            center: CGPoint(x: x, y: y), startRadius: 0, endRadius: 8))
        c.fill(circle(x, y, 4), with: .color(sk.headlight))
    }

    /// Гирлянда: провод с мигающими лампочками.
    private func drawBulbString(_ c: GraphicsContext, _ sk: TractorSkin,
                                from a: CGPoint, to b: CGPoint, sag: CGFloat, count: Int) {
        var wire = Path()
        wire.move(to: a)
        wire.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 + sag * 2))
        c.stroke(wire, with: .color(Color(white: 0.1)), lineWidth: 1)
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(max(count - 1, 1))
            let x = a.x + (b.x - a.x) * t
            let y = a.y + (b.y - a.y) * t + sag * 4 * t * (1 - t)
            let glow = 0.55 + 0.45 * Double(sin(time * 4 + CGFloat(i) * 1.7))
            let col = sk.bulbs[i % sk.bulbs.count]
            c.fill(circle(x, y + 3, 6), with: .color(col.opacity(0.25 * glow)))
            c.fill(circle(x, y + 3, 2.4), with: .color(col.opacity(0.5 + 0.5 * glow)))
        }
    }

    /// Снежный ковш спереди — такой же, как у трактора.
    private func drawScoop(_ c: GraphicsContext, _ sk: TractorSkin, armFrom: CGPoint) {
        let dark = Color(white: 0.16)
        var arm = Path()
        arm.move(to: armFrom)
        arm.addLine(to: CGPoint(x: 108, y: -30))
        c.stroke(arm, with: .color(dark), style: StrokeStyle(lineWidth: 8, lineCap: .round))

        var blade = Path()
        blade.move(to: CGPoint(x: 104, y: -2))
        blade.addLine(to: CGPoint(x: 124, y: -2))
        blade.addLine(to: CGPoint(x: bladeBase + 2, y: -60))
        blade.addLine(to: CGPoint(x: 110, y: -64))
        blade.closeSubpath()
        c.fill(blade, with: .linearGradient(
            Gradient(colors: sk.blade),
            startPoint: CGPoint(x: 104, y: 0), endPoint: CGPoint(x: 132, y: 0)))
        c.stroke(blade, with: .color(dark), lineWidth: 1.5)
        var shine = Path()
        shine.move(to: CGPoint(x: 112, y: -8)); shine.addLine(to: CGPoint(x: 118, y: -56))
        c.stroke(shine, with: .color(Color.white.opacity(0.45)), lineWidth: 2)
    }

    /// Водитель из скина. `p` — низ его тела, `k` — масштаб.
    private func drawSeated(_ c: GraphicsContext, _ sk: TractorSkin, at p: CGPoint, by k: CGFloat) {
        var d = c
        d.translateBy(x: p.x, y: p.y)
        d.scaleBy(x: k, y: k)
        d.translateBy(x: 22, y: 66)
        drawDriver(d, sk)
    }

    /// Окно кабины с водителем внутри (обрезается по стеклу).
    private func drawCabWindow(_ c: GraphicsContext, _ sk: TractorSkin,
                               rect r: CGRect, seat: CGPoint, by k: CGFloat) {
        let glass = Path(roundedRect: r, cornerRadius: 5)
        c.fill(glass, with: .linearGradient(
            Gradient(colors: [rgb(0.80, 0.94, 1.0), rgb(0.35, 0.60, 0.88)]),
            startPoint: CGPoint(x: 0, y: r.minY), endPoint: CGPoint(x: 0, y: r.maxY)))
        var cl = c
        cl.clip(to: glass)
        drawSeated(cl, sk, at: seat, by: k)
        var glare = Path()
        glare.move(to: CGPoint(x: r.minX + 4, y: r.minY + 4))
        glare.addLine(to: CGPoint(x: r.minX + 16, y: r.minY + 4))
        glare.addLine(to: CGPoint(x: r.minX + 6, y: r.maxY - 4))
        glare.addLine(to: CGPoint(x: r.minX + 1, y: r.maxY - 4))
        glare.closeSubpath()
        c.fill(glare, with: .color(Color.white.opacity(0.28)))
        c.stroke(glass, with: .color(Color(white: 0.16)), lineWidth: 2)
    }

    private func drawSnowCap(_ c: GraphicsContext, x: CGFloat, y: CGFloat, w: CGFloat) {
        c.fill(Path(roundedRect: CGRect(x: x, y: y - 8, width: w, height: 9), cornerRadius: 4.5), with: .color(.white))
        c.fill(circle(x + w * 0.25, y - 8, 5), with: .color(.white))
        c.fill(circle(x + w * 0.62, y - 9, 6), with: .color(.white))
    }

    /// Колесо со спицами; крутится в такт движению (как колёса трактора).
    private func drawSpokeWheel(_ c: GraphicsContext, center: CGPoint, r: CGFloat,
                                rim: Color, spokes: Int, tire: CGFloat) {
        var w = c
        w.translateBy(x: center.x, y: center.y)
        w.rotate(by: .radians(Double(wheelAngle * 36 / r)))
        w.fill(circle(0, 0, r), with: .color(Color(white: 0.09)))
        w.fill(circle(0, 0, r - tire), with: .color(rim))
        var sp = Path()
        let rr = r - tire
        for i in 0..<spokes {
            let a = CGFloat(i) * CGFloat.pi / CGFloat(spokes)
            sp.move(to: CGPoint(x: -cos(a) * rr, y: -sin(a) * rr))
            sp.addLine(to: CGPoint(x: cos(a) * rr, y: sin(a) * rr))
        }
        w.stroke(sp, with: .color(Color(white: 0.25)), lineWidth: 2)
        w.fill(circle(0, 0, max(2.5, r * 0.18)), with: .color(Color(white: 0.15)))

        var o = c
        o.translateBy(x: center.x, y: center.y)
        o.fill(circle(0, 0, r), with: .radialGradient(
            Gradient(colors: [Color.black.opacity(0), Color.black.opacity(0.4)]),
            center: CGPoint(x: -r * 0.2, y: -r * 0.3), startRadius: r * 0.45, endRadius: r * 1.1))
    }

    /// Гусеничная лента: «таблетка» из отрезков, обход по часовой стрелке.
    private func stadium(x0: CGFloat, x1: CGFloat, top: CGFloat, bottom: CGFloat) -> Path {
        let r = (bottom - top) / 2
        let cy = (top + bottom) / 2
        var p = Path()
        p.move(to: CGPoint(x: x0 + r, y: top))
        p.addLine(to: CGPoint(x: x1 - r, y: top))
        var a: CGFloat = -90
        while a <= 90 {
            let rad = a * CGFloat.pi / 180
            p.addLine(to: CGPoint(x: x1 - r + r * cos(rad), y: cy + r * sin(rad)))
            a += 10
        }
        p.addLine(to: CGPoint(x: x0 + r, y: bottom))
        a = 90
        while a <= 270 {
            let rad = a * CGFloat.pi / 180
            p.addLine(to: CGPoint(x: x0 + r + r * cos(rad), y: cy + r * sin(rad)))
            a += 10
        }
        p.closeSubpath()
        return p
    }

    // MARK: Сани

    private func drawSleigh(_ c: GraphicsContext, _ sk: TractorSkin) {
        // Полозья и стойки
        var runner = Path()
        runner.move(to: CGPoint(x: -66, y: -30))
        runner.addQuadCurve(to: CGPoint(x: -50, y: -4), control: CGPoint(x: -68, y: -6))
        runner.addLine(to: CGPoint(x: 90, y: -4))
        runner.addQuadCurve(to: CGPoint(x: 104, y: -26), control: CGPoint(x: 104, y: -5))
        c.stroke(runner, with: .color(Color(white: 0.16)),
                 style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
        c.stroke(runner, with: .color(sk.rim),
                 style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round))
        for x in [-30, 20, 70] as [CGFloat] {
            c.fill(Path(roundedRect: CGRect(x: x - 2.5, y: -24, width: 5, height: 20), cornerRadius: 2),
                   with: .color(sk.rim))
        }

        // Мешок и подарки лежат «внутри» — рисуем до корпуса
        var sack = Path()
        sack.move(to: CGPoint(x: -58, y: -62))
        sack.addQuadCurve(to: CGPoint(x: -44, y: -98), control: CGPoint(x: -72, y: -84))
        sack.addQuadCurve(to: CGPoint(x: -22, y: -102), control: CGPoint(x: -34, y: -112))
        sack.addQuadCurve(to: CGPoint(x: -8, y: -62), control: CGPoint(x: -8, y: -88))
        sack.closeSubpath()
        c.fill(sack, with: .linearGradient(
            Gradient(colors: [rgb(0.82, 0.62, 0.38), rgb(0.55, 0.35, 0.18)]),
            startPoint: CGPoint(x: -60, y: -100), endPoint: CGPoint(x: -8, y: -62)))
        c.stroke(sack, with: .color(rgb(0.35, 0.20, 0.08).opacity(0.7)), lineWidth: 1)
        c.fill(Path(roundedRect: CGRect(x: -45, y: -102, width: 24, height: 5), cornerRadius: 2.5),
               with: .color(sk.suit))

        let gifts: [(CGRect, Int)] = [
            (CGRect(x: -4, y: -84, width: 18, height: 18), 0),
            (CGRect(x: 0, y: -98, width: 12, height: 14), 2)
        ]
        for (r, i) in gifts {
            c.fill(Path(roundedRect: r, cornerRadius: 2), with: .color(sk.bulbs[i % sk.bulbs.count]))
            c.fill(Path(CGRect(x: r.midX - 1.5, y: r.minY, width: 3, height: r.height)), with: .color(Color.white.opacity(0.85)))
            c.fill(Path(CGRect(x: r.minX, y: r.midY - 1.5, width: r.width, height: 3)), with: .color(Color.white.opacity(0.85)))
        }

        drawSeated(c, sk, at: CGPoint(x: 36, y: -66), by: 1.25)

        // Корпус
        var body = Path()
        body.move(to: CGPoint(x: -62, y: -70))
        body.addQuadCurve(to: CGPoint(x: -44, y: -26), control: CGPoint(x: -62, y: -36))
        body.addQuadCurve(to: CGPoint(x: -26, y: -16), control: CGPoint(x: -42, y: -16))
        body.addLine(to: CGPoint(x: 66, y: -16))
        body.addQuadCurve(to: CGPoint(x: 100, y: -70), control: CGPoint(x: 102, y: -22))
        body.closeSubpath()
        c.fill(body, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -70), endPoint: CGPoint(x: 0, y: -16)))
        c.stroke(body, with: .color(sk.deep.opacity(0.7)), lineWidth: 1)
        var trim = Path()
        trim.move(to: CGPoint(x: -62, y: -70)); trim.addLine(to: CGPoint(x: 100, y: -70))
        c.stroke(trim, with: .color(sk.rim), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        c.fill(Path(roundedRect: CGRect(x: -36, y: -58, width: 96, height: 5), cornerRadius: 2.5),
               with: .color(Color.white.opacity(0.3)))

        drawBulbString(c, sk, from: CGPoint(x: -56, y: -68), to: CGPoint(x: 94, y: -68), sag: 6, count: 9)
        drawLamp(c, sk, x: 92, y: -50)
        drawScoop(c, sk, armFrom: CGPoint(x: 88, y: -34))
    }

    // MARK: Снегоход

    private func drawSnowmobile(_ c: GraphicsContext, _ sk: TractorSkin) {
        let dark = Color(white: 0.16)

        // Брызги снега из-под гусеницы
        for k in 0..<6 {
            let ph = (time * 2.2 + CGFloat(k) / 6).truncatingRemainder(dividingBy: 1)
            let px = -62 - ph * 34
            let py = -6 - sin(ph * CGFloat.pi) * (10 + 16 * hash(CGFloat(k) + 3))
            c.fill(circle(px, py, 1.6), with: .color(Color.white.opacity(Double(1 - ph))))
        }

        // Гусеница
        let track = stadium(x0: -58, x1: 18, top: -26, bottom: 0)
        c.fill(track, with: .color(Color(white: 0.10)))
        c.stroke(track, with: .color(Color(white: 0.32)),
                 style: StrokeStyle(lineWidth: 5, dash: [4, 6], dashPhase: -wheelAngle * 36))
        drawSpokeWheel(c, center: CGPoint(x: -45, y: -13), r: 11, rim: Color(white: 0.45), spokes: 4, tire: 3)
        drawSpokeWheel(c, center: CGPoint(x: 5, y: -13), r: 11, rim: Color(white: 0.45), spokes: 4, tire: 3)

        // Передняя лыжа
        var ski = Path()
        ski.move(to: CGPoint(x: 26, y: -6))
        ski.addLine(to: CGPoint(x: 86, y: -5))
        ski.addQuadCurve(to: CGPoint(x: 106, y: -20), control: CGPoint(x: 104, y: -4))
        c.stroke(ski, with: .color(dark), style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
        c.stroke(ski, with: .color(sk.rim), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        var strut = Path()
        strut.move(to: CGPoint(x: 56, y: -24)); strut.addLine(to: CGPoint(x: 60, y: -6))
        c.stroke(strut, with: .color(dark), style: StrokeStyle(lineWidth: 4, lineCap: .round))

        // Сиденье и водитель
        c.fill(Path(roundedRect: CGRect(x: -54, y: -62, width: 44, height: 9), cornerRadius: 4), with: .color(dark))
        drawSeated(c, sk, at: CGPoint(x: -30, y: -57), by: 1.1)

        // Корпус
        var body = Path()
        body.move(to: CGPoint(x: -58, y: -22))
        body.addLine(to: CGPoint(x: -60, y: -48))
        body.addQuadCurve(to: CGPoint(x: -26, y: -54), control: CGPoint(x: -50, y: -56))
        body.addLine(to: CGPoint(x: 8, y: -58))
        body.addQuadCurve(to: CGPoint(x: 80, y: -42), control: CGPoint(x: 52, y: -70))
        body.addQuadCurve(to: CGPoint(x: 62, y: -20), control: CGPoint(x: 92, y: -26))
        body.addLine(to: CGPoint(x: -40, y: -16))
        body.closeSubpath()
        c.fill(body, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -66), endPoint: CGPoint(x: 0, y: -16)))
        c.stroke(body, with: .color(sk.deep.opacity(0.7)), lineWidth: 1)
        var stripe = Path()
        stripe.move(to: CGPoint(x: -54, y: -30)); stripe.addLine(to: CGPoint(x: 66, y: -27))
        c.stroke(stripe, with: .color(sk.rim), style: StrokeStyle(lineWidth: 3, lineCap: .round))

        // Ветровое стекло и руль
        var shield = Path()
        shield.move(to: CGPoint(x: 26, y: -58))
        shield.addLine(to: CGPoint(x: 34, y: -84))
        shield.addQuadCurve(to: CGPoint(x: 56, y: -60), control: CGPoint(x: 54, y: -80))
        shield.closeSubpath()
        c.fill(shield, with: .linearGradient(
            Gradient(colors: [rgb(0.80, 0.94, 1.0).opacity(0.9), rgb(0.35, 0.60, 0.88).opacity(0.8)]),
            startPoint: CGPoint(x: 0, y: -84), endPoint: CGPoint(x: 0, y: -58)))
        c.stroke(shield, with: .color(dark), lineWidth: 1.5)
        var bar = Path()
        bar.move(to: CGPoint(x: 20, y: -58)); bar.addLine(to: CGPoint(x: 14, y: -76))
        c.stroke(bar, with: .color(dark), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))

        // Антенна с огоньком
        var ant = Path()
        ant.move(to: CGPoint(x: -56, y: -50)); ant.addLine(to: CGPoint(x: -60, y: -80))
        c.stroke(ant, with: .color(dark), lineWidth: 1.5)
        let glow = 0.55 + 0.45 * Double(sin(time * 5))
        c.fill(circle(-60, -80, 6), with: .color(sk.bulbs[0].opacity(0.3 * glow)))
        c.fill(circle(-60, -80, 2.5), with: .color(sk.bulbs[0]))

        drawLamp(c, sk, x: 78, y: -40)
        drawScoop(c, sk, armFrom: CGPoint(x: 62, y: -30))
    }

    // MARK: Паровозик

    private func drawTrain(_ c: GraphicsContext, _ sk: TractorSkin) {
        let dark = Color(white: 0.16)

        // Дым из трубы
        for k in 0..<4 {
            let t = (Double(time) * 0.7 + Double(k) / 4.0).truncatingRemainder(dividingBy: 1.0)
            c.fill(circle(81 - CGFloat(t) * 60, -112 - CGFloat(t) * 50, 4 + CGFloat(t) * 9),
                   with: .color(Color(white: 0.92).opacity((1 - t) * 0.7)))
        }

        // Рама
        c.fill(Path(roundedRect: CGRect(x: -66, y: -34, width: 168, height: 9), cornerRadius: 3),
               with: .linearGradient(Gradient(colors: [sk.chassisTop, sk.chassisBottom]),
                                     startPoint: CGPoint(x: 0, y: -34), endPoint: CGPoint(x: 0, y: -25)))

        // Паровой купол (нижняя половина прячется за котлом)
        c.fill(Path(ellipseIn: CGRect(x: 30, y: -88, width: 22, height: 22)), with: .color(sk.rim))

        // Кабина
        let cab = Path(roundedRect: CGRect(x: -66, y: -110, width: 58, height: 78), cornerRadius: 4)
        c.fill(cab, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -110), endPoint: CGPoint(x: 0, y: -32)))
        c.stroke(cab, with: .color(sk.deep.opacity(0.6)), lineWidth: 1)
        drawCabWindow(c, sk, rect: CGRect(x: -56, y: -102, width: 34, height: 38),
                      seat: CGPoint(x: -39, y: -61), by: 0.9)
        c.fill(Path(roundedRect: CGRect(x: -72, y: -118, width: 70, height: 9), cornerRadius: 3),
               with: .linearGradient(Gradient(colors: [Color(white: 0.4), Color(white: 0.12)]),
                                     startPoint: CGPoint(x: 0, y: -118), endPoint: CGPoint(x: 0, y: -109)))
        drawSnowCap(c, x: -70, y: -118, w: 66)

        // Котёл с поясами
        let boiler = Path(roundedRect: CGRect(x: -8, y: -76, width: 108, height: 44), cornerRadius: 16)
        c.fill(boiler, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -76), endPoint: CGPoint(x: 0, y: -32)))
        c.stroke(boiler, with: .color(sk.deep.opacity(0.6)), lineWidth: 1)
        var cl = c
        cl.clip(to: boiler)
        for x in [16, 46, 76] as [CGFloat] {
            cl.fill(Path(CGRect(x: x - 2, y: -78, width: 4, height: 48)), with: .color(sk.rim))
        }
        c.fill(Path(roundedRect: CGRect(x: 8, y: -72, width: 70, height: 4), cornerRadius: 2),
               with: .color(Color.white.opacity(0.3)))

        // Труба
        var chim = Path()
        chim.move(to: CGPoint(x: 75, y: -74)); chim.addLine(to: CGPoint(x: 77, y: -100))
        chim.addLine(to: CGPoint(x: 70, y: -108)); chim.addLine(to: CGPoint(x: 92, y: -108))
        chim.addLine(to: CGPoint(x: 85, y: -100)); chim.addLine(to: CGPoint(x: 87, y: -74))
        chim.closeSubpath()
        c.fill(chim, with: .linearGradient(
            Gradient(colors: [Color(white: 0.45), Color(white: 0.12)]),
            startPoint: CGPoint(x: 70, y: 0), endPoint: CGPoint(x: 92, y: 0)))

        // Колёса и шатун
        let rd: CGFloat = 19
        let xs: [CGFloat] = [-34, 6, 46]
        for x in xs {
            drawSpokeWheel(c, center: CGPoint(x: x, y: -rd), r: rd, rim: sk.rim, spokes: 6, tire: 4)
        }
        drawSpokeWheel(c, center: CGPoint(x: 84, y: -10), r: 10, rim: sk.rim, spokes: 4, tire: 3)
        let th = wheelAngle * 36 / rd
        func pin(_ x: CGFloat) -> CGPoint {
            CGPoint(x: x + 9 * cos(th), y: -rd + 9 * sin(th))
        }
        var rod = Path()
        rod.move(to: pin(xs[0])); rod.addLine(to: pin(xs[2]))
        c.stroke(rod, with: .color(dark), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        c.stroke(rod, with: .color(Color(white: 0.82)), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        for x in xs { c.fill(circle(pin(x).x, pin(x).y, 2.5), with: .color(dark)) }

        drawBulbString(c, sk, from: CGPoint(x: -4, y: -78), to: CGPoint(x: 96, y: -78), sag: 5, count: 8)
        drawLamp(c, sk, x: 98, y: -56)
        drawScoop(c, sk, armFrom: CGPoint(x: 94, y: -30))
    }

    // MARK: Ратрак на гусеницах

    private func drawSnowcat(_ c: GraphicsContext, _ sk: TractorSkin) {
        let dark = Color(white: 0.16)

        // Рыхлитель сзади
        c.fill(Path(roundedRect: CGRect(x: -70, y: -32, width: 14, height: 30), cornerRadius: 4), with: .color(dark))
        for i in 0..<5 {
            c.fill(Path(CGRect(x: -70, y: -30 + CGFloat(i) * 6, width: 14, height: 2)), with: .color(sk.rim))
        }

        // Корпус и кабина
        let body = Path(roundedRect: CGRect(x: -54, y: -66, width: 134, height: 36), cornerRadius: 10)
        c.fill(body, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: 0, y: -66), endPoint: CGPoint(x: 0, y: -30)))
        c.stroke(body, with: .color(sk.deep.opacity(0.6)), lineWidth: 1)
        c.fill(Path(roundedRect: CGRect(x: -50, y: -50, width: 126, height: 4), cornerRadius: 2),
               with: .color(sk.rim.opacity(0.9)))

        var cab = Path()
        cab.move(to: CGPoint(x: -46, y: -64)); cab.addLine(to: CGPoint(x: -42, y: -112))
        cab.addLine(to: CGPoint(x: 22, y: -112)); cab.addLine(to: CGPoint(x: 36, y: -64))
        cab.closeSubpath()
        c.fill(cab, with: .linearGradient(
            Gradient(colors: [sk.light, sk.mid, sk.dark]),
            startPoint: CGPoint(x: -46, y: 0), endPoint: CGPoint(x: 36, y: 0)))
        drawCabWindow(c, sk, rect: CGRect(x: -36, y: -106, width: 50, height: 36),
                      seat: CGPoint(x: -11, y: -71), by: 0.9)
        c.fill(Path(roundedRect: CGRect(x: -48, y: -120, width: 76, height: 9), cornerRadius: 3),
               with: .linearGradient(Gradient(colors: [Color(white: 0.4), Color(white: 0.12)]),
                                     startPoint: CGPoint(x: 0, y: -120), endPoint: CGPoint(x: 0, y: -111)))
        drawSnowCap(c, x: -46, y: -120, w: 72)

        // Мигалка
        let blinkOn = sin(time * 8) > 0
        if blinkOn { c.fill(circle(-38, -127, 11), with: .color(Color.orange.opacity(0.35))) }
        c.fill(Path(roundedRect: CGRect(x: -42, y: -131, width: 8, height: 8), cornerRadius: 2),
               with: .color(blinkOn ? Color.orange : rgb(0.55, 0.30, 0.05)))

        // Гусеницы поверх корпуса
        let track = stadium(x0: -52, x1: 72, top: -38, bottom: 0)
        c.fill(track, with: .color(Color(white: 0.08)))
        c.stroke(track, with: .color(Color(white: 0.30)),
                 style: StrokeStyle(lineWidth: 6, dash: [6, 7], dashPhase: -wheelAngle * 36))
        for x in [-10, 10, 30] as [CGFloat] {
            drawSpokeWheel(c, center: CGPoint(x: x, y: -19), r: 8, rim: Color(white: 0.5), spokes: 4, tire: 2)
        }
        drawSpokeWheel(c, center: CGPoint(x: -33, y: -19), r: 14, rim: sk.rim, spokes: 6, tire: 3)
        drawSpokeWheel(c, center: CGPoint(x: 53, y: -19), r: 14, rim: sk.rim, spokes: 6, tire: 3)

        drawBulbString(c, sk, from: CGPoint(x: 36, y: -66), to: CGPoint(x: 78, y: -66), sag: 4, count: 5)
        drawLamp(c, sk, x: 80, y: -52)
        drawScoop(c, sk, armFrom: CGPoint(x: 72, y: -30))
    }
}
