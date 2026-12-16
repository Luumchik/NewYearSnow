import SwiftUI
import AppKit
import ServiceManagement

/// Окно настроек в духе новой iOS (Liquid Glass): крупный заголовок, сильно скруглённые
/// сгруппированные карточки, переключатели-капсулы и плавающая стеклянная панель вкладок.
/// Стекло используется на macOS 26+, на более старых системах — полупрозрачный материал.
struct ControlView: View {
    @ObservedObject private var s = Settings.shared
    @State private var tab: Tab = .snow
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    /// Содержимое прокручено — под полосой с кнопками окна показываем тонкую линию
    @State private var scrolledUnderTitleBar = false
    @Namespace private var tabSelection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Tab: String, CaseIterable, Identifiable {
        case snow, tractor, general

        var id: String { rawValue }
        var title: String {
            switch self {
            case .snow: return localized(.tabSnow)
            case .tractor: return localized(.tabTractor)
            case .general: return localized(.tabGeneral)
            }
        }
        var symbol: String {
            switch self {
            case .snow: return "snowflake"
            case .tractor: return "truck.box.fill"
            case .general: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        // Окно без видимой строки заголовка (fullSizeContentView): раньше прокрутка уходила
        // под кнопки закрыть/свернуть/развернуть и текст налезал на них. Теперь полоса под
        // кнопками зарезервирована, а прокручиваемая область начинается ниже и обрезается.
        GeometryReader { proxy in
            let titleBarHeight = max(proxy.safeAreaInsets.top, 28)
            VStack(spacing: 0) {
                Color.clear
                    .frame(height: titleBarHeight)
                    .overlay(alignment: .bottom) {
                        Divider().opacity(scrolledUnderTitleBar ? 1 : 0)
                    }
                scrollArea
            }
            .ignoresSafeArea(.container, edges: .top)
        }
        .frame(width: 440)
        .frame(maxHeight: .infinity)
        .background(WinterBackground().ignoresSafeArea())
        // арабский пишется справа налево — зеркалим раскладку окна
        .environment(\.layoutDirection, AppLanguage.current.isRightToLeft ? .rightToLeft : .leftToRight)
        .onAppear { launchAtLogin = SMAppService.mainApp.status == .enabled }
    }

    private var scrollArea: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                // отслеживаем прокрутку, чтобы показать линию под полосой заголовка
                GeometryReader { proxy in
                    Color.clear.preference(key: ScrollOffsetKey.self,
                                           value: proxy.frame(in: .named("settingsScroll")).minY)
                }
                .frame(height: 0)
                header
                switch tab {
                case .snow: snowTab
                case .tractor: tractorTab
                case .general: generalTab
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .coordinateSpace(name: "settingsScroll")
        .onPreferenceChange(ScrollOffsetKey.self) { offset in
            let scrolled = offset < -1
            if scrolled != scrolledUnderTitleBar { scrolledUnderTitleBar = scrolled }
        }
        .id(tab)    // новая вкладка открывается с начала
        .safeAreaInset(edge: .bottom, spacing: 0) {
            tabBar
                .padding(.top, 8)
                .padding(.bottom, 16)
        }
        .clipped()
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin },
            set: { on in
                var failure: String?
                do {
                    if on { try SMAppService.mainApp.register() }
                    else { try SMAppService.mainApp.unregister() }
                } catch {
                    failure = error.localizedDescription
                }
                let status = SMAppService.mainApp.status
                launchAtLogin = status == .enabled
                if on && status == .requiresApproval {
                    explainLoginItemProblem(localized(.loginApprovalNeeded))
                } else if let failure {
                    explainLoginItemProblem(localized(.loginChangeFailed) + " " + failure + "\n\n" + localized(.loginNeedsApplicationsFolder))
                }
            }
        )
    }

