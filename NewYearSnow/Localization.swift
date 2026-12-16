import Foundation

/// Языки интерфейса: «как в системе» и 10 самых распространённых языков мира по числу говорящих.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, zh, hi, es, ar, fr, bn, pt, ru, id

    var id: String { rawValue }

    /// Название языка на нём самом — так его узнает человек, который на нём говорит.
    var displayName: String {
        switch self {
        case .system: return localized(.systemLanguage)
        case .en: return "English"
        case .zh: return "中文（简体）"
        case .hi: return "हिन्दी"
        case .es: return "Español"
        case .ar: return "العربية"
        case .fr: return "Français"
        case .bn: return "বাংলা"
        case .pt: return "Português"
        case .ru: return "Русский"
        case .id: return "Bahasa Indonesia"
        }
    }

    var isRightToLeft: Bool { self == .ar }

    /// Выбранный в настройках язык; «как в системе» превращается в первый подходящий
    /// язык из системных предпочтений, иначе — английский.
    static var current: AppLanguage {
        let chosen = AppLanguage(rawValue: Settings.shared.language) ?? .system
        guard chosen == .system else { return chosen }
        for identifier in Locale.preferredLanguages {
            let code = String(identifier.prefix { $0 != "-" && $0 != "_" })
            if let match = AppLanguage(rawValue: code), match != .system { return match }
        }
        return .en
    }
}

/// Все строки интерфейса.
enum TextKey: String, CaseIterable {
    // вкладки
    case tabSnow, tabTractor, tabGeneral
    // вкладка «Снег»
    case snowfall, density, flakeSize, fallSpeed, wind, accumulation, maxDriftHeight
    case snowOnWindows, snowOnWindowsNote, sculpt, sculptNote, drifts, clear
    // вкладка «Трактор»
    case vehicleSkin, tractorRunning, speed, size, pixelsPerSecond
    case plowSnowmen, plowSnowmenNote, tractorFromStart, restart
    // вкладка «Общее»
    case language, systemLanguage, showOnScreen, allSpaces, launchAtLogin
    case frameRate, frameRateNote, defaultSettings, reset, closeWindowNote
    // автозапуск
    case loginApprovalNeeded, loginChangeFailed, loginNeedsApplicationsFolder, openLoginItems, close
    // меню
    case menuShowSnow, menuShowSnowOnScreen, menuOpenSettings, menuSettings, menuHideSettings
    case menuQuit, menuWindow, menuMinimize
    // скины техники
    case skinClassic, skinForest, skinIce, skinGold, skinCandy, skinGingerbread, skinReindeer
    case skinSnowman, skinNight, skinSleigh, skinSnowSleigh, skinSnowmobile, skinNeonMobile
    case skinTrain, skinExpress, skinSnowcat, skinArctic
}

/// Строка на текущем языке интерфейса. Если перевода нет — английский вариант.
func localized(_ key: TextKey) -> String {
    let language = AppLanguage.current
    return Translations.byLanguage[language]?[key] ?? Translations.english[key] ?? key.rawValue
}

enum Translations {
    static let byLanguage: [AppLanguage: [TextKey: String]] = [
        .en: english, .zh: chinese, .hi: hindi, .es: spanish, .ar: arabic,
        .fr: french, .bn: bengali, .pt: portuguese, .ru: russian, .id: indonesian
    ]

    static let english: [TextKey: String] = [
        .tabSnow: "Snow", .tabTractor: "Tractor", .tabGeneral: "General",
        .snowfall: "Snowfall", .density: "Density", .flakeSize: "Flake size",
        .fallSpeed: "Fall speed", .wind: "Wind", .accumulation: "Snow buildup",
        .maxDriftHeight: "Max drift height", .snowOnWindows: "Snow on windows",
        .snowOnWindowsNote: "Snow settles on the top edges of windows that aren't maximized and moves along with them.",
        .sculpt: "Build snowmen with the cursor",
        .sculptNote: "Move the cursor along the snowdrift at the bottom of the screen and a snowball will roll, growing as it picks up snow. Stop, and the ball stays put. Three balls in a row close together (within 70 px) make a snowman. Click a snowman to knock it down.",
        .drifts: "Snowdrifts", .clear: "Clear",
        .vehicleSkin: "Vehicle skin", .tractorRunning: "Tractor running", .speed: "Speed", .size: "Size",
        .pixelsPerSecond: "px/s", .plowSnowmen: "Knock down snowmen",
        .plowSnowmenNote: "When on, the tractor's blade smashes snowmen in its path. Otherwise it drives past them.",
        .tractorFromStart: "Tractor from the start", .restart: "Restart",
        .language: "Language", .systemLanguage: "System", .showOnScreen: "Show on screen",
        .allSpaces: "On all desktops and in full-screen apps", .launchAtLogin: "Open at login",
        .frameRate: "Frame rate",
        .frameRateNote: "Fewer frames mean less load on the processor and battery. In Low Power Mode, macOS automatically caps it at 20 frames per second.",
        .defaultSettings: "Default settings", .reset: "Reset",
        .closeWindowNote: "Closing this window won't stop the snow. To come back, use the snowflake icon in the menu bar or the Dock icon. Clicks pass through the snow.",
        .loginApprovalNeeded: "macOS is waiting for your approval: turn on New Year Snow in Login Items in System Settings.",
        .loginChangeFailed: "Couldn't change the login setting:",
        .loginNeedsApplicationsFolder: "Opening at login works when the app is in the Applications folder.",
        .openLoginItems: "Open System Settings", .close: "Close",
        .menuShowSnow: "Show snow", .menuShowSnowOnScreen: "Show snow on screen",
        .menuOpenSettings: "Open settings", .menuSettings: "Settings…", .menuHideSettings: "Hide settings window",
        .menuQuit: "Quit", .menuWindow: "Window", .menuMinimize: "Minimize",
        .skinClassic: "Classic", .skinForest: "Evergreen", .skinIce: "Ice", .skinGold: "Gold",
        .skinCandy: "Candy", .skinGingerbread: "Gingerbread", .skinReindeer: "Reindeer",
        .skinSnowman: "Snowman", .skinNight: "Night", .skinSleigh: "Sleigh", .skinSnowSleigh: "Snowy",
        .skinSnowmobile: "Snowmobile", .skinNeonMobile: "Neon", .skinTrain: "Steam train",
        .skinExpress: "Express", .skinSnowcat: "Snowcat", .skinArctic: "Arctic"
    ]

