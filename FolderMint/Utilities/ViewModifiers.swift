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
