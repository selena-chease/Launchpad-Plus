import AppKit
import Observation
import SwiftUI

// The look of the Settings window, modelled on Finder Plus. Launchpad Plus, AirPlay Plus and
// Clipboard Plus each have a copy of this file. Keep the copies identical.

enum SettingsStyle {
    private static func dynamic(light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: isDark ? darkAlpha : lightAlpha)
        })
    }

    static func color(_ hex: UInt32) -> Color { dynamic(light: hex, dark: hex) }

    static let window = dynamic(light: 0xFFFFFF, dark: 0x1E1E1E)
    static let sidebar = dynamic(light: 0xF2F2F2, dark: 0x262626)
    static let card = dynamic(light: 0xFFFFFF, dark: 0x2A2A2A)
    static let stroke = dynamic(light: 0x000000, dark: 0xFFFFFF, lightAlpha: 0.09, darkAlpha: 0.08)
    static let hairline = dynamic(light: 0x000000, dark: 0xFFFFFF, lightAlpha: 0.06, darkAlpha: 0.05)
    static let subtleFill = dynamic(light: 0x000000, dark: 0xFFFFFF, lightAlpha: 0.05, darkAlpha: 0.06)

    static let text = dynamic(light: 0x18181D, dark: 0xF2F2F5)
    static let secondary = dynamic(light: 0x5B5B66, dark: 0x9A9AA5)
    static let tertiary = dynamic(light: 0x6E6E78, dark: 0x91919A)
    static let greenText = dynamic(light: 0x1D7D35, dark: 0x30D158)
    static let orangeText = dynamic(light: 0x995F06, dark: 0xFF9F0A)
    static let redText = dynamic(light: 0xC2342C, dark: 0xFF7269)

    @MainActor static var accent: Color { color(AccentColor.shared.hex) }
    /// Text and symbols on the accent: white, unless the accent is too light for it.
    @MainActor static var onAccent: Color { AccentColor.isLight(AccentColor.shared.hex) ? color(0x18181D) : .white }

    static let green = dynamic(light: 0x30D158, dark: 0x30D158)
    static let yellow = dynamic(light: 0xFFD60A, dark: 0xFFD60A)
    static let orange = dynamic(light: 0xFF9F0A, dark: 0xFF9F0A)
    static let red = dynamic(light: 0xFF453A, dark: 0xFF453A)
    static let blue = dynamic(light: 0x0A84FF, dark: 0x0A84FF)
    static let pink = dynamic(light: 0xFF375F, dark: 0xFF375F)
    static let teal = dynamic(light: 0x64D2FF, dark: 0x64D2FF)
}

/// The accent color: the one of macOS, unless another one was chosen.
@MainActor @Observable final class AccentColor {
    static let shared = AccentColor()
    /// The purple of Finder Plus and the other ready-made colors, as 0xRRGGBB.
    static let presets: [UInt32] = [0x7C6AF2, 0x0A84FF, 0x30A46C, 0xE5484D, 0xF5A524, 0xD946A8]

    /// Nil follows macOS.
    var custom: UInt32?
    private(set) var system = AccentColor.systemHex
    var hex: UInt32 { custom ?? system }

    private init() {
        NotificationCenter.default.addObserver(forName: NSColor.systemColorsDidChangeNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { AccentColor.shared.system = AccentColor.systemHex }
        }
    }

    private static var systemHex: UInt32 { hex(of: .controlAccentColor) ?? 0x0A84FF }

    nonisolated static func hex(of color: NSColor) -> UInt32? {
        guard let rgb = color.usingColorSpace(.sRGB) else { return nil }
        func byte(_ value: CGFloat) -> UInt32 { UInt32((min(max(value, 0), 1) * 255).rounded()) }
        return byte(rgb.redComponent) << 16 | byte(rgb.greenComponent) << 8 | byte(rgb.blueComponent)
    }

    /// The color as it is saved, such as "7C6AF2". Nothing, or text that isn't a color, follows macOS.
    nonisolated static func hex(from text: String?) -> UInt32? {
        guard let text, text.count == 6 else { return nil }
        return UInt32(text, radix: 16)
    }
    nonisolated static func text(_ hex: UInt32?) -> String { hex.map { String(format: "%06X", $0) } ?? "" }

