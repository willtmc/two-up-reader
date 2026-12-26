import Foundation

private let readwisePathSegmentAllowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))

private func isValidIPv4(_ labels: [Substring]) -> Bool {
    guard labels.count == 4 else { return false }
    return labels.allSatisfy { label in
        guard !label.isEmpty, label.allSatisfy(\.isASCII), label.allSatisfy(\.isNumber) else { return false }
        return UInt8(label) != nil
    }
}

private func isValidWebHost(_ host: String) -> Bool {
    let lower = host.lowercased()
    if lower.isEmpty { return false }
    if lower == "localhost" { return true }

    // Bracketed IPv6 literals arrive in URLComponents.host either with or without brackets depending on OS version.
    if lower.contains(":") {
        let inner: Substring = (lower.hasPrefix("[") && lower.hasSuffix("]"))
            ? lower.dropFirst().dropLast()
            : lower[...]
        let ipv6Allowed = CharacterSet(charactersIn: "0123456789abcdef:.")
        return !inner.isEmpty && inner.contains(":") && inner.unicodeScalars.allSatisfy { ipv6Allowed.contains($0) }
    }

    if lower.hasPrefix(".") || lower.hasSuffix(".") || lower.contains("..") { return false }
    let labels = lower.split(separator: ".", omittingEmptySubsequences: false)
    guard labels.count >= 2, labels.allSatisfy({ !$0.isEmpty }) else { return false }

    if labels.allSatisfy({ $0.allSatisfy(\.isNumber) }) {
        return isValidIPv4(labels)
    }

    for label in labels {
        if label.hasPrefix("-") || label.hasSuffix("-") { return false }
        for scalar in label.unicodeScalars {
            if scalar.isASCII {
                let c = Character(scalar)
                if !(c.isLetter || c.isNumber || c == "-") { return false }
            }
        }
    }

    guard let tld = labels.last else { return false }
    if tld.hasPrefix("xn--") {
        return tld.count >= 5
    }
    return tld.count >= 2 && tld.allSatisfy(\.isLetter)
}

func normalizeURL(_ raw: String) -> URL? {
    var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty, text.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return nil }

    if !text.contains("://") {
        let authorityEnd = text.firstIndex(where: { $0 == "/" || $0 == "?" || $0 == "#" }) ?? text.endIndex
        let authority = text[..<authorityEnd]
        if !authority.hasPrefix("["), let colon = authority.firstIndex(of: ":") {
            let afterColon = authority[authority.index(after: colon)...]
            guard !afterColon.isEmpty, afterColon.allSatisfy(\.isASCII), afterColon.allSatisfy(\.isNumber),
                  let port = Int(afterColon), (1...65535).contains(port) else {
                return nil
            }
        }
        text = "https://" + text
    }

    guard let components = URLComponents(string: text),
          let scheme = components.scheme?.lowercased(),
          ["http", "https"].contains(scheme),
          let host = components.host,
          isValidWebHost(host),
          let url = components.url else {
        return nil
    }
    return url
}

func parseLaunchURL(arguments: [String]) -> URL? {
    var index = 0
    var afterDoubleDash = false
    while index < arguments.count {
        let arg = arguments[index]
        if !afterDoubleDash && arg.hasPrefix("-") {
            if arg == "--" {
                afterDoubleDash = true
                index += 1
                continue
            }
            if arg.hasPrefix("-psn_") || arg.contains("=") {
                index += 1
                continue
            }
            // Skip macOS defaults key-value flag pairs (e.g. -AppleLanguages en, -NS* YES).
            index += 1
            if index < arguments.count {
                let next = arguments[index]
                let lowerNext = next.lowercased()
                if !next.hasPrefix("-") && !lowerNext.hasPrefix("http://") && !lowerNext.hasPrefix("https://") {
                    index += 1
                }
            }
            continue
        }
        if let url = normalizeURL(arg) {
            return url
        }
        index += 1
    }
    return nil
}

func isAllowedExternalURL(_ url: URL) -> Bool {
    guard let scheme = url.scheme?.lowercased() else { return false }
    switch scheme {
    case "http", "https":
        return !(url.host ?? "").isEmpty
    case "mailto":
        let specifier = url.absoluteString.dropFirst("mailto:".count).trimmingCharacters(in: .whitespacesAndNewlines)
        return !specifier.isEmpty
    default:
        return false
    }
}