    /// Раньше при ошибке был только звуковой сигнал, и переключатель молча возвращался назад.
    private func explainLoginItemProblem(_ text: String) {
        // показываем после того, как SwiftUI закончит обновление переключателя
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = localized(.launchAtLogin)
            alert.informativeText = text
            alert.addButton(withTitle: localized(.openLoginItems))
            alert.addButton(withTitle: localized(.close))
            if alert.runModal() == .alertFirstButtonReturn {
                SMAppService.openSystemSettingsLoginItems()
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tab.title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .accessibilityAddTraits(.isHeader)
                Text("New Year Snow")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Image(nsImage: NSImage(named: "AppIcon") ?? NSApp.applicationIconImage)
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Tab bar

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases) { t in
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.78)) {
                        tab = t
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: t.symbol)
                            .font(.system(size: 18, weight: .semibold))
                            .frame(height: 20)
                        Text(t.title)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(tab == t ? Color.blue : Color.primary.opacity(0.75))
                    .frame(width: 86, height: 50)
                    .background {
                        if tab == t {
                            Capsule()
                                .fill(Color.primary.opacity(0.12))
                                .matchedGeometryEffect(id: "tab", in: tabSelection)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == t ? .isSelected : [])
            }
        }
        .padding(5)
        .liquidGlass(in: Capsule())
    }

    // MARK: - Tabs

    private var snowTab: some View {
        VStack(spacing: 16) {
            Card {
                ToggleRow(symbol: "snowflake", color: .blue, title: localized(.snowfall),
                          isOn: $s.snowEnabled, divider: false)
                VStack(spacing: 0) {
                    SliderRow(symbol: "circle.grid.3x3.fill", color: .cyan, title: localized(.density),
                              value: $s.density, range: 0.1...2.5, format: "%.1f×")
                    SliderRow(symbol: "textformat.size", color: .indigo, title: localized(.flakeSize),
                              value: $s.flakeSize, range: 0.3...2.0, format: "%.1f×")
                    SliderRow(symbol: "arrow.down", color: .teal, title: localized(.fallSpeed),
                              value: $s.fallSpeed, range: 0.3...2.5, format: "%.1f×")
                    SliderRow(symbol: "wind", color: .mint, title: localized(.wind),
                              value: $s.wind, range: 0.0...3.0, format: "%.1f×")
                    SliderRow(symbol: "mountain.2.fill", color: .purple, title: localized(.accumulation),
                              value: $s.accumulation, range: 0.0...4.0, format: "%.1f×")
                    SliderRow(symbol: "arrow.up.to.line", color: .orange, title: localized(.maxDriftHeight),
                              value: $s.maxHeight, range: 10...80, format: "%.0f px")
                }
                .disabled(!s.snowEnabled)
                .opacity(s.snowEnabled ? 1 : 0.4)
            }

            VStack(spacing: 8) {
                Card {
                    ToggleRow(symbol: "macwindow", color: .orange, title: localized(.snowOnWindows),
                              isOn: $s.snowOnWindows, divider: false)
                }
                Footnote(localized(.snowOnWindowsNote))
            }

            VStack(spacing: 8) {
                Card {
                    ToggleRow(symbol: "hand.tap.fill", color: .cyan, title: localized(.sculpt),
                              isOn: $s.sculpt, divider: false)
                }
                Footnote(localized(.sculptNote))
            }

            Card {
                ActionRow(symbol: "eraser.fill", color: .pink, title: localized(.drifts),
                          button: localized(.clear), divider: false) {
                    s.clearToken += 1
                }
            }
        }
    }

    private var tractorTab: some View {
        VStack(spacing: 16) {
            Card {
                SkinPicker(selection: $s.tractorSkin)
            }

            Card {
                ToggleRow(symbol: "gearshape.2.fill", color: .red, title: localized(.tractorRunning),
                          isOn: $s.tractorEnabled, divider: false)
                VStack(spacing: 0) {
                    SliderRow(symbol: "speedometer", color: .orange, title: localized(.speed),
                              value: $s.tractorSpeed, range: 40...260, format: "%.0f " + localized(.pixelsPerSecond))
                    SliderRow(symbol: "arrow.up.left.and.arrow.down.right", color: .teal, title: localized(.size),
                              value: $s.tractorScale, range: 0.4...1.6, format: "%.1f×")
                }
                .disabled(!s.tractorEnabled)
                .opacity(s.tractorEnabled ? 1 : 0.4)
            }

            VStack(spacing: 8) {
                Card {
                    ToggleRow(symbol: "burst.fill", color: .orange, title: localized(.plowSnowmen),
                              isOn: $s.plowSnowmen, divider: false)
                }
                Footnote(localized(.plowSnowmenNote))
            }

            Card {
                ActionRow(symbol: "arrow.counterclockwise", color: .blue, title: localized(.tractorFromStart),
                          button: localized(.restart), divider: false) {
                    s.restartToken += 1
                }
            }
        }
    }

    private var generalTab: some View {
        VStack(spacing: 16) {
            Card {
                RowFrame(divider: false) {
                    HStack(spacing: 12) {
                        IconBadge(symbol: "globe", color: .blue)
                        Text(localized(.language))
                        Spacer(minLength: 8)
                        Picker(localized(.language), selection: $s.language) {
                            ForEach(AppLanguage.allCases) { language in
                                Text(language.displayName).tag(language.rawValue)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .fixedSize()
                    }
                }
            }

            VStack(spacing: 8) {
                Card {
                    ToggleRow(symbol: "eye.fill", color: .indigo, title: localized(.showOnScreen),
                              isOn: $s.overlayVisible, divider: false)
                    ToggleRow(symbol: "square.on.square", color: .blue,
                              title: localized(.allSpaces),
                              isOn: $s.allSpaces, divider: true)
                    ToggleRow(symbol: "power", color: .teal, title: localized(.launchAtLogin),
                              isOn: launchAtLoginBinding, divider: true)
                    RowFrame(divider: true) {
                        HStack(spacing: 12) {
                            IconBadge(symbol: "bolt.fill", color: .green)
                            Text(localized(.frameRate))
                            Spacer(minLength: 8)
                            CapsuleSegmented(selection: $s.fps, options: [20, 30, 60]) { "\($0)" }
                                .frame(width: 150)
                        }
                    }
                }
                Footnote(localized(.frameRateNote))
            }

            VStack(spacing: 8) {
                Card {
                    ActionRow(symbol: "arrow.triangle.2.circlepath", color: .gray,
                              title: localized(.defaultSettings), button: localized(.reset), divider: false) {
                        s.resetToDefaults()
                    }
                }
                Footnote(localized(.closeWindowNote))
            }
        }
    }
}

// MARK: - Building blocks

private extension View {
    /// Liquid Glass на macOS 26+, иначе обычный материал с тонким бликом по краю.
    @ViewBuilder
    func liquidGlass<S: InsettableShape>(in shape: S) -> some View {
        #if compiler(>=6.2)   // glassEffect есть только в SDK из Xcode 26 и новее
        if #available(macOS 26.0, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self.materialGlass(in: shape)
        }
        #else
        self.materialGlass(in: shape)
        #endif
    }

    func materialGlass<S: InsettableShape>(in shape: S) -> some View {
        self
            .background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
    }
}

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

