//
//  LanguageManager.swift
//  Math Camp
//

import SwiftUI
import os

/// The languages the app ships in. `system` follows the device setting.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case ar, bn, ca, cs, da, de, el, en, es, fi, fr, gu, he, hi, hr, hu, id, it, ja, kn, ko, ml, mr, ms, nb, nl
    case or, pa, pl
    case ptBR = "pt-BR"
    case ro, ru, sk, sl, sv, ta, te, th, tr, uk, ur, vi
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"

    var id: String { rawValue }

    /// Each language is shown in its own name, so a child can always find theirs.
    var nativeName: String? {
        switch self {
        case .system: nil
        case .ar: "العربية"
        case .bn: "বাংলা"
        case .ca: "Català"
        case .cs: "Čeština"
        case .da: "Dansk"
        case .de: "Deutsch"
        case .el: "Ελληνικά"
        case .en: "English"
        case .es: "Español"
        case .fi: "Suomi"
        case .fr: "Français"
        case .gu: "ગુજરાતી"
        case .he: "עברית"
        case .hi: "हिन्दी"
        case .hr: "Hrvatski"
        case .hu: "Magyar"
        case .id: "Bahasa Indonesia"
        case .it: "Italiano"
        case .ja: "日本語"
        case .kn: "ಕನ್ನಡ"
        case .ko: "한국어"
        case .ml: "മലയാളം"
        case .mr: "मराठी"
        case .ms: "Bahasa Melayu"
        case .nb: "Norsk bokmål"
        case .nl: "Nederlands"
        case .or: "ଓଡ଼ିଆ"
        case .pa: "ਪੰਜਾਬੀ"
        case .pl: "Polski"
        case .ptBR: "Português (Brasil)"
        case .ro: "Română"
        case .ru: "Русский"
        case .sk: "Slovenčina"
        case .sl: "Slovenščina"
        case .sv: "Svenska"
        case .ta: "தமிழ்"
        case .te: "తెలుగు"
        case .th: "ไทย"
        case .tr: "Türkçe"
        case .uk: "Українська"
        case .ur: "اردو"
        case .vi: "Tiếng Việt"
        case .zhHans: "简体中文"
        case .zhHant: "繁體中文"
        }
    }
}

/// Holds the language chosen in Settings and applies it immediately, with no restart.
///
/// SwiftUI views follow `locale` and `layoutDirection` through the environment. Code outside
/// views (`L10n`, `String(localized:)` call sites) reads `LanguageManager.bundle` / `LanguageManager.activeLocale`.
@Observable
final class LanguageManager {
    static let shared = LanguageManager()
    static let storageKey = "appLanguage"

    /// Read from any thread by `L10n`.
    nonisolated private static let active = OSAllocatedUnfairLock(initialState: (bundle: Bundle.main, locale: Locale.autoupdatingCurrent))

    nonisolated static var bundle: Bundle { active.withLock { $0.bundle } }
    nonisolated static var activeLocale: Locale { active.withLock { $0.locale } }

    var selection: AppLanguage {
        didSet {
            guard selection != oldValue else { return }
            UserDefaults.standard.set(selection.rawValue, forKey: Self.storageKey)
            apply()
        }
    }

    /// The locale for the SwiftUI environment.
    private(set) var locale: Locale = .autoupdatingCurrent

    /// Right-to-left for Arabic, Hebrew and Urdu. With `system` the device language decides.
    private(set) var layoutDirection: LayoutDirection = .leftToRight

    private init() {
        let stored = UserDefaults.standard.string(forKey: Self.storageKey)
        selection = stored.flatMap(AppLanguage.init(rawValue:)) ?? .system
        apply()
    }

    private func apply() {
        let bundle: Bundle
        let identifier: String
        if selection == .system {
            bundle = .main
            // The language the app actually runs in (the best match among its localizations).
            identifier = Bundle.main.preferredLocalizations.first ?? Locale.current.identifier
        } else {
            let path = Bundle.main.path(forResource: selection.rawValue, ofType: "lproj")
            bundle = path.flatMap(Bundle.init(path:)) ?? .main
            identifier = selection.rawValue
        }
        let locale = Self.latinDigitsLocale(identifier)
        Self.active.withLock { $0 = (bundle, locale) }
        self.locale = locale
        layoutDirection = Locale.Language(identifier: identifier).characterDirection == .rightToLeft
            ? .rightToLeft : .leftToRight
        // UIKit parts (navigation bar, back swipe, menus) read this when they are created;
        // HomeView rebuilds its NavigationStack when the direction changes.
        UIView.appearance().semanticContentAttribute =
            layoutDirection == .rightToLeft ? .forceRightToLeft : .forceLeftToRight
    }

    /// Children type answers on a 0–9 keypad, so numbers are always written with Western digits,
    /// also in Arabic, Bengali or Marathi, whose locales would otherwise use their own digits.
    /// Grouping and decimal separators still follow the language. The region of the device is kept.
    private static func latinDigitsLocale(_ languageIdentifier: String) -> Locale {
        var components = Locale.Components(identifier: languageIdentifier)
        if components.region == nil { components.region = Locale.current.region }
        components.numberingSystem = Locale.NumberingSystem("latn")
        return Locale(components: components)
    }
}