    static let chinese: [TextKey: String] = [
        .tabSnow: "雪", .tabTractor: "拖拉机", .tabGeneral: "通用",
        .snowfall: "降雪", .density: "密度", .flakeSize: "雪花大小",
        .fallSpeed: "下落速度", .wind: "风", .accumulation: "积雪速度",
        .maxDriftHeight: "最大积雪高度", .snowOnWindows: "窗口积雪",
        .snowOnWindowsNote: "雪会落在未最大化窗口的顶部边缘，并随窗口一起移动。",
        .sculpt: "用光标堆雪人",
        .sculptNote: "在屏幕底部的雪堆上移动光标，就会滚出一个雪球，它会越滚越大并带走积雪。停下来，雪球就留在原地。相邻（70 像素以内）连续放三个雪球就能堆成雪人。点击雪人可以把它打碎。",
        .drifts: "积雪", .clear: "清除",
        .vehicleSkin: "车辆外观", .tractorRunning: "拖拉机运行", .speed: "速度", .size: "大小",
        .pixelsPerSecond: "像素/秒", .plowSnowmen: "推倒雪人",
        .plowSnowmenNote: "开启后，拖拉机的铲斗会撞碎路上的雪人；关闭时它会从雪人旁边开过。",
        .tractorFromStart: "拖拉机重新出发", .restart: "重新开始",
        .language: "语言", .systemLanguage: "跟随系统", .showOnScreen: "在屏幕上显示",
        .allSpaces: "在所有桌面和全屏应用中显示", .launchAtLogin: "登录时打开",
        .frameRate: "帧率",
        .frameRateNote: "帧数越少，处理器和电池的负担越低。在低电量模式下，macOS 会自动将帧率限制为每秒 20 帧。",
        .defaultSettings: "默认设置", .reset: "重置",
        .closeWindowNote: "关闭此窗口后雪仍会继续下。可以通过菜单栏中的雪花图标或程序坞图标回到这里。点击会穿过雪花。",
        .loginApprovalNeeded: "macOS 正在等待你的批准：请在“系统设置”中允许 New Year Snow 登录时打开。",
        .loginChangeFailed: "无法更改登录时打开的设置：",
        .loginNeedsApplicationsFolder: "当应用位于“应用程序”文件夹中时，登录时打开才会生效。",
        .openLoginItems: "打开系统设置", .close: "关闭",
        .menuShowSnow: "显示雪", .menuShowSnowOnScreen: "在屏幕上显示雪",
        .menuOpenSettings: "打开设置", .menuSettings: "设置…", .menuHideSettings: "隐藏设置窗口",
        .menuQuit: "退出", .menuWindow: "窗口", .menuMinimize: "最小化",
        .skinClassic: "经典", .skinForest: "圣诞树", .skinIce: "冰雪", .skinGold: "黄金",
        .skinCandy: "糖果", .skinGingerbread: "姜饼", .skinReindeer: "驯鹿",
        .skinSnowman: "雪人", .skinNight: "夜色", .skinSleigh: "雪橇", .skinSnowSleigh: "冰雪雪橇",
        .skinSnowmobile: "雪地摩托", .skinNeonMobile: "霓虹", .skinTrain: "蒸汽火车",
        .skinExpress: "特快列车", .skinSnowcat: "压雪车", .skinArctic: "北极"
    ]

