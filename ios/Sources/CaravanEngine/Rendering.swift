import SwiftUI

#if canImport(UIKit)
import UIKit

/// Light/dark adaptive color built from a pair of fixed colors.
private func dynamicColor(light: Color, dark: Color) -> Color {
    Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
    })
}

#elseif canImport(AppKit)
import AppKit

private func dynamicColor(light: Color, dark: Color) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .vibrantDark]) != nil
        return isDark ? NSColor(dark) : NSColor(light)
    })
}

#else

private func dynamicColor(light: Color, dark: Color) -> Color {
    light
}

#endif

/// The design tokens the engine owns; everything else comes from the JSON.
/// The dark palette uses Guardian graphite surfaces and a soft blue accent.
public enum CaravanTheme {
    private static let accentLight = Color(red: 10 / 255, green: 132 / 255, blue: 1)
    static let accentDark = Color(red: 118 / 255, green: 182 / 255, blue: 1)
    static let backgroundDark = Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255)

    public static let accent = dynamicColor(light: accentLight, dark: accentDark)
    public static let background = dynamicColor(light: .white, dark: backgroundDark)
    /// Text and icons on filled buttons.
    public static let onAccent = Color.white
    /// Card/surface background — #F5F5F7 light, #2C2C2E dark.
    public static let surface = dynamicColor(
        light: Color(red: 245 / 255, green: 245 / 255, blue: 247 / 255),
        dark: Color(red: 44 / 255, green: 44 / 255, blue: 46 / 255)
    )
    /// Destructive accents — #D70015 light, #FF453A dark.
    public static let danger = dynamicColor(
        light: Color(red: 215 / 255, green: 0, blue: 21 / 255),
        dark: Color(red: 1, green: 69 / 255, blue: 58 / 255)
    )
    /// Hairline borders — #D2D2D7 light, #3A3A3C dark.
    public static let border = dynamicColor(
        light: Color(red: 210 / 255, green: 210 / 255, blue: 215 / 255),
        dark: Color(red: 58 / 255, green: 58 / 255, blue: 60 / 255)
    )
    /// Filled-button background — blue in light mode and graphite in dark mode.
    public static let buttonFillDark = Color(red: 53 / 255, green: 53 / 255, blue: 55 / 255)
    public static let buttonFill = dynamicColor(light: accentLight, dark: buttonFillDark)
}

/// Token font at a fixed size; `nil`/`.regular` weight produces the plain
/// system font (SwiftUI treats it as a distinct, lighter representation).
private func tokenFont(size: CGFloat, weight: Font.Weight?) -> Font {
    switch weight {
    case .some(let w) where w != .regular:
        return .system(size: size, weight: w)
    default:
        return .system(size: size)
    }
}

public func mapFont(_ style: CaravanStyle?) -> Font {
    let weight: Font.Weight? = {
        switch style?.weight {
        case "bold": return .bold
        case "regular": return .regular
        default: return nil
        }
    }()
    if let size = style?.size {
        return tokenFont(size: CGFloat(size), weight: weight)
    }
    // Token type scale: title/headline 15 semibold, body 13, caption 11.
    switch style?.font {
    case "title", "headline":
        return tokenFont(size: 15, weight: weight ?? .semibold)
    case "caption":
        return tokenFont(size: 11, weight: weight)
    default:
        return tokenFont(size: 13, weight: weight)
    }
}

public func mapColor(_ name: String?) -> Color {
    switch name {
    case "secondary": return .secondary
    case "accent": return CaravanTheme.accent
    default: return .primary
    }
}

public func mapBackground(_ name: String?) -> Color {
    switch name {
    case "card": return CaravanTheme.surface
    case "accentSoft": return CaravanTheme.accent.opacity(0.12)
    default: return .clear
    }
}

/// Token corner radii: sm 6, md 10, lg 14 — components use md by default.
enum Radius {
    static let sm = CGFloat(6)
    static let md = CGFloat(10)
    static let lg = CGFloat(14)
}

private func mapAlignment(_ name: String?) -> HorizontalAlignment {
    switch name {
    case "center": return .center
    case "trailing": return .trailing
    default: return .leading
    }
}

/// Anything that can act on backend-declared actions. The app implements it
/// with navigation + presentations; tests use a recording stub.
public protocol ActionHandling: AnyObject {
    func handle(_ action: CaravanAction)
}

/// The generic renderer: whatever component `type` arrives in the JSON,
/// it maps to a native SwiftUI view — unknown types become placeholders.
public struct ElementView: View {
    let element: CaravanElement
    let handler: ActionHandling

