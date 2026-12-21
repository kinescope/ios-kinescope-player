import Foundation

public struct KinescopeVideoSubtitle: Codable {
    public let id: String
    public let description: String
    public let language: String
    public let url: String
}

extension KinescopeVideoSubtitle {

    var title: String {
        Self.title(for: language, in: Self.deviceLocale)
    }

    static var deviceLocale: Locale {
        Locale(identifier: Locale.preferredLanguages.first ?? "en")
    }

    static func title(for language: String, in locale: Locale) -> String {
        let code = language.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = locale.localizedString(forIdentifier: code)
            ?? locale.localizedString(forLanguageCode: code)
            ?? code
        guard let first = name.first else {
            return name
        }
        return String(first).uppercased(with: locale) + name.dropFirst()
    }
}

/// A track of `subtitles` decoded on its own: `description` may be absent or `null` (an auto-generated track), a
/// track without `id`, `language` or `url` is skipped instead of failing the whole list.
struct LossySubtitle: Decodable {
    let subtitle: KinescopeVideoSubtitle?

    private enum CodingKeys: String, CodingKey {
        case id
        case description
        case language
        case url
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let id = try? container.decode(String.self, forKey: .id),
              let language = try? container.decode(String.self, forKey: .language),
              let url = try? container.decode(String.self, forKey: .url),
              !url.isEmpty else {
            subtitle = nil
            return
        }
        let description = (try? container.decodeIfPresent(String.self, forKey: .description)) ?? ""
        subtitle = KinescopeVideoSubtitle(id: id, description: description, language: language, url: url)
    }
}