    static let hindi: [TextKey: String] = [
        .tabSnow: "बर्फ़", .tabTractor: "ट्रैक्टर", .tabGeneral: "सामान्य",
        .snowfall: "बर्फ़बारी", .density: "घनत्व", .flakeSize: "फाहों का आकार",
        .fallSpeed: "गिरने की गति", .wind: "हवा", .accumulation: "बर्फ़ का जमाव",
        .maxDriftHeight: "ढेर की अधिकतम ऊँचाई", .snowOnWindows: "विंडो पर बर्फ़",
        .snowOnWindowsNote: "बर्फ़ उन विंडो के ऊपरी किनारों पर जमती है जो पूरी स्क्रीन पर नहीं हैं, और उन्हीं के साथ खिसकती है।",
        .sculpt: "कर्सर से हिममानव बनाएँ",
        .sculptNote: "स्क्रीन के निचले किनारे पर बर्फ़ के ढेर पर कर्सर घुमाएँ — बर्फ़ का गोला लुढ़केगा और बर्फ़ समेटते हुए बड़ा होगा। रुकें, तो गोला वहीं टिक जाएगा। पास-पास (70 px के भीतर) लगातार तीन गोले रखने पर हिममानव बन जाता है। हिममानव पर क्लिक करने से वह टूट जाता है।",
        .drifts: "बर्फ़ के ढेर", .clear: "साफ़ करें",
        .vehicleSkin: "वाहन की स्किन", .tractorRunning: "ट्रैक्टर चालू", .speed: "गति", .size: "आकार",
        .pixelsPerSecond: "px/से", .plowSnowmen: "हिममानव गिराएँ",
        .plowSnowmenNote: "चालू करने पर ट्रैक्टर का बेलचा रास्ते में आए हिममानवों को तोड़ देता है। नहीं तो ट्रैक्टर उनके पास से निकल जाता है।",
        .tractorFromStart: "ट्रैक्टर शुरू से", .restart: "फिर से शुरू करें",
        .language: "भाषा", .systemLanguage: "सिस्टम के अनुसार", .showOnScreen: "स्क्रीन पर दिखाएँ",
        .allSpaces: "सभी डेस्कटॉप और फ़ुल-स्क्रीन ऐप्स में", .launchAtLogin: "लॉग इन पर खोलें",
        .frameRate: "फ़्रेम दर",
        .frameRateNote: "कम फ़्रेम का मतलब है प्रोसेसर और बैटरी पर कम भार। लो पावर मोड में macOS इसे अपने आप 20 फ़्रेम प्रति सेकंड तक सीमित कर देता है।",
        .defaultSettings: "डिफ़ॉल्ट सेटिंग्स", .reset: "रीसेट करें",
        .closeWindowNote: "यह विंडो बंद करने पर भी बर्फ़ गिरती रहेगी। यहाँ लौटने के लिए मेन्यू बार में बर्फ़ के फाहे का आइकन या Dock का आइकन इस्तेमाल करें। क्लिक बर्फ़ के आर-पार जाते हैं।",
        .loginApprovalNeeded: "macOS आपकी मंज़ूरी का इंतज़ार कर रहा है: सिस्टम सेटिंग्स में New Year Snow को लॉग इन पर खुलने की अनुमति दें।",
        .loginChangeFailed: "लॉग इन पर खुलने की सेटिंग नहीं बदली जा सकी:",
        .loginNeedsApplicationsFolder: "यह तभी काम करता है जब ऐप Applications फ़ोल्डर में हो।",
        .openLoginItems: "सिस्टम सेटिंग्स खोलें", .close: "बंद करें",
        .menuShowSnow: "बर्फ़ दिखाएँ", .menuShowSnowOnScreen: "स्क्रीन पर बर्फ़ दिखाएँ",
        .menuOpenSettings: "सेटिंग्स खोलें", .menuSettings: "सेटिंग्स…", .menuHideSettings: "सेटिंग्स विंडो छिपाएँ",
        .menuQuit: "बाहर निकलें", .menuWindow: "विंडो", .menuMinimize: "छोटा करें",
        .skinClassic: "क्लासिक", .skinForest: "देवदार", .skinIce: "बर्फ़ीला", .skinGold: "सुनहरा",
        .skinCandy: "कैंडी", .skinGingerbread: "जिंजरब्रेड", .skinReindeer: "रेनडियर",
        .skinSnowman: "हिममानव", .skinNight: "रात", .skinSleigh: "स्लेज", .skinSnowSleigh: "हिम स्लेज",
        .skinSnowmobile: "स्नोमोबाइल", .skinNeonMobile: "नियॉन", .skinTrain: "भाप इंजन",
        .skinExpress: "एक्सप्रेस", .skinSnowcat: "स्नोकैट", .skinArctic: "आर्कटिक"
    ]