/// Зимний фон: мягкий градиент и два цветных пятна. Статичный — не тратит энергию.
private struct WinterBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            LinearGradient(
                colors: dark
                    ? [Color(red: 0.05, green: 0.07, blue: 0.18), Color(red: 0.02, green: 0.02, blue: 0.05)]
                    : [Color(red: 0.86, green: 0.92, blue: 1.00), Color(red: 0.95, green: 0.95, blue: 0.97)],
                startPoint: .top, endPoint: .bottom)
            blob(.cyan, opacity: dark ? 0.22 : 0.30).offset(x: 170, y: -270)
            blob(.purple, opacity: dark ? 0.28 : 0.18).offset(x: -190, y: -120)
        }
    }

    private func blob(_ color: Color, opacity: Double) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(opacity), color.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: 210))
            .frame(width: 420, height: 420)
    }
}

/// Сгруппированная карточка в стиле iOS.
private struct Card<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        VStack(spacing: 0) { content }
            .padding(.vertical, 4)
            .background(shape.fill(Color.white.opacity(scheme == .dark ? 0.09 : 0.85)))
            .overlay(shape.strokeBorder(Color.white.opacity(scheme == .dark ? 0.10 : 0.60), lineWidth: 0.8))
    }
}

/// Выбор скина трактора: кружки-образцы с подписью.
private struct SkinPicker: View {
    @Binding var selection: String
    /// подписи скинов зависят от языка — перерисовываемся при его смене
    @ObservedObject private var settings = Settings.shared
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(localized(.vehicleSkin))
                .font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(TractorSkin.all) { skin in
                    Button {
                        selection = skin.id
                    } label: {
                        VStack(spacing: 5) {
                            swatch(skin)
                                .frame(width: 38, height: 38)
                                .overlay(Circle().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
                                .padding(3)
                                .overlay(
                                    Circle().strokeBorder(selection == skin.id ? Color.blue : Color.clear, lineWidth: 2.5)
                                )
                            Text(skin.name)
                                .font(.system(size: 11, weight: selection == skin.id ? .semibold : .regular))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(skin.name)
                    .accessibilityAddTraits(selection == skin.id ? .isSelected : [])
                }
            }
        }
        .padding(16)
    }

