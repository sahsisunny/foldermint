import SwiftUI

/// Unified header shared across all inline Quick Action pages (single Back button, clean badge, concise subtitle).
struct StudioPageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String
    let badgeIcon: String
    let badgeGradient: [Color]
    var pillText: String? = nil
    var pillTint: Color = .purple
    var showBackButton: Bool = true
    var onBack: (() -> Void)? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 14) {
            if showBackButton, let onBack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 18, height: 18)
                }
                .studioGlassCircleButton()
                .help("Back")
                .keyboardShortcut(.cancelAction)
            }

            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: badgeGradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 38, height: 38)
                Image(systemName: badgeIcon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.title3.weight(.semibold))
                    if let pillText {
                        PillBadge(text: pillText, symbol: "sparkles", tint: pillTint)
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            trailing()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }
}

extension StudioPageHeader where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String,
        badgeIcon: String,
        badgeGradient: [Color],
        pillText: String? = nil,
        pillTint: Color = .purple,
        showBackButton: Bool = true,
        onBack: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            badgeIcon: badgeIcon,
            badgeGradient: badgeGradient,
            pillText: pillText,
            pillTint: pillTint,
            showBackButton: showBackButton,
            onBack: onBack,
            trailing: { EmptyView() }
        )
    }
}

/// Clean section container used inside the right-hand controls column of all Studio pages.
struct StudioSectionCard<Content: View>: View {
    let title: String
    var stepNumber: Int? = nil
    var trailingText: String? = nil
    var trailingActionTitle: String? = nil
    var onTrailingAction: (() -> Void)? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let stepNumber {
                    Text("\(stepNumber)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(Color.accentColor.opacity(0.14)))
                }
                Text(title)
                    .font(.callout.weight(.semibold))
                Spacer()
                if let trailingActionTitle, let onTrailingAction {
                    Button(trailingActionTitle, action: onTrailingAction)
                        .font(.caption.weight(.medium))
                        .buttonStyle(.link)
                } else if let trailingText {
                    Text(trailingText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.background.secondary)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

/// Horizontal progress stepper for multi-step flows (e.g. AI Generate: Describe → Customize → Apply).
struct StudioStepperBar: View {
    struct Step: Identifiable {
        let id: Int
        let title: String
        let icon: String
    }

    let steps: [Step]
    let currentStep: Int
    var onSelectStep: ((Int) -> Void)? = nil

    @Namespace private var glassNamespace

    private var usesGlassActivePill: Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return true
        }
        return false
        #else
        return false
        #endif
    }

    var body: some View {
        StudioGlassContainer(spacing: 8) {
            HStack(spacing: 10) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    let isDone = step.id < currentStep
                    let isActive = step.id == currentStep
                    let canTap = isDone && onSelectStep != nil

                    Button {
                        if canTap {
                            onSelectStep?(step.id)
                        }
                    } label: {
                        HStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(
                                        isDone
                                            ? Color.green
                                            : (isActive
                                                ? (usesGlassActivePill ? Color.white.opacity(0.26) : Color.accentColor)
                                                : Color.primary.opacity(0.09))
                                    )
                                    .frame(width: 24, height: 24)
                                if isDone {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                } else {
                                    Text("\(step.id)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(isActive ? .white : .secondary)
                                }
                            }

                            Text(step.title)
                                .font(.caption.weight(isActive ? .semibold : .medium))
                                .foregroundStyle(
                                    isActive
                                        ? (usesGlassActivePill ? .white : .primary)
                                        : (isDone ? .primary : .secondary)
                                )
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .modifier(StepperActivePillChrome(isActive: isActive, id: step.id, namespace: glassNamespace))
                    }
                    .buttonStyle(.plain)
                    .disabled(!canTap)

                    if index < steps.count - 1 {
                        Rectangle()
                            .fill(isDone ? Color.green.opacity(0.5) : Color.primary.opacity(0.12))
                            .frame(width: 34, height: 2)
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(Color.clear)
    }
}

private struct StepperActivePillChrome: ViewModifier {
    let isActive: Bool
    let id: Int
    let namespace: Namespace.ID

    @ViewBuilder
    func body(content: Content) -> some View {
        if isActive {
            #if compiler(>=6.2)
            if #available(macOS 26.0, *) {
                content
                    .studioGlassSurface(in: Capsule(style: .continuous), interactive: false, tint: .accentColor)
                    .studioGlassID(id, in: namespace)
            } else {
                fallbackActivePill(content)
            }
            #else
            fallbackActivePill(content)
            #endif
        } else {
            content
        }
    }

    private func fallbackActivePill(_ content: Content) -> some View {
        content
            .background(
                Capsule(style: .continuous)
                    .fill(Color.accentColor.opacity(0.14))
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.accentColor.opacity(0.35), lineWidth: 1)
            )
    }
}

/// Bottom footer bar showing a helpful status hint on the left and primary CTAs on the right (no duplicate Back button!).
struct StudioFooterBar<Actions: View>: View {
    let statusIcon: String
    let statusText: String
    var statusTint: Color = .secondary
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: statusIcon)
                    .font(.caption)
                    .foregroundStyle(statusTint)
                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            StudioGlassContainer(spacing: 10) {
                actions()
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.bar)
    }
}