    static let spanish: [TextKey: String] = [
        .tabSnow: "Nieve", .tabTractor: "Tractor", .tabGeneral: "General",
        .snowfall: "Nevada", .density: "Densidad", .flakeSize: "Tamaño de los copos",
        .fallSpeed: "Velocidad de caída", .wind: "Viento", .accumulation: "Acumulación de nieve",
        .maxDriftHeight: "Altura máx. de la nieve", .snowOnWindows: "Nieve en las ventanas",
        .snowOnWindowsNote: "La nieve se acumula en el borde superior de las ventanas que no están maximizadas y se mueve con ellas.",
        .sculpt: "Hacer muñecos de nieve con el cursor",
        .sculptNote: "Mueve el cursor sobre la nieve de la parte inferior de la pantalla y rodará una bola que crece al recoger nieve. Detente y la bola se quedará en su sitio. Tres bolas seguidas y cerca (a menos de 70 px) forman un muñeco de nieve. Haz clic en un muñeco para derribarlo.",
        .drifts: "Montones de nieve", .clear: "Limpiar",
        .vehicleSkin: "Aspecto del vehículo", .tractorRunning: "Tractor en marcha", .speed: "Velocidad", .size: "Tamaño",
        .pixelsPerSecond: "px/s", .plowSnowmen: "Derribar muñecos de nieve",
        .plowSnowmenNote: "Si está activado, la pala del tractor derriba los muñecos de nieve que encuentra. Si no, pasa de largo.",
        .tractorFromStart: "Tractor desde el principio", .restart: "Reiniciar",
        .language: "Idioma", .systemLanguage: "Del sistema", .showOnScreen: "Mostrar en pantalla",
        .allSpaces: "En todos los escritorios y apps a pantalla completa", .launchAtLogin: "Abrir al iniciar sesión",
        .frameRate: "Fotogramas por segundo",
        .frameRateNote: "Menos fotogramas implican menos carga para el procesador y la batería. En el modo de bajo consumo, macOS lo limita automáticamente a 20 fotogramas por segundo.",
        .defaultSettings: "Ajustes por defecto", .reset: "Restablecer",
        .closeWindowNote: "Si cierras esta ventana, seguirá nevando. Puedes volver con el icono del copo de nieve en la barra de menús o con el icono del Dock. Los clics atraviesan la nieve.",
        .loginApprovalNeeded: "macOS está esperando tu aprobación: permite que New Year Snow se abra al iniciar sesión en Ajustes del Sistema.",
        .loginChangeFailed: "No se pudo cambiar la apertura al iniciar sesión:",
        .loginNeedsApplicationsFolder: "Funciona cuando la app está en la carpeta Aplicaciones.",
        .openLoginItems: "Abrir Ajustes del Sistema", .close: "Cerrar",
        .menuShowSnow: "Mostrar nieve", .menuShowSnowOnScreen: "Mostrar nieve en pantalla",
        .menuOpenSettings: "Abrir ajustes", .menuSettings: "Ajustes…", .menuHideSettings: "Ocultar ventana de ajustes",
        .menuQuit: "Salir", .menuWindow: "Ventana", .menuMinimize: "Minimizar",
        .skinClassic: "Clásico", .skinForest: "Abeto", .skinIce: "Hielo", .skinGold: "Dorado",
        .skinCandy: "Caramelo", .skinGingerbread: "Jengibre", .skinReindeer: "Reno",
        .skinSnowman: "Muñeco de nieve", .skinNight: "Nocturno", .skinSleigh: "Trineo", .skinSnowSleigh: "Nevado",
        .skinSnowmobile: "Moto de nieve", .skinNeonMobile: "Neón", .skinTrain: "Locomotora",
        .skinExpress: "Exprés", .skinSnowcat: "Pisanieves", .skinArctic: "Ártico"
    ]

    static let arabic: [TextKey: String] = [
        .tabSnow: "الثلج", .tabTractor: "الجرّار", .tabGeneral: "عام",
        .snowfall: "تساقط الثلج", .density: "الكثافة", .flakeSize: "حجم ندف الثلج",
        .fallSpeed: "سرعة السقوط", .wind: "الرياح", .accumulation: "تراكم الثلج",
        .maxDriftHeight: "أقصى ارتفاع للثلج", .snowOnWindows: "الثلج على النوافذ",
        .snowOnWindowsNote: "يتراكم الثلج على الحواف العلوية للنوافذ غير المكبّرة ويتحرك معها.",
        .sculpt: "صنع رجل ثلج بالمؤشر",
        .sculptNote: "حرّك المؤشر فوق الثلج أسفل الشاشة فتتدحرج كرة ثلج وتكبر وهي تجمع الثلج. توقّف فتستقر الكرة في مكانها. ثلاث كرات متتالية متقاربة (ضمن 70 px) تصنع رجل ثلج. انقر على رجل الثلج لتحطيمه.",
        .drifts: "أكوام الثلج", .clear: "مسح",
        .vehicleSkin: "مظهر المركبة", .tractorRunning: "تشغيل الجرّار", .speed: "السرعة", .size: "الحجم",
        .pixelsPerSecond: "px/ث", .plowSnowmen: "هدم رجال الثلج",
        .plowSnowmenNote: "عند التفعيل تحطّم جرافة الجرّار رجال الثلج في طريقها، وإلا يمرّ الجرّار بجانبهم.",
        .tractorFromStart: "الجرّار من البداية", .restart: "إعادة التشغيل",
        .language: "اللغة", .systemLanguage: "لغة النظام", .showOnScreen: "العرض على الشاشة",
        .allSpaces: "على كل سطوح المكتب وفي التطبيقات بملء الشاشة", .launchAtLogin: "الفتح عند تسجيل الدخول",
        .frameRate: "معدل الإطارات",
        .frameRateNote: "عدد إطارات أقل يعني حملًا أقل على المعالج والبطارية. في وضع الطاقة المنخفضة يحدّه macOS تلقائيًا بـ 20 إطارًا في الثانية.",
        .defaultSettings: "الإعدادات الافتراضية", .reset: "إعادة التعيين",
        .closeWindowNote: "إذا أغلقت هذه النافذة فسيستمر تساقط الثلج. للعودة إلى هنا استخدم أيقونة ندفة الثلج في شريط القائمة أو أيقونة Dock. النقرات تمر عبر الثلج.",
        .loginApprovalNeeded: "ينتظر macOS موافقتك: اسمح لـ New Year Snow بالفتح عند تسجيل الدخول في إعدادات النظام.",
        .loginChangeFailed: "تعذّر تغيير الفتح عند تسجيل الدخول:",
        .loginNeedsApplicationsFolder: "يعمل ذلك عندما يكون التطبيق في مجلد التطبيقات.",
        .openLoginItems: "فتح إعدادات النظام", .close: "إغلاق",
        .menuShowSnow: "إظهار الثلج", .menuShowSnowOnScreen: "إظهار الثلج على الشاشة",
        .menuOpenSettings: "فتح الإعدادات", .menuSettings: "الإعدادات…", .menuHideSettings: "إخفاء نافذة الإعدادات",
        .menuQuit: "إنهاء", .menuWindow: "نافذة", .menuMinimize: "تصغير",
        .skinClassic: "كلاسيكي", .skinForest: "شجرة الميلاد", .skinIce: "جليدي", .skinGold: "ذهبي",
        .skinCandy: "حلوى", .skinGingerbread: "خبز الزنجبيل", .skinReindeer: "رنّة",
        .skinSnowman: "رجل الثلج", .skinNight: "ليلي", .skinSleigh: "زلّاجة", .skinSnowSleigh: "زلّاجة ثلجية",
        .skinSnowmobile: "دراجة ثلجية", .skinNeonMobile: "نيون", .skinTrain: "قاطرة بخارية",
        .skinExpress: "سريع", .skinSnowcat: "كاسحة ثلج", .skinArctic: "القطب الشمالي"
    ]

