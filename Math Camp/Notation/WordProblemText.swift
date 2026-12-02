//
//  WordProblemText.swift
//  Math Camp
//

import Foundation

/// Fills a word-problem template from the String Catalog.
///
/// Catalog key: `wp.<templateID>`. The arguments are positional and numbered densely in the
/// order given by `WordProblemTemplate.args` (names are `%@`, numbers `%lld`).
///
/// Slavic languages inflect the noun after a number (1 klejnot, 3 klejnoty, 5 klejnotów).
/// A translator writes `{2|klejnot|klejnoty|klejnotów}` – number argument 2 followed by the
/// forms for one | few | many. It expands to the number plus the right form ("3 klejnoty").
/// With two forms (`{2|one|other}`) the second is used for every other number.
nonisolated enum WordProblemText {
    static func string(templateID: String, values: [String: Int], names: [String: String]) -> String {
        let args = WordProblems.template(id: templateID)?.args ?? ""
        let arguments: [CVarArg] = args.map { letter -> CVarArg in
            switch letter {
            case "p": displayName(names["p"] ?? "")
            case "q": displayName(names["q"] ?? "")
            default: values[String(letter)] ?? 0
            }
        }
        let numbers = args.map { values[String($0)] }
        let format = expandPlurals(in: L10n.string("wp.\(templateID)"), numbers: numbers)
        return String(format: format, locale: LanguageManager.activeLocale, arguments: arguments)
    }

    /// Replaces every `{N|one|few|many}` with the number and its noun form.
    static func expandPlurals(in format: String, numbers: [Int?]) -> String {
        guard format.contains("{") else { return format }
        var result = ""
        var rest = Substring(format)
        while let open = rest.firstIndex(of: "{") {
            result += rest[..<open]
            guard let close = rest[open...].firstIndex(of: "}") else { break }
            let parts = rest[rest.index(after: open)..<close].split(separator: "|", omittingEmptySubsequences: false)
            let index = parts.first.flatMap { Int($0) }.map { $0 - 1 }
            if parts.count >= 3, let index, numbers.indices.contains(index), let number = numbers[index] {
                result += "\(number) \(form(number, parts.dropFirst()))"
            } else {
                result += rest[open...close]
            }
            rest = rest[rest.index(after: close)...]
        }
        return result + rest
    }

    private static func form(_ n: Int, _ forms: ArraySlice<Substring>) -> Substring {
        let index = formIndex(n, formCount: forms.count,
                              language: LanguageManager.activeLocale.language.languageCode?.identifier ?? "")
        return forms[forms.startIndex + min(index, forms.count - 1)]
    }

    /// Which of the translator's forms a number takes. The order of the forms per language is
    /// documented for translators: pl/ru/uk/hr one|few|many · cs/sk one|few|many ·
    /// sl one|two|few|other · ro one|few|other · ar zero|one|two|few|many|other · he one|two|other ·
    /// everything else one|other.
    static func formIndex(_ n: Int, formCount: Int, language: String) -> Int {
        let n = abs(n), tens = n % 100, units = n % 10
        if formCount == 2 { return n == 1 ? 0 : 1 }
        switch language {
        case "pl":
            if n == 1 { return 0 }
            return (2...4).contains(units) && !(12...14).contains(tens) ? 1 : 2
        case "cs", "sk":
            if n == 1 { return 0 }
            return (2...4).contains(n) ? 1 : 2
        case "sl":
            switch tens {
            case 1: return 0
            case 2: return 1
            case 3, 4: return 2
            default: return 3
            }
        case "ro":
            if n == 1 { return 0 }
            return n == 0 || (2...19).contains(tens) ? 1 : 2
        case "ar":
            if n == 0 { return 0 }
            if n == 1 { return 1 }
            if n == 2 { return 2 }
            if (3...10).contains(tens) { return 3 }
            if (11...99).contains(tens) { return 4 }
            return 5
        case "he":
            if n == 1 { return 0 }
            return n == 2 ? 1 : 2
        default:
            // Ukrainian, Russian, Croatian: the singular also for 21, 31, …
            if units == 1 && tens != 11 { return 0 }
            return (2...4).contains(units) && !(12...14).contains(tens) ? 1 : 2
        }
    }

    /// The first name as it is written in the current language (`name.Anna` → "Анна").
    /// Languages written in Latin script have no entry and keep the name as it is.
    static func displayName(_ name: String) -> String {
        let key = "name.\(name)"
        return L10n.hasString(key) ? L10n.string(key) : name
    }
}