func matchesExpectedReaderURL(_ requestURL: URL?, expected: URL?) -> Bool {
    guard let requestURL else { return expected == nil }
    if requestURL.absoluteString == "about:blank" { return true }
    guard let expected else { return false }
    if requestURL == expected { return true }
    let reqPath = requestURL.path.isEmpty ? "/" : requestURL.path
    let expPath = expected.path.isEmpty ? "/" : expected.path
    return requestURL.scheme?.lowercased() == expected.scheme?.lowercased()
        && requestURL.host?.lowercased() == expected.host?.lowercased()
        && requestURL.port == expected.port
        && reqPath == expPath
        && requestURL.query == expected.query
}

func readwiseEndpointURL(path: String, queryItems: [URLQueryItem]? = nil) -> URL? {
    guard !path.isEmpty, !path.contains(".."), !path.contains("?"), !path.contains("#") else { return nil }
    var components = URLComponents()
    components.scheme = "https"
    components.host = "readwise.io"
    components.path = path.hasPrefix("/") ? path : "/" + path
    if let queryItems, !queryItems.isEmpty {
        components.queryItems = queryItems
    }
    guard let url = components.url, url.host?.lowercased() == "readwise.io" else { return nil }
    return url
}

func readwiseUpdateURL(docID: String) -> URL? {
    guard !docID.isEmpty,
          docID != ".",
          !docID.contains(".."),
          !docID.contains("/"),
          !docID.contains("\\"),
          let encoded = docID.addingPercentEncoding(withAllowedCharacters: readwisePathSegmentAllowed),
          !encoded.isEmpty else {
        return nil
    }
    var components = URLComponents()
    components.scheme = "https"
    components.host = "readwise.io"
    components.percentEncodedPath = "/api/v3/update/\(encoded)/"
    guard let url = components.url, url.host?.lowercased() == "readwise.io" else { return nil }
    return url
}

func readwiseReaderBaseURL() -> URL? {
    var components = URLComponents()
    components.scheme = "https"
    components.host = "read.readwise.io"
    return components.url
}

let readwiseFeedWindowDays = 30

func readwiseFeedUpdatedAfter(now: Date = Date(), days: Int = readwiseFeedWindowDays) -> String {
    now.addingTimeInterval(TimeInterval(-days * 86_400)).formatted(.iso8601)
}

func readwiseQueueQueryItems(location: String, cursor: String? = nil, updatedAfter: String? = nil) -> [URLQueryItem] {
    var queryItems = [URLQueryItem(name: "location", value: location)]
    if let updatedAfter, !updatedAfter.isEmpty {
        queryItems.append(URLQueryItem(name: "updatedAfter", value: updatedAfter))
    }
    if let cursor, !cursor.isEmpty {
        queryItems.append(URLQueryItem(name: "pageCursor", value: cursor))
    }
    return queryItems
}

enum ReadwiseDocAction: String, Sendable {
    case archive
    case saveToLater
}

func readwiseUpdateBody(action: ReadwiseDocAction, docLocation: String?, markRead: Bool) -> [String: Any] {
    switch action {
    case .saveToLater:
        return ["location": "later"]
    case .archive:
        if docLocation == "feed" {
            var update: [String: Any] = ["seen": true]
            if markRead {
                update["reading_progress"] = 1
            }
            return update
        }
        var update: [String: Any] = ["location": "archive"]
        if markRead {
            update["reading_progress"] = 1
            update["seen"] = true
        }
        return update
    }
}