    /// Whether white is hard to read on it: a contrast below 3, as WCAG measures it.
    nonisolated static func isLight(_ hex: UInt32) -> Bool {
        func linear(_ byte: UInt32) -> Double {
            let value = Double(byte & 0xFF) / 255
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(hex >> 16) + 0.7152 * linear(hex >> 8) + 0.0722 * linear(hex)
        return 1.05 / (luminance + 0.05) < 3
    }
}

/// Gives the controls of a window the accent color, also when it changes.
struct AccentTint: ViewModifier {
    func body(content: Content) -> some View { content.tint(SettingsStyle.accent) }
}

/// An icon to choose for the app. The usual one comes with the app and is the first.
protocol AppIconChoice: CaseIterable, Hashable where AllCases: RandomAccessCollection {
    @MainActor var title: String { get }
    func image(px: Int) -> NSImage?
}

/// Draws app icons and puts them on the app.
enum AppIconArt {
    static func color(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    /// `draw` works in a space of 1024 by 1024 points, whatever the size of the bitmap.
    static func bitmap(px: Int, _ draw: () -> Void) -> NSBitmapImageRep? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                         isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
        draw()
        return rep
    }

    static func image(px: Int, _ draw: () -> Void) -> NSImage? {
        guard let rep = bitmap(px: px, draw) else { return nil }
        let image = NSImage(size: NSSize(width: px, height: px))
        image.addRepresentation(rep)
        return image
    }

    /// Every size macOS stores for a file's icon. It reports a fault for each one it has to make up itself.
    private static func allSizes(_ draw: () -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 512, height: 512))
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                guard let rep = bitmap(px: size * scale, draw) else { continue }
                rep.size = NSSize(width: size, height: size)
                image.addRepresentation(rep)
            }
        }
        return image
    }

    /// The rounded square behind every icon, with its shadow.
    static func background(_ top: NSColor, _ bottom: NSColor) {
        let shape = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 188, yRadius: 188)
        shadow(0.28, y: -18, blur: 36) { bottom.setFill(); shape.fill() }
        NSGradient(colors: [top, bottom])?.draw(in: shape, angle: -90)
    }

    static func shadow(_ alpha: CGFloat, y: CGFloat, blur: CGFloat, _ body: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        // Shadows ignore the scale of the context.
        let scale = NSGraphicsContext.current?.cgContext.ctm.a ?? 1
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(alpha)
        shadow.shadowOffset = NSSize(width: 0, height: y * scale)
        shadow.shadowBlurRadius = blur * scale
        shadow.set()
        body()
    }

    @MainActor private static var installed: String?

    /// Shows an icon in the Dock and puts it on the app itself, so it stays after quitting. Nil restores the icon the app comes with.
    /// An update replaces the app and the icon on it, so this is also called when the app starts.
    @MainActor static func install(_ name: String, _ draw: (() -> Void)?, defaults: UserDefaults) {
        guard name != installed else { return }
        installed = name
        let image = draw.map(allSizes)
        let bundle = Bundle.main.bundleURL
        if bundle.pathExtension.lowercased() == "app" {
            let key = "bundleIcon", wanted = name + "|" + bundle.path
            let exists = FileManager.default.fileExists(atPath: bundle.appendingPathComponent("Icon\r").path)
            // This fails harmlessly where the app can't be changed; the Dock icon still does.
            if image == nil ? exists : !exists || defaults.string(forKey: key) != wanted,
               NSWorkspace.shared.setIcon(image, forFile: bundle.path) { defaults.set(wanted, forKey: key) }
        }
        NSApp?.applicationIconImage = image
    }
}

protocol SettingsPage: Hashable, CaseIterable where AllCases: RandomAccessCollection {
    var title: String { get }
    var symbol: String { get }
    @MainActor var tint: Color { get }
}