    @ViewBuilder
    private func swatch(_ skin: TractorSkin) -> some View {
        Circle().fill(LinearGradient(
            colors: [skin.light, skin.mid, skin.dark],
            startPoint: .top, endPoint: .bottom))
            .overlay(
                Image(systemName: skin.kind.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.45), radius: 1.5)
            )
    }
}

/// Пояснение под карточкой.
private struct Footnote: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
    }
}

/// Цветной значок с символом.
private struct IconBadge: View {
    let symbol: String
    let color: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color.gradient)
            )
            .accessibilityHidden(true)
    }
}

/// Общая рамка строки: отступы, минимальная высота и разделитель сверху.
private struct RowFrame<Content: View>: View {
    let divider: Bool
    private let content: Content

    init(divider: Bool, @ViewBuilder content: () -> Content) {
        self.divider = divider
        self.content = content()
    }

    var body: some View {
        content
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 50)
            .overlay(alignment: .top) {
                if divider {
                    Divider().padding(.leading, 58).padding(.trailing, 16)
                }
            }
    }
}

/// Переключатель-капсула как в новой iOS: широкая дорожка и вытянутый бегунок.
private struct CapsuleSwitchStyle: ToggleStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.7)) {
                configuration.isOn.toggle()
            }
        } label: {
            Capsule()
                .fill(configuration.isOn ? Color.green : Color.primary.opacity(0.16))
                .frame(width: 52, height: 26)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 30, height: 22)
                        .padding(2)
                        .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct ToggleRow: View {
    let symbol: String
    let color: Color
    let title: String
    @Binding var isOn: Bool
    var divider = true

    var body: some View {
        RowFrame(divider: divider) {
            HStack(spacing: 12) {
                IconBadge(symbol: symbol, color: color)
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
                Spacer(minLength: 8)
                Toggle(title, isOn: $isOn)
                    .toggleStyle(CapsuleSwitchStyle())
                    // VoiceOver видит обычный системный переключатель с названием
                    .accessibilityRepresentation { Toggle(title, isOn: $isOn) }
            }
        }
    }
}

private struct SliderRow: View {
    let symbol: String
    let color: Color
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let format: String
    var divider = true

    var body: some View {
        RowFrame(divider: divider) {
            HStack(spacing: 12) {
                IconBadge(symbol: symbol, color: color)
                VStack(spacing: 2) {
                    HStack {
                        Text(title)
                        Spacer(minLength: 8)
                        Text(String(format: format, value))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: $value, in: range)
                        .tint(.blue)
                        .accessibilityLabel(title)
                }
            }
        }
    }
}

private struct ActionRow: View {
    let symbol: String
    let color: Color
    let title: String
    let button: String
    var divider = true
    let action: () -> Void

    var body: some View {
        RowFrame(divider: divider) {
            HStack(spacing: 12) {
                IconBadge(symbol: symbol, color: color)
                Text(title)
                Spacer(minLength: 8)
                Button(button, action: action)
                    .buttonStyle(CapsuleButtonStyle())
            }
        }
    }
}

private struct CapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Color.blue)
            .padding(.horizontal, 14)
            .frame(height: 30)
            .background(Capsule().fill(Color.blue.opacity(configuration.isPressed ? 0.26 : 0.13)))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .contentShape(Capsule())
    }
}

private struct CapsuleSegmented<Value: Hashable>: View {
    @Binding var selection: Value
    let options: [Value]
    let label: (Value) -> String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                Button {
                    selection = option
                } label: {
                    Text(label(option))
                        .font(.system(size: 13, weight: selection == option ? .semibold : .regular))
                        .frame(maxWidth: .infinity)
                        .frame(height: 26)
                        .background {
                            if selection == option {
                                Capsule()
                                    .fill(Color(nsColor: .controlColor))
                                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == option ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Capsule().fill(Color.primary.opacity(0.08)))
    }
}