// Keeps only readable top-level documents (no highlights, notes, PDFs, videos).
func slimDoc(_ raw: [String: Any], unseenOnly: Bool = false) -> [String: Any]? {
    guard let id = raw["id"] as? String, !id.isEmpty,
          raw["parent_id"] == nil || raw["parent_id"] is NSNull,
          ["article", "email", "rss"].contains(raw["category"] as? String ?? "") else { return nil }
    if unseenOnly, let opened = raw["first_opened_at"] as? String, !opened.isEmpty {
        return nil
    }
    var out: [String: Any] = ["id": id]
    for key in ["title", "author", "site_name", "source_url", "word_count", "reading_progress"] {
        if let value = raw[key], !(value is NSNull) { out[key] = value }
    }
    // A later edit or highlight shouldn't make an old save look new.
    for field in ["saved_at", "created_at"] {
        guard let stamp = raw[field] as? String,
              let date = (try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(stamp))
                  ?? (try? Date.ISO8601FormatStyle().parse(stamp)) else { continue }
        out["savedTime"] = date.timeIntervalSince1970
        break
    }
    return out
}

// One pass through a Reader location. Only the cursor determines when it is complete.
final class QueuePages {
    enum PageError: Error { case malformed, repeatedCursor }

    let unseenOnly: Bool
    let updatedAfter: String?
    var waitMessage: String?
    private(set) var cursor: String?
    private(set) var items: [[String: Any]] = []
    private var cursors = Set<String>()
    private var ids = Set<String>()

    init(location: String = "later", now: Date = Date()) {
        self.unseenOnly = location == "feed"
        self.updatedAfter = location == "feed" ? readwiseFeedUpdatedAfter(now: now) : nil
    }

    var newestFirst: [[String: Any]] {
        items.sorted { lhs, rhs in
            let a = lhs["savedTime"] as? Double ?? -.infinity
            let b = rhs["savedTime"] as? Double ?? -.infinity
            if a != b { return a > b }
            return (lhs["id"] as? String ?? "") > (rhs["id"] as? String ?? "")
        }
    }

    func append(_ page: [String: Any]) throws {
        guard let results = page["results"] as? [[String: Any]] else { throw PageError.malformed }
        if let next = page["nextPageCursor"], !(next is NSNull) {
            guard let value = next as? String, !value.isEmpty else { throw PageError.malformed }
            guard cursors.insert(value).inserted else { throw PageError.repeatedCursor }
            cursor = value
        } else {
            cursor = nil
        }
        for raw in results {
            guard let item = slimDoc(raw, unseenOnly: unseenOnly), let id = item["id"] as? String, ids.insert(id).inserted else { continue }
            items.append(item)
        }
    }

    func excludeArchived(_ id: String) {
        ids.insert(id)
        items.removeAll { $0["id"] as? String == id }
    }
}

enum QueuePick: String { case newest, oldest, alternate, random }

// Kept per queue for this session. Going back without archiving still advances Alternate.
struct QueuePicker {
    private var used = Set<String>()
    private(set) var oldestNext = false

    mutating func pick(_ choice: QueuePick, from newestFirst: [[String: Any]]) -> String? {
        if choice == .random { return newestFirst.randomElement()?["id"] as? String }
        let oldest = choice == .oldest || (choice == .alternate && oldestNext)
        let dated = newestFirst.prefix { $0["savedTime"] != nil }
        let ordered = dated.isEmpty ? newestFirst[...] : dated
        let available: ([String: Any]) -> Bool = { [used] doc in
            choice != .alternate || !used.contains(doc["id"] as? String ?? "")
        }
        let candidate = oldest ? ordered.last(where: available) : ordered.first(where: available)
        if candidate == nil { used.removeAll() }
        guard let id = (candidate ?? (oldest ? ordered.last : ordered.first))?["id"] as? String else { return nil }
        used.insert(id)
        oldestNext = !oldest
        return id
    }
}

func jsonLiteral(_ object: Any) -> String {
    let valid = JSONSerialization.isValidJSONObject(object)
        || object is String
        || object is NSNumber
        || object is Bool
        || object is NSNull
    guard valid,
          let data = try? JSONSerialization.data(withJSONObject: object, options: .fragmentsAllowed),
          let text = String(data: data, encoding: .utf8) else { return "{}" }
    return text
        .replacingOccurrences(of: "</", with: "<\\/")
        .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
        .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
}

func themeWindowAppearance(theme: String?) -> (bgHex: String, isDark: Bool?) {
    switch theme?.lowercased() {
    case "paper":
        return ("#fbf9f4", false)
    case "sepia":
        return ("#f3ead6", false)
    case "dark":
        return ("#161616", true)
    default:
        return ("#fbf9f4", nil)
    }
}
