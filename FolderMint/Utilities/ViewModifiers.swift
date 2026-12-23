import SwiftUI

struct StudioCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 14
    var isSelected: Bool = false
    var isHovered: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.background.secondary)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? Color.accentColor
                            : (isHovered ? Color.primary.opacity(0.18) : Color.primary.opacity(0.08)),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .shadow(
                color: Color.black.opacity(isHovered || isSelected ? 0.09 : 0.04),
                radius: isHovered || isSelected ? 10 : 4,
                y: isHovered || isSelected ? 4 : 2
            )
    }
}

extension View {
    func studioCard(cornerRadius: CGFloat = 14, isSelected: Bool = false, isHovered: Bool = false) -> some View {
        modifier(StudioCardModifier(cornerRadius: cornerRadius, isSelected: isSelected, isHovered: isHovered))
    }
}

// MARK: - Native Liquid Glass & Modern Button Helpers

extension View {
    /// Secondary modern capsule button using native Liquid Glass on macOS 26+, with capsule bordered fallback on macOS 14–25.
    @ViewBuilder
    func studioGlassButton() -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
        } else {
            self
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
        #else
        self
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
        #endif
    }

    /// Primary call-to-action capsule button using native prominent Liquid Glass on macOS 26+, with capsule borderedProminent fallback.
    @ViewBuilder
    func studioGlassProminentButton() -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
        } else {
            self
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
        }
        #else
        self
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
        #endif
    }

    /// Circular icon button using native Liquid Glass on macOS 26+, with circular bordered fallback on macOS 14–25.
    @ViewBuilder
    func studioGlassCircleButton() -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
        } else {
            self
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
        }
        #else
        self
            .buttonStyle(.bordered)
            .buttonBorderShape(.circle)
        #endif
    }

    /// Floating chrome surface backed by native Liquid Glass on macOS 26+, falling back to regularMaterial with subtle stroke.
    @ViewBuilder
    func studioGlassSurface<S: InsettableShape>(
        in shape: S,
        interactive: Bool = false,
        tint: Color? = nil
    ) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self.glassEffect(Self.makeGlass(interactive: interactive, tint: tint), in: shape)
        } else {
            self
                .background(.regularMaterial, in: shape)
                .overlay(shape.strokeBorder(Color.primary.opacity(0.10), lineWidth: 1))
        }
        #else
        self
            .background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.10), lineWidth: 1))
        #endif
    }

    /// Associates a glass element with a morphing identifier inside a `StudioGlassContainer` on macOS 26+.
    @ViewBuilder
    func studioGlassID<ID: Hashable & Sendable>(_ id: ID, in namespace: Namespace.ID) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self.glassEffectID(id, in: namespace)
        } else {
            self
        }
        #else
        self
        #endif
    }

    /// Enables soft scroll edge fade under floating chrome on macOS 26+.
    @ViewBuilder
    func studioSoftScrollEdgeEffect(for edges: Edge.Set = [.top, .bottom]) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            self.scrollEdgeEffectStyle(.soft, for: edges)
        } else {
            self
        }
        #else
        self
        #endif
    }

    #if compiler(>=6.2)
    @available(macOS 26.0, *)
    private static func makeGlass(interactive: Bool, tint: Color?) -> Glass {
        var glass: Glass = .regular
        if let tint {
            glass = glass.tint(tint)
        }
        if interactive {
            glass = glass.interactive()
        }
        return glass
    }
    #endif
}

/// Groups neighboring Liquid Glass controls inside a native `GlassEffectContainer` on macOS 26+.
struct StudioGlassContainer<Content: View>: View {
    var spacing: CGFloat? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
        #else
        content()
        #endif
    }
}

/// Reusable capsule filter/mode pill bar using native Liquid Glass with smooth selection morphing on macOS 26+.
struct StudioFilterPillBar<Item: Hashable & Sendable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var icon: ((Item) -> String)? = nil
    var scrollable: Bool = true
    var spacing: CGFloat = 6
    var horizontalPadding: CGFloat = 12
    var verticalPadding: CGFloat = 6

    @Namespace private var glassNamespace

    var body: some View {
        if scrollable {
            ScrollView(.horizontal, showsIndicators: false) {
                pillRow
                    .padding(.vertical, 2)
                    .padding(.horizontal, 1)
            }
        } else {
            pillRow
        }
    }

    private var pillRow: some View {
        StudioGlassContainer(spacing: spacing) {
            HStack(spacing: spacing) {
                ForEach(items, id: \.self) { item in
                    let isSelected = selection == item
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            selection = item
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if let iconName = icon?(item) {
                                Image(systemName: iconName)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            Text(title(item))
                                .font(.caption.weight(isSelected ? .semibold : .medium))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.vertical, verticalPadding)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .modifier(FilterPillChrome(isSelected: isSelected, id: item, namespace: glassNamespace))
                    .id(item)
                }
            }
        }
    }
}

private struct FilterPillChrome<ID: Hashable & Sendable>: ViewModifier {
    let isSelected: Bool
    let id: ID
    let namespace: Namespace.ID

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content
                .glassEffect(
                    isSelected ? .regular.tint(.accentColor).interactive() : .regular.interactive(),
                    in: Capsule(style: .continuous)
                )
                .glassEffectID(id, in: namespace)
        } else {
            content
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.07))
                )
        }
        #else
        content
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.07))
            )
        #endif
    }
}

struct PillBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    let text: String
    var symbol: String? = nil
    var tint: Color = .secondary
    var filled: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .foregroundStyle(filled ? .white : (colorScheme == .dark ? tint.opacity(0.95) : tint))
        .background(
            Capsule(style: .continuous)
                .fill(filled ? tint : tint.opacity(colorScheme == .dark ? 0.24 : 0.14))
        )
    }
}

struct OptionalSheetFrame: ViewModifier {
    let isEmbedded: Bool
    let width: CGFloat
    let height: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        if isEmbedded {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            content
                .frame(width: width, height: height)
        }
    }
}