    static let french: [TextKey: String] = [
        .tabSnow: "Neige", .tabTractor: "Tracteur", .tabGeneral: "Général",
        .snowfall: "Chute de neige", .density: "Densité", .flakeSize: "Taille des flocons",
        .fallSpeed: "Vitesse de chute", .wind: "Vent", .accumulation: "Accumulation",
        .maxDriftHeight: "Hauteur max. de neige", .snowOnWindows: "Neige sur les fenêtres",
        .snowOnWindowsNote: "La neige se dépose sur le bord supérieur des fenêtres non agrandies et se déplace avec elles.",
        .sculpt: "Faire un bonhomme de neige avec le curseur",
        .sculptNote: "Déplacez le curseur sur la neige en bas de l’écran : une boule de neige roule et grossit en ramassant la neige. Arrêtez-vous et la boule reste en place. Trois boules d’affilée, proches les unes des autres (à moins de 70 px), forment un bonhomme de neige. Cliquez sur un bonhomme pour le faire tomber.",
        .drifts: "Congères", .clear: "Effacer",
        .vehicleSkin: "Apparence du véhicule", .tractorRunning: "Tracteur en marche", .speed: "Vitesse", .size: "Taille",
        .pixelsPerSecond: "px/s", .plowSnowmen: "Renverser les bonshommes",
        .plowSnowmenNote: "Si activé, la lame du tracteur renverse les bonshommes de neige sur son passage. Sinon, il passe à côté.",
        .tractorFromStart: "Tracteur depuis le début", .restart: "Relancer",
        .language: "Langue", .systemLanguage: "Langue du système", .showOnScreen: "Afficher à l’écran",
        .allSpaces: "Sur tous les bureaux et dans les apps en plein écran", .launchAtLogin: "Ouvrir à la connexion",
        .frameRate: "Fréquence d’images",
        .frameRateNote: "Moins d’images, c’est moins de charge pour le processeur et la batterie. En mode économie d’énergie, macOS la limite automatiquement à 20 images par seconde.",
        .defaultSettings: "Réglages par défaut", .reset: "Réinitialiser",
        .closeWindowNote: "Si vous fermez cette fenêtre, la neige continue de tomber. Pour revenir ici, utilisez l’icône flocon dans la barre des menus ou l’icône du Dock. Les clics traversent la neige.",
        .loginApprovalNeeded: "macOS attend votre accord : autorisez New Year Snow à s’ouvrir à la connexion dans les Réglages Système.",
        .loginChangeFailed: "Impossible de modifier l’ouverture à la connexion :",
        .loginNeedsApplicationsFolder: "Cela fonctionne quand l’app se trouve dans le dossier Applications.",
        .openLoginItems: "Ouvrir les Réglages Système", .close: "Fermer",
        .menuShowSnow: "Afficher la neige", .menuShowSnowOnScreen: "Afficher la neige à l’écran",
        .menuOpenSettings: "Ouvrir les réglages", .menuSettings: "Réglages…", .menuHideSettings: "Masquer la fenêtre des réglages",
        .menuQuit: "Quitter", .menuWindow: "Fenêtre", .menuMinimize: "Réduire",
        .skinClassic: "Classique", .skinForest: "Sapin", .skinIce: "Glace", .skinGold: "Or",
        .skinCandy: "Bonbon", .skinGingerbread: "Pain d’épice", .skinReindeer: "Renne",
        .skinSnowman: "Bonhomme de neige", .skinNight: "Nuit", .skinSleigh: "Traîneau", .skinSnowSleigh: "Neigeux",
        .skinSnowmobile: "Motoneige", .skinNeonMobile: "Néon", .skinTrain: "Locomotive",
        .skinExpress: "Express", .skinSnowcat: "Dameuse", .skinArctic: "Arctique"
    ]