/// The sidebar with the pages, and the chosen page next to it.
struct SettingsShell<Page: SettingsPage, Content: View>: View {
    let appName: String
    let subtitle: String
    let icon: NSImage
    @Binding var selection: Page
    var isEnabled: (Page) -> Bool = { _ in true }
    /// Only for settings that are not in a window of their own.
    var close: (title: String, action: () -> Void)?
    /// Stays below the page while it scrolls.
    var footer: AnyView?
    @ViewBuilder let content: (Page) -> Content

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().overlay(SettingsStyle.stroke)
            VStack(spacing: 0) {
                page
                if let footer {
                    Divider().overlay(SettingsStyle.stroke)
                    footer.padding(.horizontal, 24).padding(.vertical, 12)
                }
            }
        }
        .background(SettingsStyle.window)
        .tint(SettingsStyle.accent)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 9) {
                Image(nsImage: icon).resizable().frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: appName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(SettingsStyle.text)
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Text(verbatim: subtitle)
                        .font(.system(size: 10.5))
                        .foregroundStyle(SettingsStyle.tertiary)
                }
                Spacer(minLength: 0)
                if let close {
                    SettingsIconButton(close.title, symbol: "xmark.circle.fill", color: SettingsStyle.tertiary, action: close.action)
                }
            }
            .padding(.horizontal, 10)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ScrollView {
                VStack(spacing: 6) { ForEach(Page.allCases, id: \.self, content: pageButton) }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.never)

            Text(verbatim: "v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") · macOS")
                .font(.system(size: 10))
                .foregroundStyle(SettingsStyle.tertiary)
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
        }
        .padding(.horizontal, 10)
        .frame(width: 210)
        .background(SettingsStyle.sidebar)
    }

    private func pageButton(_ page: Page) -> some View {
        let active = selection == page
        return Button { selection = page } label: {
            HStack(spacing: 9) {
                Image(systemName: page.symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(active ? SettingsStyle.onAccent : page.tint)
                    .frame(width: 24, height: 24)
                    .background(active ? SettingsStyle.onAccent.opacity(0.22) : page.tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                Text(verbatim: page.title)
                    .font(.system(size: 13, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? SettingsStyle.onAccent : SettingsStyle.text)
                    .lineLimit(2).minimumScaleFactor(0.9)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(active ? SettingsStyle.accent : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled(page))
        .opacity(isEnabled(page) ? 1 : 0.4)
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(verbatim: selection.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(SettingsStyle.text)
                    .accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 16) { content(selection) }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        // Every page starts at its top.
        .id(selection)
        // Keep scrolled content out of the transparent title bar.
        .clipped()
    }
}

/// Settings in a window of their own. The sidebar already names the window, so its title is hidden.
struct SettingsWindowStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .frame(width: 800, height: 560)
            .background(SettingsStyle.window)
            .background(WindowProbe())
    }

    private struct WindowProbe: NSViewRepresentable {
        final class Probe: NSView {
            override func viewDidMoveToWindow() {
                super.viewDidMoveToWindow()
                hideTitle()
            }

            func hideTitle() {
                window?.titleVisibility = .hidden
                window?.titlebarAppearsTransparent = true
            }
        }

        func makeNSView(context: Context) -> Probe { Probe() }
        func updateNSView(_ view: Probe, context: Context) { view.hideTitle() }
    }
}

/// A titled group of settings, with a line between each two.
struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title.localizedUppercase)
                .font(.system(size: 11, weight: .semibold))
                .kerning(0.4)
                .foregroundStyle(SettingsStyle.secondary)
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 12) {
                Group(subviews: content) { rows in
                    ForEach(rows) { row in
                        if row.id != rows.first?.id { Divider().overlay(SettingsStyle.hairline) }
                        row
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SettingsStyle.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(SettingsStyle.stroke))
        }
    }
}

/// A name and an explanation on the left, and a control on the right.
struct SettingsRow<Control: View>: View {
    let title: String
    var subtitle: String?
    var subtitleColor = SettingsStyle.secondary
    @ViewBuilder let control: Control

    init(_ title: String, subtitle: String? = nil, subtitleColor: Color = SettingsStyle.secondary, @ViewBuilder control: () -> Control) {
        self.title = title
        self.subtitle = subtitle
        self.subtitleColor = subtitleColor
        self.control = control()
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(SettingsStyle.text)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle {
                    Text(verbatim: subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(subtitleColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 6)
            control
        }
    }
}

struct SettingsToggle: View {
    let title: String
    var subtitle: String?
    @Binding var isOn: Bool

    init(_ title: String, subtitle: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        _isOn = isOn
    }