    public init(_ element: CaravanElement, handler: ActionHandling) {
        self.element = element
        self.handler = handler
    }

    public var body: some View {
        content
    }

    @ViewBuilder
    private var content: some View {
        let style = element.style
        switch element.type {
        case "column":
            VStack(alignment: mapAlignment(style?.alignment), spacing: style?.spacing ?? 8) {
                renderChildren()
            }
            .padding(CGFloat(style?.padding ?? 0))
        case "row":
            HStack(alignment: .center, spacing: style?.spacing ?? 8) {
                renderChildren()
            }
            .padding(CGFloat(style?.padding ?? 0))
        case "list":
            LazyVStack(alignment: .leading, spacing: style?.spacing ?? 8) {
                renderChildren()
            }
            .padding(CGFloat(style?.padding ?? 0))
        case "text":
            Text(element.text ?? "")
                .font(mapFont(style))
                .foregroundColor(mapColor(style?.color))
        case "image":
            imageView(style)
        case "button":
            Button {
                if let action = element.onTap { handler.handle(action) }
            } label: {
                Text(element.label ?? "Tap")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(CaravanTheme.onAccent)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.sm).fill(CaravanTheme.buttonFill)
                    )
            }
            .padding(CGFloat(style?.padding ?? 0))
        case "spacer":
            Spacer(minLength: CGFloat(style?.spacing ?? 8))
        case "divider":
            Divider()
        case "card":
            tappableCard(cardBody(style))
        case "badge":
            badgeCapsule(element.text ?? element.badge ?? "")
        case "itemCard":
            tappableCard(itemCardBody)
        case "searchBar":
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                Text(element.placeholder ?? "Search")
                    .font(mapFont(CaravanStyle(font: "body")))
                    .foregroundColor(.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Radius.md).fill(CaravanTheme.surface))
        default:
            PlaceholderView(element: element)
        }
    }

    @ViewBuilder
    private func renderChildren() -> some View {
        let children = element.children ?? []
        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
            ElementView(child, handler: handler)
        }
    }

    private func imageView(_ style: CaravanStyle?) -> some View {
        AsyncImage(url: URL(string: element.imageUrl ?? "")) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                CaravanTheme.surface
            }
        }
        .frame(
            width: (style?.width).map { CGFloat($0) },
            height: (style?.height).map { CGFloat($0) } ?? 180
        )
        .clipShape(RoundedRectangle(cornerRadius: CGFloat(style?.cornerRadius ?? Radius.md)))
        .clipped()
    }

    private func cardBody(_ style: CaravanStyle?) -> some View {
        VStack(alignment: .leading, spacing: style?.spacing ?? 8) {
            renderChildren()
        }
        .padding(CGFloat(style?.padding ?? 12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(mapBackground(style?.background ?? "card"))
        .clipShape(RoundedRectangle(cornerRadius: CGFloat(style?.cornerRadius ?? Radius.md)))
    }

    private func badgeCapsule(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(CaravanTheme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(CaravanTheme.accent.opacity(0.12)))
    }

    @ViewBuilder
    private var itemCardBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: element.imageUrl ?? "")) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    CaravanTheme.surface
                }
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(alignment: .topLeading) {
                if let badge = element.badge {
                    badgeCapsule(badge).padding(8)
                }
            }

            Text(element.title ?? "")
                .font(mapFont(CaravanStyle(font: "headline")))
            Text(element.price ?? "")
                .font(mapFont(CaravanStyle(font: "title")))
                .foregroundColor(CaravanTheme.accent)
            if let subtitle = element.subtitle {
                Text(subtitle)
                    .font(mapFont(CaravanStyle(font: "caption")))
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(mapBackground("card"))
        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
    }

    /// Wraps card content in a tap target when the backend declared an action,
    /// and makes the whole surface hit-testable, not just the visible content.
    @ViewBuilder
    private func tappableCard<Content: View>(_ content: Content) -> some View {
        if let action = element.onTap {
            Button {
                handler.handle(action)
            } label: {
                content.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

/// Visible placeholder for component types this client does not know:
/// old clients degrade gracefully instead of crashing on new schemas.
public struct PlaceholderView: View {
    let element: CaravanElement

    public init(element: CaravanElement) {
        self.element = element
    }

    public var caption: String {
        "Unknown: \(element.type)"
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle")
            Text(caption)
                .font(mapFont(CaravanStyle(font: "caption")))
        }
        .foregroundColor(.secondary)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.sm)
                .strokeBorder(CaravanTheme.border, style: StrokeStyle(lineWidth: 1, dash: [4]))
        )
    }
}
