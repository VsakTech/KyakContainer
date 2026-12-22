//
//  KyakTheme.swift
//  KyakContainer
//

import SwiftUI

enum KyakKey {
    static let appearance = "KyakAppearance"
    static let cardCorner = "KyakCardCorner"
    static let tintedBackground = "KyakTintedBackground"
    static let startTab = "KyakStartTab"
    static let showHero = "KyakShowHero"
    static let heroTitle = "KyakHeroTitle"
    static let circleIcons = "KyakCircleIcons"
    static let cardStrength = "KyakCardStrength"
    static let showVersion = "KyakShowVersion"
    static let showFolder = "KyakShowFolder"
    static let codeSize = "KyakCodeSize"
}

enum KyakAppearance: Int {
    case system, light, dark

    // Set on the window, so sheets and full screen covers follow too.
    static func apply(_ value: KyakAppearance) {
        let style: UIUserInterfaceStyle = value == .light ? .light : value == .dark ? .dark : .unspecified
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .forEach { $0.overrideUserInterfaceStyle = style }
    }
}

private struct KyakScreen: ViewModifier {
    @AppStorage(LCAccentColor.key, store: LCUtils.appGroupUserDefault) private var accentHex = ""
    @AppStorage(KyakKey.tintedBackground, store: LCUtils.appGroupUserDefault) private var tinted = true

    func body(content: Content) -> some View {
        content
            .madeByFooter()
            .background(
                LinearGradient(
                    colors: [
                        (LCAccentColor.color(from: accentHex) ?? .accentColor).opacity(tinted ? 0.22 : 0),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .center
                )
                .ignoresSafeArea()
            )
    }
}

extension View {
    func madeByFooter() -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            Text("made by VsakTech with ❤️")
                .font(.system(size: 10))
                .opacity(0.25)
                .padding(.vertical, 2)
                .frame(maxWidth: .infinity)
                .allowsHitTesting(false)
        }
    }

    /// Tinted background plus footer, shared by every tab.
    func kyakScreen() -> some View {
        modifier(KyakScreen())
    }
}

struct KyakHeroCard<Actions: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let actions: Actions

    @AppStorage(LCAccentColor.key, store: LCUtils.appGroupUserDefault) var accentHex = ""
    @AppStorage(KyakKey.cardCorner, store: LCUtils.appGroupUserDefault) var cardCorner = 22.0

    var body: some View {
        let accent = LCAccentColor.color(from: accentHex) ?? .accentColor
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(.system(.title2, design: .rounded).bold())
                Spacer()
                ColorPicker("Accent colour", selection: LCAccentColor.binding(for: $accentHex), supportsOpacity: false)
                    .labelsHidden()
            }
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack { actions }
                .buttonStyle(.bordered)
                .font(.subheadline.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                .fill(accent.opacity(0.18))
        )
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

struct KyakRecommendedSources: View {
    let added: Set<String>
    let add: ([String]) -> Void

    @AppStorage(KyakKey.cardCorner, store: LCUtils.appGroupUserDefault) var cardCorner = 22.0

    // Official sources of each project, as listed by the project, SideStore or AltStore.
    static let all: [(name: String, about: String, url: String)] = [
        ("LiveContainer", "The original launcher", "https://github.com/LiveContainer/LiveContainer/releases/download/1.0/apps.json"),
        ("SideStore Community", "Community picks", "https://community-apps.sidestore.io/sidecommunity.json"),
        ("Feather", "On-device signer", "https://raw.githubusercontent.com/khcrysalis/Feather/main/app-repo.json"),
        ("StikDebug", "JIT enabler", "https://stikdebug.xyz/index.json"),
        ("UTM", "Virtual machines", "https://alt.getutm.app"),
        ("DolphiniOS", "GameCube and Wii", "https://altstore.oatmealdome.me"),
        ("Provenance", "Multi-console emulator", "https://provenance-emu.com/apps.json"),
        ("Flycast", "Dreamcast emulator", "https://flyinghead.github.io/flycast-builds/altstore.json"),
        ("PojavLauncher", "Minecraft Java", "https://alt.crystall1ne.dev"),
        ("Aidoku", "Manga reader", "https://raw.githubusercontent.com/Aidoku/Aidoku/altstore/apps.json")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Recommended")
                    .font(.system(.title3, design: .rounded).bold())
                Spacer()
                let missing = Self.all.map(\.url).filter { !added.contains($0) }
                if !missing.isEmpty {
                    Button("Add all") { add(missing) }
                }
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Self.all, id: \.url) { source in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(source.name)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                            Text(source.about)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Button(added.contains(source.url) ? "Added" : "Add") {
                                add([source.url])
                            }
                            .buttonStyle(.borderedProminent)
                            .font(.caption.bold())
                            .disabled(added.contains(source.url))
                        }
                        .frame(width: 140, alignment: .leading)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: cardCorner, style: .continuous)
                                .fill(Color(UIColor.secondarySystemBackground))
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

