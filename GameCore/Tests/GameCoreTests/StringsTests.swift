import Foundation
import Testing

@testable import GameCore

/// Reads Strings/<language>.json, where every visible word of the app comes from.
struct Words: Decodable {
    enum Text: Decodable {
        case one(String)
        case plural([String: String])

        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer()
            if let text = try? value.decode(String.self) { self = .one(text) } else { self = .plural(try value.decode([String: String].self)) }
        }

        var forms: [String] {
            switch self {
            case .one(let text): [text]
            case .plural(let forms): Array(forms.values)
            }
        }
    }

    var text: [String: Text]
    var taunts: [String: [String]]

    static let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
    static let all: [String: Words] = {
        let folder = root.appending(path: "Strings")
        let files = try! FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return Dictionary(
            uniqueKeysWithValues: files.filter { $0.pathExtension == "json" }.map {
                ($0.deletingPathExtension().lastPathComponent, try! JSONDecoder().decode(Words.self, from: Data(contentsOf: $0)))
            })
    }()

    var counts: [String: Int] { taunts.mapValues(\.count) }
}

/// "%d" and "%@", in order. "2%" is a plain word here.
private func holes(_ text: String) -> [String] {
    text.split(separator: "%", omittingEmptySubsequences: false).dropFirst().map { "%" + $0.prefix(1) }.filter { $0 == "%d" || $0 == "%@" }
}

@Suite struct StringsTests {
    static let languages = Words.all.keys.sorted()

    @Test func theLanguagesAreThere() {
        #expect(Set(Self.languages) == ["vi", "en", "zh-Hans", "ja", "ko", "th", "id", "es", "pt-BR", "fr"])
    }

    @Test(arguments: languages) func nothingIsMissing(language: String) {
        let (english, words) = (Words.all["en"]!, Words.all[language]!)
        #expect(Set(words.text.keys).symmetricDifference(english.text.keys) == [])
        for (key, text) in words.text {
            for form in text.forms {
                #expect(!form.isEmpty)
                #expect(holes(form) == holes(english.text[key]!.forms[0]), "\(key)")
            }
        }
    }

