import XCTest
@testable import TemizMiCore

/// Çizimleri SVG olarak dışarı verir; görsel denetim için. TEMIZMI_ART_DIR tanımlıysa çalışır.
final class ArtDump: XCTestCase {
    func testDumpArt() throws {
        guard let dir = ProcessInfo.processInfo.environment["TEMIZMI_ART_DIR"] else { return }
        func write(_ name: String, _ d: Drawing) throws {
            try d.svg().write(toFile: dir + "/" + name + ".svg", atomically: true, encoding: .utf8)
        }
        let looks: [AvatarLook] = [
            AvatarLook(animal: .kedi, color: "siyah", pattern: "smokin", items: AvatarItems(head: "kasket", eyes: "yuvarlak", neck: nil, hand: "buyutec", back: nil, wc: "tema", scene: ["cerceve"])),
            AvatarLook(animal: .kopek, color: "karamel", pattern: "goz", items: AvatarItems(head: "parti", eyes: nil, neck: "papyon", hand: nil, back: nil, wc: "klasik", scene: ["tabela", "pati"])),
            AvatarLook(animal: .baykus, color: "kahve", pattern: "benekli", items: AvatarItems(head: nil, eyes: nil, neck: "atki", hand: "kahve", back: nil, wc: "tema", scene: ["gece"])),
            AvatarLook(animal: .penguen, color: "lacivert", pattern: "kayalik", items: AvatarItems(head: nil, eyes: "gunes", neck: nil, hand: nil, back: "altinp", wc: "altin", scene: ["kalp", "fayans"])),
            AvatarLook(animal: .kedi, color: "turuncu", pattern: "tekir", items: AvatarItems(head: "safari", eyes: nil, neck: "madalya", hand: "gazete", back: "bronz", wc: "klasik", scene: ["pati", "gece", "saksi", "bar"])),
            AvatarLook(animal: .kopek, color: "beyaz", pattern: "benekli", items: AvatarItems(head: "tac", eyes: nil, neck: nil, hand: nil, back: "gumus", wc: "tema", scene: [])),
            AvatarLook(animal: .baykus, color: "kar", pattern: "cizgili", items: AvatarItems(head: "bere", eyes: nil, neck: nil, hand: nil, back: nil, wc: "mermer", scene: [])),
            AvatarLook(animal: .kedi, color: "beyaz", pattern: "alaca", items: AvatarItems(head: nil, eyes: nil, neck: nil, hand: nil, back: nil, wc: "altin", scene: [])),
        ]
        for (i, look) in looks.enumerated() {
            try write("scene\(i)", AvatarArt.scene(look, mood: [.happy, .wow, .sad, .meh, .neutral][i % 5]))
            try write("head\(i)", AvatarArt.head(look))
        }
        for r in Rarity.allCases {
            let b = GameCatalog.badges.first { $0.rarity == r && $0.category != .gizli }!
            try write("medal-\(r.rawValue)", MedalArt.medal(b))
        }
        try write("medal-secret", MedalArt.medal(GameCatalog.badge("zincir")!, secret: true))
        for c in BadgeCategory.allCases {
            try write("cat-\(c.rawValue)", MedalArt.medal(GameCatalog.badges.first { $0.category == c }!))
        }
        let moments: [(String, Moment)] = [
            ("flush", .flush(score: 4)), ("drop", .drop(score: 3)), ("bubbles", .bubbles(score: 5)),
            ("stamp", .stamp(score: 1, placeName: "Çınar AVM · Kat 2")),
            ("badge-yaygin", .badge(GameCatalog.badge("kasif")!)), ("badge-epik", .badge(GameCatalog.badge("cilgin")!)),
            ("badge-mitik", .badge(GameCatalog.badge("sampiyon")!)), ("badge-efsanevi", .badge(GameCatalog.badge("maraton")!)),
            ("streak", .streak(days: 7)), ("total", .total(count: 50, giftName: "Temalı tuvalet")),
            ("thanks", .supporterThanks(tier: .gumus, look: looks[1])),
        ]
        if ProcessInfo.processInfo.environment["TEMIZMI_ART_DENSE"] != nil {
            // Sık kareler: animasyonun akışını denetlemek için.
            let loops: [(String, LoopArt, Double)] = [("d-roll", .roll(text: "Yakındaki tuvaletler yükleniyor"), 1.1), ("d-water", .water(text: "Yorumlar geliyor"), 3),
                                                      ("d-search", .searching(looks[4]), 2.4), ("d-tumble", .tumble, 1.8)]
            for (name, art, span) in loops {
                for i in 0..<10 { try write("\(name)-\(i)", art.frame(at: span * Double(i + 1) / 10, theme: .light)) }
            }
            for i in 0..<10 { try write("d-first-\(i)", Moment.firstStep(bird: false).frame(at: 0.15 * Double(i + 1), theme: .light)) }
            for (name, kind, look) in [("d-hop", AvatarReaction.hop, looks[1]), ("d-nod", .nod, looks[2]), ("d-shake", .shake, looks[4]),
                                      ("d-taphop", .tapHop, looks[0]), ("d-dizzy", .dizzy, looks[3])] {
                for i in 0..<10 {
                    try write("\(name)-\(i)", AvatarArt.scene(look, mood: kind == .shake ? .sad : .happy, reaction: kind, time: kind.totalDuration * Double(i + 1) / 11))
                }
            }
            for i in 0..<10 {
                let t = Double(i + 1) / 10
                try write("d-report-\(i)", StatusReportArt.frame(at: 1.35 * t, theme: .light))
                try write("k-report-\(i)", StatusReportArt.frame(at: 1.35 * t, theme: .dark))
                // Pelerin dalgası yakından: 2,5–3,3. saniyeler.
                var d = Moment.supporterThanks(tier: .altin, look: looks[1]).frame(at: 2.5 + 0.8 * t, theme: .light)
                (d.x, d.y, d.width, d.height) = (18, 285, 40, 50)
                try write("d-cape-\(i)", d)
                for (name, key) in [("yaygin", "kasif"), ("epik", "cilgin"), ("efsanevi", "maraton"), ("mitik", "sampiyon")] {
                    try write("d-medal-\(name)-\(i)", MedalArt.medal(GameCatalog.badge(key)!, time: 2.4 * t))
                }
            }
            for (i, look) in looks.enumerated() { try write("watcher\(i)", AvatarArt.watcher(look, mood: i % 2 == 0 ? .wow : .happy)) }
            for (name, m) in moments {
                for i in 0..<10 {
                    let t = m.duration * Double(i + 1) / 10
                    try write("d-\(name)-\(i)", m.frame(at: t, theme: .light))
                    if ["flush", "bubbles", "drop", "streak"].contains(name) {
                        try write("k-\(name)-\(i)", m.frame(at: t, theme: .dark))
                    }
                }
            }
            return
        }
        for (name, m) in moments {
            for (i, f) in [0.25, 0.5, 0.75, 1.0].enumerated() {
                try write("m-\(name)-\(i)", m.frame(at: m.duration * f, theme: name == "stamp" ? .dark : .light))
            }
        }
    }
}