struct KyakAppearanceSections: View {
    @AppStorage("dynamicColors", store: LCUtils.appGroupUserDefault) private var dynamicColors = true
    @AppStorage(LCAccentColor.key, store: LCUtils.appGroupUserDefault) private var accentHex = ""
    @AppStorage(KyakKey.appearance, store: LCUtils.appGroupUserDefault) private var appearance = KyakAppearance.system
    @AppStorage(KyakKey.cardCorner, store: LCUtils.appGroupUserDefault) private var cardCorner = 22.0
    @AppStorage(KyakKey.tintedBackground, store: LCUtils.appGroupUserDefault) private var tinted = true
    @AppStorage(KyakKey.startTab, store: LCUtils.appGroupUserDefault) private var startTab = LCTabIdentifier.apps

    @AppStorage(KyakKey.showHero, store: LCUtils.appGroupUserDefault) private var showHero = true
    @AppStorage(KyakKey.heroTitle, store: LCUtils.appGroupUserDefault) private var heroTitle = ""
    @AppStorage(KyakKey.circleIcons, store: LCUtils.appGroupUserDefault) private var circleIcons = false
    @AppStorage(KyakKey.cardStrength, store: LCUtils.appGroupUserDefault) private var cardStrength = 0.5
    @AppStorage(KyakKey.showVersion, store: LCUtils.appGroupUserDefault) private var showVersion = true
    @AppStorage(KyakKey.showFolder, store: LCUtils.appGroupUserDefault) private var showFolder = true
    @AppStorage(KyakKey.codeSize, store: LCUtils.appGroupUserDefault) private var codeSize = 14

    private let presets = [
        ("Yellow", "FFE066"), ("Orange", "FF9F43"), ("Coral", "FF6B6B"), ("Pink", "F368E0"),
        ("Purple", "8E6CF0"), ("Blue", "2E86DE"), ("Teal", "10ACA0"), ("Green", "2ECC71")
    ]

    var body: some View {
        Section {
            Toggle("lc.settings.dynamicColors".loc, isOn: $dynamicColors)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(presets, id: \.1) { name, hex in
                        Button {
                            accentHex = hex
                        } label: {
                            Circle()
                                .fill(LCAccentColor.color(from: hex) ?? .clear)
                                .frame(width: 30, height: 30)
                                .overlay(Circle().strokeBorder(Color.primary, lineWidth: accentHex == hex ? 3 : 0))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(name)
                        .accessibilityAddTraits(accentHex == hex ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
            ColorPicker("Custom accent colour", selection: LCAccentColor.binding(for: $accentHex), supportsOpacity: false)
            if !accentHex.isEmpty {
                Button("Reset accent colour") { accentHex = "" }
            }
        } header: {
            Text("Colours")
        } footer: {
            Text("lc.settings.dynamicColors.desc".loc)
        }

        Section {
            Picker("Appearance", selection: $appearance) {
                Text("System").tag(KyakAppearance.system)
                Text("Light").tag(KyakAppearance.light)
                Text("Dark").tag(KyakAppearance.dark)
            }
            .pickerStyle(.segmented)
            Toggle("Tinted background", isOn: $tinted)
            VStack(alignment: .leading) {
                Text("Card roundness")
                Slider(value: $cardCorner, in: 6...32, step: 2)
                    .accessibilityLabel("Card roundness")
            }
            Picker("Open on launch", selection: $startTab) {
                Text("lc.tabView.sources".loc).tag(LCTabIdentifier.sources)
                Text("lc.tabView.apps".loc).tag(LCTabIdentifier.apps)
                Text("Runner").tag(LCTabIdentifier.runner)
            }
        } header: {
            Text("lc.settings.interface".loc)
        }

        Section {
            Toggle("Show header card", isOn: $showHero)
            if showHero {
                TextField("Header title (KyakContainer)", text: $heroTitle)
            }
            Toggle("Round app icons", isOn: $circleIcons)
            Toggle("Show version and bundle ID", isOn: $showVersion)
            Toggle("Show data folder name", isOn: $showFolder)
            VStack(alignment: .leading) {
                Text("Card colour strength")
                Slider(value: $cardStrength, in: 0.1...0.9)
                    .accessibilityLabel("Card colour strength")
            }
            .disabled(!dynamicColors)
        } header: {
            Text("App cards")
        }

        Section {
            Stepper("Code text size: \(codeSize)", value: $codeSize, in: 10...24)
        } header: {
            Text("Runner")
        }
    }
}