    /// The keys that the app puts together from the names in GameCore.
    @Test func everyNameHasItsWords() {
        let text = Words.all["en"]!.text
        var keys: [String] = []
        for level in Level.all + Level.hidden {
            keys.append("level.\(level.id).title")
            if level.teaches == nil { keys.append("level.\(level.id).hint") }
        }
        for one in Technique.allCases { keys += ["name", "how", "call"].map { "technique.\(one.rawValue).\($0)" } }
        for one in FishKind.allCases { keys += ["name", "who", "dodge", "tip"].map { "fish.\(one.rawValue).\($0)" } }
        for one in KnifeStyle.allCases { keys += ["name", "about"].map { "knife.\(one.rawValue).\($0)" } }
        for one in Sass.allCases { keys += ["sass.\(one.rawValue)", "sass.\(one.rawValue).about"] }
        keys += Setting.allCases.map { "setting.\($0.rawValue)" }
        for one in ToppingKind.allCases { keys += ["topping.\(one.rawValue).name", "topping.\(one.rawValue).about"] }
        for one in Trick.allCases { keys += ["name", "how", "call"].map { "trick.\(one.rawValue).\($0)" } }
        keys += Tool.allCases.flatMap { ["tool.\($0.rawValue).name", "tool.\($0.rawValue).about"] }
        keys += Role.allCases.flatMap { ["role.\($0.rawValue).name", "role.\($0.rawValue).about"] }
        keys += Guide.allCases.map { "guide.\($0.rawValue)" }
        keys += (Level.all + Level.hidden).map { "order.\($0.order.name)" }
        keys += Dish.all.map { "dish.\($0.id)" }
        keys += (0...(Cook.mostLevel - 1) / 3).map { "cook.title.\($0)" }
        keys += Skill.allCases.flatMap { ["skill.\($0.rawValue).name", "skill.\($0.rawValue).about"] }
        keys += SkillBranch.allCases.map { "branch.\($0.rawValue)" }
        keys += Secret.allCases.flatMap { ["secret.\($0.rawValue).name", "secret.\($0.rawValue).riddle"] }
        keys += ["knives.speed", "knives.aim", "knives.power", "knives.trick", "book.fish", "book.foods", "find.duck", "find.bottle"]
        for key in keys { #expect(text[key] != nil, "\(key)") }
    }

    /// The keys written out in the app.
    @Test func everyKeyInTheAppExists() throws {
        let text = Words.all["en"]!.text
        let app = Words.root.appending(path: "App")
        var found = 0
        for case let file as URL in FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil)! where file.pathExtension == "swift" {
            for call in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "tr(\"").dropFirst() {
                let key = String(call.prefix { $0 != "\"" })
                guard !key.contains("\\") else { continue }
                found += 1
                #expect(text[key] != nil, "\(key) in \(file.lastPathComponent)")
            }
        }
        #expect(found > 40)
    }

    // MARK: Taunts

    @Test(arguments: languages) func everyFishHasSomethingToSay(language: String) {
        let words = Words.all[language]!
        let voices = FishKind.allCases.map(\.rawValue) + ["any", "soft", "bold"]
        let pools = voices.flatMap { voice in TauntCause.allCases.map { "\(voice).\($0.rawValue)" } }
        #expect(Set(words.taunts.keys).subtracting(pools) == [], "a pool nobody uses")
        for sass in Sass.allCases {
            for kind in FishKind.allCases {
                for cause in TauntCause.allCases {
                    var deck = TauntDeck(counts: words.counts, seed: 1)
                    #expect(deck.deal(kind, cause, sass: sass) != nil, "\(sass) \(kind) \(cause)")
                }
            }
        }
        #expect(words.counts.values.reduce(0, +) >= 150)
    }

    @Test(arguments: languages) func linesFitTheirBubble(language: String) {
        let lines = Words.all[language]!.taunts
        for (pool, lines) in lines {
            let cause = TauntCause(rawValue: String(pool.split(separator: ".")[1]))!
            #expect(Set(lines).count == lines.count, "twice the same line in \(pool)")
            for line in lines {
                #expect(holes(line) == [] || (cause.hasNumber && holes(line) == ["%d"]), "\(pool): \(line)")
                #expect(rows(line.replacingOccurrences(of: "%d", with: "188")) <= 2, "\(pool): \(line)")
            }
        }
    }

    /// The fish on the menu says the riddles too.
    @Test(arguments: languages) func riddlesFitTheirBubble(language: String) {
        for secret in Secret.allCases {
            for riddle in Words.all[language]!.text["secret.\(secret.rawValue).riddle"]?.forms ?? [] {
                #expect(rows(riddle) <= 3, "\(secret): \(riddle)")
            }
        }
    }

    /// How many rows a bubble needs, with letters a bit wider than the real ones.
    private func rows(_ line: String) -> Int {
        func width(_ text: some StringProtocol) -> Double {
            text.reduce(0) { sum, letter in
                switch letter {
                case "i", "l", "I", "í", "ì", "ỉ", "ĩ", "ị", "j", ".", ",", "'", "!", ":": sum + 11
                case "t", "f", "r", " ", "-", "“", "”": sum + 14
                case "m", "w", "M", "W": sum + 32
                case let wide where wide.unicodeScalars.first!.value > 0x2E80: sum + 35
                case let big where big.isUppercase: sum + 25
                default: sum + 21
                }
            }
        }
        // Chinese, Japanese and Thai break inside a run of letters.
        let breaksAnywhere = line.unicodeScalars.contains { $0.value > 0x2E80 && !(0xAC00...0xD7AF).contains($0.value) || (0x0E00...0x0E7F).contains($0.value) }
        if breaksAnywhere { return Int((width(line) / (Bubble.mostWidth - 35)).rounded(.up)) }
        var (count, used) = (1, 0.0)
        for word in line.split(separator: " ") {
            let need = width(word)
            if used > 0, used + 14 + need > Bubble.mostWidth {
                count += 1
                used = need
            } else {
                used += (used > 0 ? 14 : 0) + need
            }
        }
        return count
    }

    /// The fish are rude about chopping, and about nothing else.
    @Test(arguments: languages) func noUglyWords(language: String) {
        let ugly = Self.ugly[language]!
        for (pool, lines) in Words.all[language]!.taunts {
            for line in lines {
                // Chinese, Japanese and Thai have no spaces between words.
                // "บ้าน" is Thai for a house, and starts like the word for mad.
                let joined = line.replacing("บ้าน", with: " ")
                if ["zh-Hans", "ja", "th"].contains(language) { #expect(!ugly.contains { joined.contains($0) }, "\(pool): \(line)") }
                let words = line.lowercased().split { !$0.isLetter }.map(String.init)
                let pairs = zip(words, words.dropFirst()).map { "\($0) \($1)" }
                #expect(Set(words + pairs).isDisjoint(with: ugly), "\(pool): \(line)")
            }
        }
    }

    private static let ugly: [String: [String]] = [
        "vi": [
            "đm", "dm", "vcl", "vl", "đéo", "địt", "lồn", "cặc", "chó", "đĩ", "ngu", "óc", "khùng", "điên", "tật", "què", "mù",
            "béo", "mập", "xấu", "mẹ", "má", "cha", "ba má", "bố", "bắc kỳ", "nhà quê", "chết đi", "tự tử",
        ],
        "en": [
            "damn", "hell", "shit", "fuck", "ass", "bitch", "bastard", "stupid", "idiot", "moron", "dumb", "crazy", "insane",
            "blind", "lame", "fat", "ugly", "mother", "mom", "mama", "dad", "father", "god", "jesus", "kill", "die", "suicide", "sexy",
        ],
        "zh-Hans": ["妈", "爸", "爹", "死", "傻", "笨", "蠢", "瞎", "疯", "胖", "丑", "滚", "操", "屁", "白痴", "废物", "上帝"],
        "ja": ["死", "殺", "馬鹿", "バカ", "ばか", "アホ", "あほ", "ブス", "デブ", "クソ", "くそ", "母", "父", "ママ", "パパ", "盲"],
        "ko": ["바보", "멍청이", "병신", "새끼", "미친", "엄마", "아빠", "죽어", "씨발", "돼지", "장님"],
        "th": ["โง่", "ควาย", "เหี้ย", "สัตว์", "แม่", "พ่อ", "ตาย", "บ้า", "ตาบอด", "อ้วน", "ขี้เหร่"],
        "id": ["bodoh", "goblok", "tolol", "anjing", "babi", "bangsat", "gila", "ibumu", "bapakmu", "mati", "buta", "gendut", "jelek"],
        "es": [
            "mierda", "puta", "puto", "joder", "coño", "idiota", "estúpido", "tonto", "imbécil", "loco", "ciego", "gordo", "feo",
            "madre", "mamá", "padre", "papá", "dios", "muérete", "culo",
        ],
        "pt-BR": [
            "merda", "puta", "porra", "caralho", "idiota", "burro", "imbecil", "louco", "doido", "cego", "gordo", "feio", "mãe",
            "pai", "deus", "morra", "bunda",
        ],
        "fr": [
            "merde", "putain", "con", "connard", "idiot", "stupide", "imbécile", "débile", "fou", "aveugle", "moche", "mère",
            "père", "dieu", "crève", "cul",
        ],
    ]
}