    var body: some View {
        SettingsRow(title, subtitle: subtitle) {
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

/// A pop-up menu, or a segmented control where there are only a few short choices.
struct SettingsPicker<Value: Hashable, Options: View>: View {
    let title: String
    var subtitle: String?
    @Binding var selection: Value
    var isSegmented = false
    @ViewBuilder let options: Options

    init(_ title: String, subtitle: String? = nil, selection: Binding<Value>, isSegmented: Bool = false, @ViewBuilder options: () -> Options) {
        self.title = title
        self.subtitle = subtitle
        _selection = selection
        self.isSegmented = isSegmented
        self.options = options()
    }

    var body: some View {
        SettingsRow(title, subtitle: subtitle) {
            let picker = Picker(title, selection: $selection) { options }.labelsHidden().fixedSize()
            if isSegmented {
                picker.pickerStyle(.segmented)
            } else {
                picker.pickerStyle(.menu).tint(nil)
            }
        }
    }
}

/// A slider with its current value beside it.
struct SettingsSlider: View {
    let title: String
    var subtitle: String?
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double?
    let label: (Double) -> String

    init(_ title: String, subtitle: String? = nil, value: Binding<Double>, in range: ClosedRange<Double>, step: Double? = nil, label: @escaping (Double) -> String) {
        self.title = title
        self.subtitle = subtitle
        _value = value
        self.range = range
        self.step = step
        self.label = label
    }

    /// Rounded here, because a slider with a step of its own draws a mark for every step.
    private var stepped: Binding<Double> {
        Binding(get: { value }, set: { new in
            guard let step else { value = new; return }
            value = min(max((new / step).rounded() * step, range.lowerBound), range.upperBound)
        })
    }

    var body: some View {
        SettingsRow(title, subtitle: subtitle) {
            Slider(value: stepped, in: range) { Text(verbatim: title) }
                .labelsHidden()
                .controlSize(.small)
                .frame(width: 170)
                .accessibilityValue(label(value))
                .accessibilityAdjustableAction { direction in
                    let change = step ?? (range.upperBound - range.lowerBound) / 20
                    stepped.wrappedValue = min(max(value + (direction == .increment ? change : -change), range.lowerBound), range.upperBound)
                }
            Text(verbatim: label(value))
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(SettingsStyle.secondary)
                .frame(width: 42, alignment: .trailing)
                .accessibilityHidden(true)
        }
    }
}

/// The accent color. The first choice follows macOS, and the last opens the color panel.
struct SettingsAccentPicker: View {
    let title: String
    let subtitle: String
    let systemName: String
    /// Nil follows macOS.
    @Binding var selection: UInt32?

    var body: some View {
        SettingsRow(title, subtitle: subtitle) {
            HStack(spacing: 8) {
                swatch(nil)
                ForEach(AccentColor.presets, id: \.self) { swatch($0) }
                ColorPicker(title, selection: Binding(
                    get: { SettingsStyle.color(selection ?? AccentColor.shared.system) },
                    set: { if let hex = AccentColor.hex(of: NSColor($0)) { selection = hex } }
                ), supportsOpacity: false)
                .labelsHidden()
            }
        }
    }

    private func swatch(_ hex: UInt32?) -> some View {
        let color = hex ?? AccentColor.shared.system
        let name = hex == nil ? systemName : "#" + AccentColor.text(color)
        return Button { selection = hex } label: {
            Circle()
                .fill(SettingsStyle.color(color))
                .frame(width: 20, height: 20)
                .overlay {
                    if hex == nil {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AccentColor.isLight(color) ? SettingsStyle.color(0x18181D) : .white)
                    }
                }
                .overlay(Circle().strokeBorder(selection == hex ? SettingsStyle.text : .clear, lineWidth: 2))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(selection == hex ? .isSelected : [])
    }
}

/// The icons of the app, side by side.
struct SettingsIconPicker<Icon: AppIconChoice>: View {
    @Binding var selection: Icon
    @State private var previews: [Icon: NSImage] = [:]

    var body: some View {
        // Rows of four, or of three if that leaves no gap at the end.
        let columns = Icon.allCases.count % 4 != 0 && Icon.allCases.count % 3 == 0 ? 3 : 4
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
            ForEach(Icon.allCases, id: \.self, content: button)
        }
        .onAppear {
            guard previews.isEmpty else { return }
            previews = Dictionary(uniqueKeysWithValues: Icon.allCases.compactMap { icon in icon.image(px: 128).map { (icon, $0) } })
        }
    }

    private func button(_ icon: Icon) -> some View {
        let isSelected = selection == icon
        let shape = RoundedRectangle(cornerRadius: 10)
        return Button { selection = icon } label: {
            VStack(spacing: 6) {
                Group {
                    if let image = previews[icon] { Image(nsImage: image).resizable() } else { Color.clear }
                }
                .frame(width: 58, height: 58)
                Text(verbatim: icon.title)
                    .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(SettingsStyle.text)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(isSelected ? SettingsStyle.accent.opacity(0.2) : SettingsStyle.subtleFill.opacity(0.6), in: shape)
            .overlay(shape.strokeBorder(isSelected ? SettingsStyle.accent : SettingsStyle.stroke, lineWidth: isSelected ? 2 : 1))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A standard macOS push button. Its title is not in the accent color.
struct SettingsButton: View {
    let title: String
    var role: ButtonRole?
    let action: () -> Void

    init(_ title: String, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.title = title
        self.role = role
        self.action = action
    }

    var body: some View {
        Button(title, role: role, action: action)
            .buttonStyle(.bordered)
            .controlSize(.regular)
            .tint(nil)
            .fixedSize()
    }
}

/// A small button with only a symbol, for the rows of a list.
struct SettingsIconButton: View {
    let title: String
    let symbol: String
    var color = SettingsStyle.secondary
    let action: () -> Void

    init(_ title: String, symbol: String, color: Color = SettingsStyle.secondary, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.color = color
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }
}

/// An explanation below a card.
struct SettingsFootnote: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(verbatim: text)
            .font(.system(size: 11.5))
            .foregroundStyle(SettingsStyle.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
    }
}
