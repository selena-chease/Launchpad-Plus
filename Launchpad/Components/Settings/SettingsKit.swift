import AppKit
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

    static let accent = dynamic(light: 0x7C6AF2, dark: 0x7C6AF2)
    static let green = dynamic(light: 0x30D158, dark: 0x30D158)
    static let yellow = dynamic(light: 0xFFD60A, dark: 0xFFD60A)
    static let orange = dynamic(light: 0xFF9F0A, dark: 0xFF9F0A)
    static let red = dynamic(light: 0xFF453A, dark: 0xFF453A)
    static let blue = dynamic(light: 0x0A84FF, dark: 0x0A84FF)
    static let pink = dynamic(light: 0xFF375F, dark: 0xFF375F)
    static let teal = dynamic(light: 0x64D2FF, dark: 0x64D2FF)
}

protocol SettingsPage: Hashable, CaseIterable where AllCases: RandomAccessCollection {
    var title: String { get }
    var symbol: String { get }
    var tint: Color { get }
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
                    .foregroundStyle(active ? .white : page.tint)
                    .frame(width: 24, height: 24)
                    .background(active ? .white.opacity(0.22) : page.tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 6))
                Text(verbatim: page.title)
                    .font(.system(size: 13, weight: active ? .semibold : .regular))
                    .foregroundStyle(active ? .white : SettingsStyle.text)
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