    static let bengali: [TextKey: String] = [
        .tabSnow: "তুষার", .tabTractor: "ট্র্যাক্টর", .tabGeneral: "সাধারণ",
        .snowfall: "তুষারপাত", .density: "ঘনত্ব", .flakeSize: "তুষারকণার আকার",
        .fallSpeed: "পড়ার গতি", .wind: "বাতাস", .accumulation: "তুষার জমা",
        .maxDriftHeight: "স্তূপের সর্বোচ্চ উচ্চতা", .snowOnWindows: "উইন্ডোর উপর তুষার",
        .snowOnWindowsNote: "যে উইন্ডোগুলো পুরো স্ক্রিন জুড়ে নেই, সেগুলোর উপরের কিনারায় তুষার জমে এবং উইন্ডোর সাথে সাথে সরে।",
        .sculpt: "কার্সর দিয়ে তুষারমানব বানান",
        .sculptNote: "স্ক্রিনের নিচে তুষারের স্তূপের উপর কার্সর সরান — একটি তুষারের বল গড়িয়ে চলবে এবং তুষার কুড়িয়ে বড় হবে। থামলে বলটি সেখানেই থেকে যাবে। কাছাকাছি (70 px-এর মধ্যে) পরপর তিনটি বল রাখলে তুষারমানব তৈরি হয়। তুষারমানবে ক্লিক করলে সেটি ভেঙে যায়।",
        .drifts: "তুষারের স্তূপ", .clear: "পরিষ্কার করুন",
        .vehicleSkin: "গাড়ির স্কিন", .tractorRunning: "ট্র্যাক্টর চালু", .speed: "গতি", .size: "আকার",
        .pixelsPerSecond: "px/সে", .plowSnowmen: "তুষারমানব ভেঙে দিন",
        .plowSnowmenNote: "চালু থাকলে ট্র্যাক্টরের বেলচা পথে থাকা তুষারমানবদের ভেঙে দেয়। না হলে ট্র্যাক্টর পাশ দিয়ে চলে যায়।",
        .tractorFromStart: "ট্র্যাক্টর শুরু থেকে", .restart: "আবার শুরু করুন",
        .language: "ভাষা", .systemLanguage: "সিস্টেম অনুযায়ী", .showOnScreen: "স্ক্রিনে দেখান",
        .allSpaces: "সব ডেস্কটপে এবং ফুল-স্ক্রিন অ্যাপে", .launchAtLogin: "লগইনের সময় খুলুন",
        .frameRate: "ফ্রেম রেট",
        .frameRateNote: "কম ফ্রেম মানে প্রসেসর ও ব্যাটারির উপর কম চাপ। লো পাওয়ার মোডে macOS নিজে থেকেই এটি প্রতি সেকেন্ডে 20 ফ্রেমে সীমিত করে।",
        .defaultSettings: "ডিফল্ট সেটিংস", .reset: "রিসেট করুন",
        .closeWindowNote: "এই উইন্ডো বন্ধ করলেও তুষার পড়তে থাকবে। এখানে ফিরতে মেনু বারের তুষারকণা আইকন বা Dock-এর আইকন ব্যবহার করুন। ক্লিক তুষার ভেদ করে চলে যায়।",
        .loginApprovalNeeded: "macOS আপনার অনুমোদনের অপেক্ষায়: সিস্টেম সেটিংসে New Year Snow-কে লগইনের সময় খোলার অনুমতি দিন।",
        .loginChangeFailed: "লগইনের সময় খোলার সেটিং বদলানো যায়নি:",
        .loginNeedsApplicationsFolder: "অ্যাপটি Applications ফোল্ডারে থাকলে তবেই এটি কাজ করে।",
        .openLoginItems: "সিস্টেম সেটিংস খুলুন", .close: "বন্ধ করুন",
        .menuShowSnow: "তুষার দেখান", .menuShowSnowOnScreen: "স্ক্রিনে তুষার দেখান",
        .menuOpenSettings: "সেটিংস খুলুন", .menuSettings: "সেটিংস…", .menuHideSettings: "সেটিংস উইন্ডো লুকান",
        .menuQuit: "প্রস্থান", .menuWindow: "উইন্ডো", .menuMinimize: "ছোট করুন",
        .skinClassic: "ক্লাসিক", .skinForest: "দেবদারু", .skinIce: "বরফ", .skinGold: "সোনালি",
        .skinCandy: "ক্যান্ডি", .skinGingerbread: "জিঞ্জারব্রেড", .skinReindeer: "বলগা হরিণ",
        .skinSnowman: "তুষারমানব", .skinNight: "রাত", .skinSleigh: "স্লেজ", .skinSnowSleigh: "তুষার স্লেজ",
        .skinSnowmobile: "স্নোমোবাইল", .skinNeonMobile: "নিয়ন", .skinTrain: "বাষ্পীয় ইঞ্জিন",
        .skinExpress: "এক্সপ্রেস", .skinSnowcat: "স্নোক্যাট", .skinArctic: "আর্কটিক"
    ]

