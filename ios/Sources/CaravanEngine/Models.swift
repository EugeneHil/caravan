import Foundation

/// Visual style hints. Every field is optional — the renderer applies
/// sensible defaults so the backend can send only what it wants to change.
public struct CaravanStyle: Codable, Equatable {
    public var font: String?
    public var weight: String?
    public var color: String?
    public var size: Double?
    public var padding: Double?
    public var spacing: Double?
    public var alignment: String?
    public var cornerRadius: Double?
    public var background: String?
    public var height: Double?
    public var width: Double?

    public init(
        font: String? = nil,
        weight: String? = nil,
        color: String? = nil,
        size: Double? = nil,
        padding: Double? = nil,
        spacing: Double? = nil,
        alignment: String? = nil,
        cornerRadius: Double? = nil,
        background: String? = nil,
        height: Double? = nil,
        width: Double? = nil
    ) {
        self.font = font
        self.weight = weight
        self.color = color
        self.size = size
        self.padding = padding
        self.spacing = spacing
        self.alignment = alignment
        self.cornerRadius = cornerRadius
        self.background = background
        self.height = height
        self.width = width
    }
}

/// Something the client should do when the user taps a component.
/// `request` means "ask the backend" — the response is another action.
public struct CaravanAction: Codable, Equatable {
    public var type: String
    public var screen: String?
    public var params: [String: String]?
    public var url: String?
    public var text: String?
    public var body: CaravanElement?
    public var payload: [String: String]?
}

/// One node of the screen tree. Decoding is deliberately lenient: unknown
/// component types and missing optional fields never fail — the renderer
/// draws a placeholder for anything it does not recognize.
///
/// A reference type because element trees recurse (element → action → sheet
/// element), and Swift value types cannot contain themselves.
public final class CaravanElement: Codable, Equatable {
    public var type: String
    public var id: String?
    public var text: String?
    public var label: String?
    public var placeholder: String?
    public var imageUrl: String?
    public var title: String?
    public var subtitle: String?
    public var price: String?
    public var badge: String?
    public var children: [CaravanElement]?
    public var style: CaravanStyle?
    public var onTap: CaravanAction?

    private enum CodingKeys: String, CodingKey {
        case type, id, text, label, placeholder, imageUrl, title, subtitle
        case price, badge, children, style, onTap
    }

    public init(type: String = "unknown") {
        self.type = type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decodeIfPresent(String.self, forKey: .type) ?? "unknown"
        id = try container.decodeIfPresent(String.self, forKey: .id)
        text = try container.decodeIfPresent(String.self, forKey: .text)
        label = try container.decodeIfPresent(String.self, forKey: .label)
        placeholder = try container.decodeIfPresent(String.self, forKey: .placeholder)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        subtitle = try container.decodeIfPresent(String.self, forKey: .subtitle)
        price = try container.decodeIfPresent(String.self, forKey: .price)
        badge = try container.decodeIfPresent(String.self, forKey: .badge)
        children = try container.decodeIfPresent([CaravanElement].self, forKey: .children)
        style = try container.decodeIfPresent(CaravanStyle.self, forKey: .style)
        onTap = try container.decodeIfPresent(CaravanAction.self, forKey: .onTap)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(id, forKey: .id)
        try container.encodeIfPresent(text, forKey: .text)
        try container.encodeIfPresent(label, forKey: .label)
        try container.encodeIfPresent(placeholder, forKey: .placeholder)
        try container.encodeIfPresent(imageUrl, forKey: .imageUrl)
        try container.encodeIfPresent(title, forKey: .title)
        try container.encodeIfPresent(subtitle, forKey: .subtitle)
        try container.encodeIfPresent(price, forKey: .price)
        try container.encodeIfPresent(badge, forKey: .badge)
        try container.encodeIfPresent(children, forKey: .children)
        try container.encodeIfPresent(style, forKey: .style)
        try container.encodeIfPresent(onTap, forKey: .onTap)
    }

    public static func == (lhs: CaravanElement, rhs: CaravanElement) -> Bool {
        lhs.type == rhs.type
            && lhs.id == rhs.id
            && lhs.text == rhs.text
            && lhs.label == rhs.label
            && lhs.placeholder == rhs.placeholder
            && lhs.imageUrl == rhs.imageUrl
            && lhs.title == rhs.title
            && lhs.subtitle == rhs.subtitle
            && lhs.price == rhs.price
            && lhs.badge == rhs.badge
            && lhs.children == rhs.children
            && lhs.style == rhs.style
            && lhs.onTap == rhs.onTap
    }
}

/// A whole screen as delivered by the backend.
public struct CaravanScreen: Codable, Equatable {
    public var id: String
    public var title: String
    public var body: CaravanElement
}
