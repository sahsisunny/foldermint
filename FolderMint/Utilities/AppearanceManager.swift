import AppKit
import Observation

@MainActor
@Observable
final class AppearanceManager {
    var appearance: AppAppearance {
        didSet {
            defaults.set(appearance.rawValue, forKey: DefaultsKey.appearance)
            applyToApplication()
        }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let raw = defaults.string(forKey: DefaultsKey.appearance) ?? AppAppearance.system.rawValue
        self.appearance = AppAppearance(rawValue: raw) ?? .system
    }

    func applyToApplication() {
        switch appearance {
        case .system:
            NSApp?.appearance = nil
        case .light:
            NSApp?.appearance = NSAppearance(named: .aqua)
        case .dark:
            NSApp?.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