    static let portuguese: [TextKey: String] = [
        .tabSnow: "Neve", .tabTractor: "Trator", .tabGeneral: "Geral",
        .snowfall: "Queda de neve", .density: "Densidade", .flakeSize: "Tamanho dos flocos",
        .fallSpeed: "Velocidade de queda", .wind: "Vento", .accumulation: "Acúmulo de neve",
        .maxDriftHeight: "Altura máx. da neve", .snowOnWindows: "Neve nas janelas",
        .snowOnWindowsNote: "A neve se acumula na borda superior das janelas que não estão maximizadas e se move junto com elas.",
        .sculpt: "Fazer bonecos de neve com o cursor",
        .sculptNote: "Passe o cursor sobre a neve na parte de baixo da tela: uma bola de neve vai rolar e crescer recolhendo a neve. Pare e a bola fica no lugar. Três bolas seguidas e próximas (até 70 px) formam um boneco de neve. Clique num boneco para derrubá-lo.",
        .drifts: "Montes de neve", .clear: "Limpar",
        .vehicleSkin: "Visual do veículo", .tractorRunning: "Trator funcionando", .speed: "Velocidade", .size: "Tamanho",
        .pixelsPerSecond: "px/s", .plowSnowmen: "Derrubar bonecos de neve",
        .plowSnowmenNote: "Se ativado, a pá do trator derruba os bonecos de neve no caminho. Caso contrário, ele passa ao lado.",
        .tractorFromStart: "Trator do início", .restart: "Reiniciar",
        .language: "Idioma", .systemLanguage: "Do sistema", .showOnScreen: "Mostrar na tela",
        .allSpaces: "Em todas as mesas e apps em tela cheia", .launchAtLogin: "Abrir ao iniciar sessão",
        .frameRate: "Taxa de quadros",
        .frameRateNote: "Menos quadros significam menos carga no processador e na bateria. No modo de pouca energia, o macOS limita automaticamente a 20 quadros por segundo.",
        .defaultSettings: "Configurações padrão", .reset: "Redefinir",
        .closeWindowNote: "Se você fechar esta janela, a neve continua caindo. Para voltar, use o ícone de floco de neve na barra de menus ou o ícone no Dock. Os cliques atravessam a neve.",
        .loginApprovalNeeded: "O macOS está aguardando sua aprovação: permita que o New Year Snow abra ao iniciar sessão nos Ajustes do Sistema.",
        .loginChangeFailed: "Não foi possível alterar a abertura ao iniciar sessão:",
        .loginNeedsApplicationsFolder: "Isso funciona quando o app está na pasta Aplicativos.",
        .openLoginItems: "Abrir Ajustes do Sistema", .close: "Fechar",
        .menuShowSnow: "Mostrar neve", .menuShowSnowOnScreen: "Mostrar neve na tela",
        .menuOpenSettings: "Abrir configurações", .menuSettings: "Configurações…", .menuHideSettings: "Ocultar janela de configurações",
        .menuQuit: "Sair", .menuWindow: "Janela", .menuMinimize: "Minimizar",
        .skinClassic: "Clássico", .skinForest: "Pinheiro", .skinIce: "Gelo", .skinGold: "Dourado",
        .skinCandy: "Doce", .skinGingerbread: "Gengibre", .skinReindeer: "Rena",
        .skinSnowman: "Boneco de neve", .skinNight: "Noturno", .skinSleigh: "Trenó", .skinSnowSleigh: "Nevado",
        .skinSnowmobile: "Moto de neve", .skinNeonMobile: "Neon", .skinTrain: "Locomotiva",
        .skinExpress: "Expresso", .skinSnowcat: "Trator de neve", .skinArctic: "Ártico"
    ]

    static let russian: [TextKey: String] = [
        .tabSnow: "Снег", .tabTractor: "Трактор", .tabGeneral: "Общее",
        .snowfall: "Снегопад", .density: "Густота", .flakeSize: "Размер снежинок",
        .fallSpeed: "Скорость падения", .wind: "Ветер", .accumulation: "Накопление сугробов",
        .maxDriftHeight: "Макс. высота сугробов", .snowOnWindows: "Снег на окнах",
        .snowOnWindowsNote: "Снег ложится на верхние края окон, которые не развёрнуты на весь экран, и двигается вместе с ними.",
        .sculpt: "Лепить снеговика курсором",
        .sculptNote: "Води курсором по сугробу у нижнего края экрана — покатится снежный ком, он растёт и забирает снег. Остановись, и ком ляжет на место. Три кома подряд рядом (в пределах 70 px) — получится снеговик. Клик по снеговику его разбивает.",
        .drifts: "Сугробы", .clear: "Очистить",
        .vehicleSkin: "Скин техники", .tractorRunning: "Трактор работает", .speed: "Скорость", .size: "Размер",
        .pixelsPerSecond: "px/с", .plowSnowmen: "Сносить снеговиков",
        .plowSnowmenNote: "Если включить, ковш трактора разбивает снеговиков на своём пути. Иначе трактор проезжает мимо них.",
        .tractorFromStart: "Трактор сначала", .restart: "Перезапустить",
        .language: "Язык", .systemLanguage: "Как в системе", .showOnScreen: "Показывать на экране",
        .allSpaces: "На всех рабочих столах и в полноэкранных приложениях", .launchAtLogin: "Запускать при входе в систему",
        .frameRate: "Частота кадров",
        .frameRateNote: "Меньше кадров — ниже нагрузка на процессор и батарею. В режиме энергосбережения macOS частота автоматически ограничивается 20 кадрами в секунду.",
        .defaultSettings: "Настройки по умолчанию", .reset: "Сбросить",
        .closeWindowNote: "Если закрыть это окно, снег продолжит идти. Вернуться сюда можно через значок снежинки в строке меню или иконку в Dock. Клики проходят сквозь снег.",
        .loginApprovalNeeded: "macOS ждёт подтверждения: включите New Year Snow в разделе «Объекты входа» Системных настроек.",
        .loginChangeFailed: "Не удалось изменить автозапуск:",
        .loginNeedsApplicationsFolder: "Автозапуск работает, когда приложение лежит в папке «Программы».",
        .openLoginItems: "Открыть «Объекты входа»", .close: "Закрыть",
        .menuShowSnow: "Показывать снег", .menuShowSnowOnScreen: "Показывать снег на экране",
        .menuOpenSettings: "Открыть настройки", .menuSettings: "Настройки…", .menuHideSettings: "Скрыть окно настроек",
        .menuQuit: "Выйти", .menuWindow: "Окно", .menuMinimize: "Свернуть",
        .skinClassic: "Классика", .skinForest: "Ёлочный", .skinIce: "Ледяной", .skinGold: "Золотой",
        .skinCandy: "Конфетный", .skinGingerbread: "Пряничный", .skinReindeer: "Олень",
        .skinSnowman: "Снеговик", .skinNight: "Ночной", .skinSleigh: "Сани", .skinSnowSleigh: "Снежные",
        .skinSnowmobile: "Снегоход", .skinNeonMobile: "Неон", .skinTrain: "Паровоз",
        .skinExpress: "Экспресс", .skinSnowcat: "Ратрак", .skinArctic: "Арктика"
    ]

