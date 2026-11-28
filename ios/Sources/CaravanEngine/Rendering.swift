import SwiftUI

/// The one brand color the engine owns; everything else comes from the JSON.
public enum CaravanTheme {
    public static let accent = Color.orange
}

public func mapFont(_ style: CaravanStyle?) -> Font {
    if let size = style?.size {
        return .system(size: size, weight: style?.weight == "bold" ? .bold : .regular)
    }
    let base: Font
    switch style?.font {
    case "title": base = .title
    case "headline": base = .headline
    case "caption": base = .caption
    default: base = .body
    }
    return style?.weight == "bold" ? base.bold() : base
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
    case "card": return Color.gray.opacity(0.12)
    case "accentSoft": return CaravanTheme.accent.opacity(0.15)
    default: return .clear
    }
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
                    .font(.body.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(CaravanTheme.accent))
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
                    .foregroundColor(.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.15)))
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
                Color.gray.opacity(0.15)
            }
        }
        .frame(
            width: (style?.width).map { CGFloat($0) },
            height: (style?.height).map { CGFloat($0) } ?? 180
        )
        .clipShape(RoundedRectangle(cornerRadius: CGFloat(style?.cornerRadius ?? 12)))
        .clipped()
    }

    private func cardBody(_ style: CaravanStyle?) -> some View {
        VStack(alignment: .leading, spacing: style?.spacing ?? 8) {
            renderChildren()
        }
        .padding(CGFloat(style?.padding ?? 12))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(mapBackground(style?.background ?? "card"))
        .clipShape(RoundedRectangle(cornerRadius: CGFloat(style?.cornerRadius ?? 12)))
    }

    private func badgeCapsule(_ text: String) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundColor(CaravanTheme.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Capsule().fill(CaravanTheme.accent.opacity(0.15)))
    }

    @ViewBuilder
    private var itemCardBody: some View {
        VStack(alignment: .leading, spacing: 8) {
            AsyncImage(url: URL(string: element.imageUrl ?? "")) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    Color.gray.opacity(0.15)
                }
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(alignment: .topLeading) {
                if let badge = element.badge {
                    badgeCapsule(badge).padding(8)
                }
            }

            Text(element.title ?? "")
                .font(.headline)
            Text(element.price ?? "")
                .font(.title3.bold())
                .foregroundColor(CaravanTheme.accent)
            if let subtitle = element.subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(mapBackground("card"))
        .clipShape(RoundedRectangle(cornerRadius: 12))

    }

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

    private var placeholder: some View {
        PlaceholderView(element: element)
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
                .font(.caption)
        }
        .foregroundColor(.secondary)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [4]))
        )
    }
}