    static let indonesian: [TextKey: String] = [
        .tabSnow: "Salju", .tabTractor: "Traktor", .tabGeneral: "Umum",
        .snowfall: "Hujan salju", .density: "Kepadatan", .flakeSize: "Ukuran butiran",
        .fallSpeed: "Kecepatan jatuh", .wind: "Angin", .accumulation: "Penumpukan salju",
        .maxDriftHeight: "Tinggi maks. tumpukan", .snowOnWindows: "Salju di jendela",
        .snowOnWindowsNote: "Salju menumpuk di tepi atas jendela yang tidak dimaksimalkan dan ikut bergerak bersamanya.",
        .sculpt: "Buat manusia salju dengan kursor",
        .sculptNote: "Gerakkan kursor di atas tumpukan salju di bagian bawah layar — bola salju akan menggelinding dan membesar sambil mengambil salju. Berhenti, dan bola akan diam di tempat. Tiga bola berturut-turut yang berdekatan (dalam 70 px) menjadi manusia salju. Klik manusia salju untuk menghancurkannya.",
        .drifts: "Tumpukan salju", .clear: "Bersihkan",
        .vehicleSkin: "Tampilan kendaraan", .tractorRunning: "Traktor berjalan", .speed: "Kecepatan", .size: "Ukuran",
        .pixelsPerSecond: "px/dtk", .plowSnowmen: "Tabrak manusia salju",
        .plowSnowmenNote: "Jika aktif, sekop traktor menghancurkan manusia salju di jalurnya. Jika tidak, traktor melewatinya.",
        .tractorFromStart: "Traktor dari awal", .restart: "Mulai ulang",
        .language: "Bahasa", .systemLanguage: "Ikuti sistem", .showOnScreen: "Tampilkan di layar",
        .allSpaces: "Di semua desktop dan aplikasi layar penuh", .launchAtLogin: "Buka saat login",
        .frameRate: "Laju bingkai",
        .frameRateNote: "Lebih sedikit bingkai berarti beban prosesor dan baterai lebih ringan. Dalam Mode Daya Rendah, macOS otomatis membatasinya ke 20 bingkai per detik.",
        .defaultSettings: "Pengaturan default", .reset: "Atur ulang",
        .closeWindowNote: "Jika jendela ini ditutup, salju tetap turun. Untuk kembali ke sini, gunakan ikon kepingan salju di bar menu atau ikon di Dock. Klik menembus salju.",
        .loginApprovalNeeded: "macOS menunggu persetujuan Anda: izinkan New Year Snow dibuka saat login di Pengaturan Sistem.",
        .loginChangeFailed: "Tidak dapat mengubah pembukaan saat login:",
        .loginNeedsApplicationsFolder: "Ini berfungsi jika aplikasi berada di folder Aplikasi.",
        .openLoginItems: "Buka Pengaturan Sistem", .close: "Tutup",
        .menuShowSnow: "Tampilkan salju", .menuShowSnowOnScreen: "Tampilkan salju di layar",
        .menuOpenSettings: "Buka pengaturan", .menuSettings: "Pengaturan…", .menuHideSettings: "Sembunyikan jendela pengaturan",
        .menuQuit: "Keluar", .menuWindow: "Jendela", .menuMinimize: "Minimalkan",
        .skinClassic: "Klasik", .skinForest: "Cemara", .skinIce: "Es", .skinGold: "Emas",
        .skinCandy: "Permen", .skinGingerbread: "Jahe", .skinReindeer: "Rusa kutub",
        .skinSnowman: "Manusia salju", .skinNight: "Malam", .skinSleigh: "Kereta luncur", .skinSnowSleigh: "Bersalju",
        .skinSnowmobile: "Mobil salju", .skinNeonMobile: "Neon", .skinTrain: "Lokomotif",
        .skinExpress: "Ekspres", .skinSnowcat: "Pemadat salju", .skinArctic: "Arktik"
    ]
}
