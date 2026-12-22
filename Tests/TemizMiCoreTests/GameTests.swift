import XCTest
@testable import TemizMiCore

final class GameTests: XCTestCase {
    private let cal = GameRules.calendar

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 15, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private func event(_ score: Int, _ place: String, _ when: Date, verified: Bool = true) -> RatingEvent {
        RatingEvent(score: score, placeID: place, placeName: place, date: when, verified: verified)
    }

    func testK1PicksOneMainAnimation() {
        XCTAssertEqual(GameRules.mainAnimation(score: 1, firstToday: true, totalAfter: 10, todayCountAfter: 1), .stamp)
        XCTAssertEqual(GameRules.mainAnimation(score: 2, firstToday: false, totalAfter: 3, todayCountAfter: 2), .stamp)
        XCTAssertEqual(GameRules.mainAnimation(score: 5, firstToday: true, totalAfter: 3, todayCountAfter: 1), .flush)
        XCTAssertEqual(GameRules.mainAnimation(score: 4, firstToday: false, totalAfter: 20, todayCountAfter: 3), .flush)
        XCTAssertEqual(GameRules.mainAnimation(score: 3, firstToday: false, totalAfter: 7, todayCountAfter: 2), .drop)
        XCTAssertEqual(GameRules.mainAnimation(score: 5, firstToday: false, totalAfter: 7, todayCountAfter: 6), .drop)
        XCTAssertEqual(GameRules.mainAnimation(score: 5, firstToday: false, totalAfter: 7, todayCountAfter: 2), .bubbles)
    }

    func testFirstRatingGivesBadgeAndFlush() {
        var g = GameState()
        let out = g.record(event(5, "a", date(2026, 6, 1)))
        XCTAssertTrue(out.counted)
        XCTAssertEqual(out.main, .flush)
        XCTAssertEqual(out.newBadges, ["ilk"])
        XCTAssertEqual(out.extras, [.badge("ilk")])
        XCTAssertEqual(g.total, 1)
        XCTAssertEqual(g.streak, 1)
        XCTAssertTrue(g.owns(GameCatalog.item("pati")!))
        XCTAssertFalse(g.unseen.contains("ilk"), "animasyonu oynayan rozet görülmüş sayılır")
    }

    func testStreakGrowsOnConsecutiveDaysAndResetsAfterGap() {
        var g = GameState()
        _ = g.record(event(4, "a", date(2026, 6, 1)))
        _ = g.record(event(4, "b", date(2026, 6, 2)))
        let third = g.record(event(4, "c", date(2026, 6, 3)))
        XCTAssertEqual(g.streak, 3)
        XCTAssertTrue(third.newBadges.contains("isinma"))
        XCTAssertTrue(third.extras.contains(.milestone(.streak(days: 3))))
        _ = g.record(event(4, "d", date(2026, 6, 6)))
        XCTAssertEqual(g.streak, 1)
        XCTAssertEqual(g.longestStreak, 3)
    }

    func testSecondRatingSameDayDoesNotTouchStreak() {
        var g = GameState()
        _ = g.record(event(4, "a", date(2026, 6, 1, 10)))
        let out = g.record(event(5, "b", date(2026, 6, 1, 12)))
        XCTAssertEqual(g.streak, 1)
        XCTAssertEqual(out.main, .bubbles)
        XCTAssertEqual(g.total, 2)
    }

    func testFairPlay() {
        var g = GameState()
        let unverified = g.record(event(5, "a", date(2026, 6, 1, 10), verified: false))
        XCTAssertFalse(unverified.counted)
        XCTAssertNotNil(unverified.notCountedReason)
        XCTAssertEqual(g.total, 0)

        _ = g.record(event(5, "a", date(2026, 6, 1, 11)))
        let samePlace = g.record(event(4, "a", date(2026, 6, 1, 13)))
        XCTAssertFalse(samePlace.counted)
        XCTAssertEqual(g.total, 1)

        _ = g.record(event(5, "b", date(2026, 6, 1, 14, 0)))
        _ = g.record(event(5, "c", date(2026, 6, 1, 14, 0)))
        let tooFast = g.record(event(5, "d", date(2026, 6, 1, 14, 0)))
        XCTAssertFalse(tooFast.counted)
        let later = g.record(event(5, "d", date(2026, 6, 1, 14, 5)))
        XCTAssertTrue(later.counted)
        XCTAssertEqual(g.total, 4)
    }

    func testDemoUserEarnsExplorerOnTenthRating() {
        let now = date(2026, 12, 14)
        var g = GameState.demo(now: now)
        XCTAssertEqual(g.total, 9)
        let out = g.record(event(5, "p1", now))
        XCTAssertEqual(g.total, 10)
        XCTAssertEqual(g.streak, 3, "dünden süren seri bugün uzar")
        XCTAssertEqual(out.main, .flush)
        XCTAssertTrue(out.newBadges.contains("kasif"))
        XCTAssertTrue(out.newBadges.contains("isinma"))
        XCTAssertEqual(out.extras.count, 2, "en fazla 2 ek an oynar")
        XCTAssertTrue(g.owns(GameCatalog.item("safari")!))
    }

    func testExtrasAreCappedAndRestWaitInProfile() {
        let now = date(2026, 12, 14)
        var g = GameState.demo(now: now)
        let out = g.record(event(5, "p1", now))
        let all = out.newBadges.count + 2 // seri 3 ve toplam 10 eşikleri
        XCTAssertEqual(out.extras.count, 2)
        XCTAssertEqual(out.waiting.count, max(0, out.newBadges.count - 2))
        XCTAssertGreaterThanOrEqual(all, 3)
    }

    func testTotalMilestoneUnlocksItem() {
        var g = GameState()
        g.total = 24
        g.earned["ilk"] = date(2026, 1, 1)
        g.earned["kasif"] = date(2026, 1, 1)
        g.lastRatingDay = GameRules.dayKey(date(2026, 5, 31))
        g.streak = 4
        g.longestStreak = 4
        let out = g.record(event(4, "x", date(2026, 6, 1)))
        XCTAssertTrue(out.extras.contains(.milestone(.total(count: 25, unlocked: "fayans"))))
        XCTAssertTrue(g.owns(GameCatalog.item("fayans")!))
        XCTAssertFalse(g.owns(GameCatalog.item("tema")!))
    }

    func testTimeBadges() {
        var g = GameState()
        _ = g.record(event(4, "a", date(2026, 6, 1, 22, 30)))
        _ = g.record(event(4, "b", date(2026, 6, 2, 23, 0)))
        let out = g.record(event(4, "c", date(2026, 6, 3, 22, 5)))
        XCTAssertTrue(out.newBadges.contains("gece"))
        let ny = g.record(event(4, "d", date(2026, 12, 31, 23, 30)))
        XCTAssertTrue(ny.newBadges.contains("yilbasi"))
    }

    func testRainbowNeedsAllFiveScoresInOneDay() {
        var g = GameState()
        for (i, score) in [1, 2, 3, 4].enumerated() {
            _ = g.record(event(score, "p\(i)", date(2026, 6, 1, 9 + i)))
        }
        XCTAssertFalse(g.has("gokkusagi"))
        _ = g.record(event(5, "p9", date(2026, 6, 1, 18)))
        XCTAssertTrue(g.has("gokkusagi"))
    }

    func testPendingReactionCollectsRatings() {
        var g = GameState()
        _ = g.record(event(1, "a", date(2026, 6, 1, 9)))
        XCTAssertEqual(g.pendingReaction?.mood, .sad)
        _ = g.record(event(4, "b", date(2026, 6, 1, 10)))
        _ = g.record(event(5, "c", date(2026, 6, 1, 11)))
        XCTAssertEqual(g.pendingReaction?.count, 3)
        XCTAssertEqual(g.pendingReaction?.mood, .wow)
    }

    func testSupportTiers() {
        var g = GameState()
        XCTAssertNil(g.tier)
        let small = GameCatalog.supportOptions[0]
        let big = GameCatalog.supportOptions[2]
        let first = g.recordSupport(small, at: date(2026, 6, 1), foundingPeriod: true)
        XCTAssertEqual(first.tier, .bronz)
        XCTAssertTrue(first.tierChanged)
        XCTAssertEqual(Set(first.newBadges), ["dbronz", "dkurucu"])
        XCTAssertEqual(g.look.items.back, "bronz")
        XCTAssertFalse(g.owns(GameCatalog.item("gumus")!))
        _ = g.recordSupport(big, at: date(2026, 6, 2), foundingPeriod: true)
        let third = g.recordSupport(small, at: date(2026, 6, 3), foundingPeriod: true)
        XCTAssertEqual(third.tier, .gumus)
        XCTAssertTrue(g.has("dgumus"))
        XCTAssertTrue(g.owns(GameCatalog.item("kalp")!))
        XCTAssertFalse(g.owns(GameCatalog.item("altin")!))
        for _ in 0..<4 { _ = g.recordSupport(big, at: date(2026, 6, 4), foundingPeriod: true) }
        XCTAssertEqual(g.tier, .altin)
        XCTAssertTrue(g.owns(GameCatalog.item("altin")!))
    }

    func testItemsLockedUntilEarned() {
        var g = GameState()
        let hat = GameCatalog.item("safari")!
        g.toggle(hat)
        XCTAssertNil(g.look.items.head)
        g.earned["kasif"] = Date()
        g.toggle(hat)
        XCTAssertEqual(g.look.items.head, "safari")
        g.toggle(hat)
        XCTAssertNil(g.look.items.head)
        XCTAssertFalse(g.owns(GameCatalog.item("bere")!))
    }

    func testDropsAreEarnedWithDailyCapAndIgnoreScore() {
        var g = GameState()
        let low = g.record(event(1, "a", date(2026, 6, 1, 9)))
        let high = g.record(event(5, "b", date(2026, 6, 1, 10)))
        XCTAssertEqual(low.dropsEarned, 10)
        XCTAssertEqual(high.dropsEarned, 10)
        for i in 0..<5 { _ = g.record(event(4, "c\(i)", date(2026, 6, 1, 11 + i))) }
        XCTAssertEqual(g.drops, 50, "günde en fazla 5 puan Damla verir")
        let notCounted = g.record(event(4, "a", date(2026, 6, 1, 20)))
        XCTAssertEqual(notCounted.dropsEarned, 0)
        _ = g.recordStatusReport(text: "Temiz", placeID: "a", at: date(2026, 6, 1, 21))
        XCTAssertEqual(g.drops, 53)
    }

    func testSeventhStreakDayGivesBonus() {
        var g = GameState()
        var last = RatingOutcome(counted: false, notCountedReason: nil, main: .drop, extras: [], waiting: [], newBadges: [])
        for day in 1...7 { last = g.record(event(4, "p\(day)", date(2026, 6, day))) }
        XCTAssertEqual(last.dropsEarned, 60)
        XCTAssertEqual(g.drops, 120)
    }

    func testMarket() {
        var g = GameState()
        let bere = GameCatalog.item("bere")!
        let glasses = GameCatalog.item("yuvarlak")!
        XCTAssertFalse(g.buy(bere), "Damla yetmez")
        g.drops = 620
        XCTAssertTrue(g.buy(bere))
        XCTAssertEqual(g.drops, 470)
        XCTAssertTrue(g.owns(bere))
        XCTAssertFalse(g.buy(bere), "aynı eşya iki kez alınmaz")
        XCTAssertTrue(g.buy(glasses))
        XCTAssertEqual(g.drops, 20)
        XCTAssertFalse(g.buy(GameCatalog.item("papyon")!))
        XCTAssertFalse(g.buy(GameCatalog.item("tac")!), "rozet eşyası satılmaz")
        g.toggle(bere)
        XCTAssertEqual(g.look.items.head, "bere")
        g.drops = 250
        XCTAssertTrue(g.buyPattern("smokin", for: .kedi))
        XCTAssertTrue(g.patternUnlocked("smokin", for: .kedi))
        XCTAssertFalse(g.patternUnlocked("alaca", for: .kedi))
        XCTAssertEqual(GameCatalog.shopItems.count, GameCatalog.shopPrices.count)
    }

    func testPlayerSearch() {
        let all = MockData.leaderboard + MockData.otherPlayers
        XCTAssertEqual(Leaderboard.search(all, query: "pengu").map(\.nickname), ["BuzPengu", "DamlaPengu", "PatiPengu"])
        XCTAssertEqual(Leaderboard.search(all, query: "@KUMKRALI").map(\.nickname), ["KumKralı"])
        XCTAssertTrue(Leaderboard.search(all, query: "  ").isEmpty)
    }

    func testSceneHoldsFourItems() {
        var g = GameState()
        g.total = 200
        for key in ["ilk", "gece", "yol", "engel"] { g.earned[key] = Date() }
        for key in ["pati", "fayans", "gece", "tabela", "bar"] { g.toggle(GameCatalog.item(key)!) }
        XCTAssertEqual(g.look.items.scene, ["fayans", "gece", "tabela", "bar"])
    }

    func testShowcaseAndTitle() {
        var g = GameState()
        for key in ["ilk", "kasif", "mufettis", "demir"] { g.earned[key] = Date() }
        XCTAssertEqual(g.showcase.map(\.id).first, "demir")
        XCTAssertEqual(g.titleDef?.id, "demir")
        g.titleBadge = "kasif"
        XCTAssertEqual(g.titleDef?.title, "Kâşif")
        g.togglePin("kasif")
        XCTAssertEqual(g.showcase.count, 3)
        XCTAssertTrue(g.showcase.contains { $0.id == "kasif" })
        g.togglePin("kasif")
        XCTAssertFalse(g.showcase.contains { $0.id == "kasif" })
    }

    func testPatternsUnlock() {
        var g = GameState()
        XCTAssertTrue(g.patternUnlocked("tekir", for: .kedi))
        XCTAssertFalse(g.patternUnlocked("smokin", for: .kedi))
        g.total = 300
        XCTAssertTrue(g.patternUnlocked("smokin", for: .kedi))
    }

    func testNicknameRules() {
        XCTAssertEqual(Nickname.validate("ab"), .tooShort)
        XCTAssertEqual(Nickname.validate(String(repeating: "a", count: 21)), .tooLong)
        XCTAssertEqual(Nickname.validate("pati müfettiş"), .badCharacters)
        XCTAssertEqual(Nickname.validate(".pati"), .badEdge)
        XCTAssertEqual(Nickname.validate("Admin"), .reserved)
        XCTAssertNil(Nickname.validate("PatiMüfettiş_34"))
        XCTAssertEqual(Nickname.daysUntilChange(changes: 0, lastChange: nil, now: Date()), 0)
        let now = date(2026, 6, 11)
        XCTAssertEqual(Nickname.daysUntilChange(changes: 1, lastChange: date(2026, 6, 1), now: now), 20)
        XCTAssertNil(Nickname.validate(Nickname.suggestion(for: .baykus, seed: 12345)))
        XCTAssertTrue(MockData.takenNicknames.contains(Nickname.normalized("KumKralı")))
    }

    func testLeaderboardSortingAndOwnRow() {
        let now = date(2026, 12, 14)
        let me = GameState.demo(now: now).leaderboardEntry(city: MockData.city, now: now)
        let week = Leaderboard.page(all: MockData.leaderboard, me: me, tab: .week, hiddenCrowd: 100)
        XCTAssertEqual(week.top.first?.nickname, "KumKralı")
        XCTAssertEqual(week.top.count, 6)
        XCTAssertGreaterThan(week.myRank, 100)
        XCTAssertTrue(week.me.isMe)

        let city = Leaderboard.sorted(MockData.leaderboard, tab: .city, city: "İstanbul")
        XCTAssertTrue(city.allSatisfy { $0.city == "İstanbul" })

        let supporters = Leaderboard.sorted(MockData.leaderboard, tab: .supporters, city: "İstanbul")
        XCTAssertEqual(supporters.map(\.nickname), ["KumKralı", "MermerKöpek", "SifonSultanı", "BuzPengu"])
    }

    func testCatalogIsConsistent() {
        XCTAssertEqual(GameCatalog.badges.count, 46)
        XCTAssertEqual(Set(GameCatalog.badges.map(\.id)).count, 46)
        XCTAssertEqual(GameCatalog.items.count, 28)
        for badge in GameCatalog.badges {
            if let gift = badge.gift {
                let source = GameCatalog.item(gift)?.source
                if badge.category == .destek {
                    XCTAssertEqual(source, SupportTier.allCases.first { $0.badgeKey == badge.id }.map { .supporter($0) })
                } else {
                    XCTAssertEqual(source, .badge(badge.id), "\(badge.id) hediyesi")
                }
            }
        }
        for entry in MockData.leaderboard + MockData.otherPlayers {
            XCTAssertNotNil(GameCatalog.badge(entry.titleBadge), entry.nickname)
            XCTAssertTrue(entry.look.animal.colors.contains { $0.key == entry.look.color }, entry.nickname)
            XCTAssertTrue(entry.look.animal.patterns.contains { $0.key == entry.look.pattern }, entry.nickname)
        }
    }

    func testNextBadgePrefersTheClosest() {
        let g = GameState.demo(now: date(2026, 12, 14))
        XCTAssertEqual(g.nextBadge?.badge.id, "kasif")
    }

    func testStateSurvivesEncoding() throws {
        var g = GameState.demo(now: date(2026, 12, 14))
        _ = g.record(event(5, "p1", date(2026, 12, 14)))
        let data = try JSONEncoder().encode(g)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
    }

    func testSVGPathParser() {
        let segs = SVGPath.parse("M10 10h20v-5l5 5z")
        XCTAssertEqual(segs, [.move(10, 10), .line(30, 10), .line(30, 5), .line(35, 10), .close])
        let arc = SVGPath.parse("M0 0a10 10 0 0 1 20 0")
        XCTAssertEqual(arc.first, .move(0, 0))
        if case .cubic(_, _, _, _, let x, let y)? = arc.last {
            XCTAssertEqual(x, 20, accuracy: 0.001)
            XCTAssertEqual(y, 0, accuracy: 0.001)
        } else {
            XCTFail("yay kübik eğriye çevrilmeli")
        }
    }

    func testEveryMomentDrawsAtEveryTime() {
        let look = AvatarLook(animal: .penguen)
        var moments: [Moment] = [.flush(score: 4), .drop(score: 3), .bubbles(score: 5),
                                 .stamp(score: 1, placeName: "Çınar AVM"), .streak(days: 7),
                                 .total(count: 50, giftName: "Temalı tuvalet"),
                                 .supporterThanks(tier: .altin, look: look)]
        moments += Rarity.allCases.compactMap { r in GameCatalog.badges.first { $0.rarity == r }.map { .badge($0) } }
        for moment in moments {
            for step in 2...10 {
                let t = moment.duration * Double(step) / 10
                for theme in [ArtTheme.light, .dark] {
                    XCTAssertFalse(moment.frame(at: t, theme: theme).nodes.isEmpty, "\(moment.caption) t=\(t)")
                }
            }
        }
    }

    // MARK: Prototip eğrileri

    func testKeyframesEaseEachIntervalSeparately() {
        let stops: [(Double, Double)] = [(0, 0), (0.5, 10), (1, 0)]
        XCTAssertEqual(Ease.frames(0.5, stops), 10, accuracy: 0.001)
        XCTAssertEqual(Ease.frames(0.25, stops, { $0 }), 5, accuracy: 0.001)
        // ease eğrisi aralığın ortasında doğrusal değerin ilerisindedir.
        XCTAssertGreaterThan(Ease.frames(0.25, stops), 5)
        XCTAssertEqual(Ease.frames(2, stops), 0)
    }

    func testAvatarReactionFollowsScore() {
        XCTAssertEqual(AvatarReaction(score: 5), .hop)
        XCTAssertEqual(AvatarReaction(score: 4), .hop)
        XCTAssertEqual(AvatarReaction(score: 3), .nod)
        XCTAssertEqual(AvatarReaction(score: 1), .shake)
        // Zıplamanın tepe noktası: 0,7 saniyenin yarısında 26 birim yukarıda.
        let top = AvatarReaction.hop.transform(at: 0.35, anchorX: 100, anchorY: 136)
        XCTAssertEqual(top.ty, -26 + 136 * (1 - 1.06), accuracy: 0.01)
        XCTAssertEqual(AvatarReaction.hop.transform(at: 1, anchorX: 100, anchorY: 136), .identity)
        XCTAssertNil(AvatarReaction.hop.drip(at: 0.5))
        XCTAssertNotNil(AvatarReaction.shake.drip(at: 0.5))
        XCTAssertNil(AvatarReaction.shake.drip(at: 1.4))
    }

    // MARK: Durum bildirimi (B3)

    func testSecondReportWithinHalfHourIsNotCounted() {
        var g = GameState()
        let start = date(2026, 6, 1, 12)
        XCTAssertTrue(g.recordStatusReport(text: "Kâğıt yok", placeID: "a", at: start).counted)
        XCTAssertFalse(g.recordStatusReport(text: "Kâğıt yok", placeID: "a", at: start.addingTimeInterval(29 * 60)).counted)
        XCTAssertEqual(g.statusReports, 1)
        XCTAssertEqual(g.paperReports, 1)
        XCTAssertEqual(g.drops, 3)
        XCTAssertTrue(g.recordStatusReport(text: "Temiz", placeID: "b", at: start.addingTimeInterval(60)).counted)
        // Süre sayılan son bildirimden işler, sayılmayan deneme uzatmaz.
        XCTAssertTrue(g.recordStatusReport(text: "Temiz", placeID: "a", at: start.addingTimeInterval(30 * 60)).counted)
        XCTAssertEqual(g.statusReports, 3)
    }

    func testOldSaveWithoutReportTimesStillLoads() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(GameState.demo(now: Date()))) as? [String: Any])
        json.removeValue(forKey: "lastReports")
        let old = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.nickname, "PatiMüfettiş")
    }

    func testStatusReportSceneTiming() {
        XCTAssertEqual(StatusReportArt.message(for: "Temiz"), "Temiz diye bildirdin · az önce. Teşekkürler!")
        XCTAssertEqual(StatusReportArt.message(for: "Bozuk"), "“Bozuk” bildirildi · az önce. Teşekkürler!")
        XCTAssertEqual(StatusReportArt.toast(at: 0.1).opacity, 0)
        XCTAssertEqual(StatusReportArt.toast(at: 0.4), BubbleMotion.Frame())
        XCTAssertEqual(StatusReportArt.plus(at: 0.55).opacity, 1, accuracy: 0.001)
        XCTAssertEqual(StatusReportArt.plus(at: StatusReportArt.duration).opacity, 0)
        // Halkalar bitince geriye yalnızca yollar ve pin kalır.
        let still = StatusReportArt.frame(at: nil, theme: .light).nodes.count
        XCTAssertEqual(StatusReportArt.frame(at: StatusReportArt.duration, theme: .light).nodes.count, still)
        XCTAssertEqual(StatusReportArt.frame(at: 0.5, theme: .light).nodes.count, still + 2)
    }

    // MARK: Avatara dokunma (D8)

    func testFourQuickTapsMakeTheAvatarDizzy() {
        var tracker = AvatarTapTracker()
        XCTAssertEqual([0, 0.4, 0.8, 1.2].map { tracker.tap(at: $0) }, [.tapHop, .tapHop, .tapHop, .dizzy])
        XCTAssertEqual(tracker.tap(at: 3), .tapHop)
        var slow = AvatarTapTracker()
        XCTAssertEqual([0, 0.5, 1, 1.5, 2].map { slow.tap(at: $0) }, Array(repeating: .tapHop, count: 5))
    }

    func testTapMotions() {
        XCTAssertEqual(AvatarReaction.tapHop.duration, 0.6)
        XCTAssertEqual(AvatarReaction.tapHop.transform(at: 0.3, anchorX: 100, anchorY: 136),
                       AvatarReaction.hop.transform(at: 0.35, anchorX: 100, anchorY: 136))
        // Baş dönmesi 0,7 saniyenin yarısında 14 derecedir.
        XCTAssertEqual(AvatarReaction.dizzy.transform(at: 0.35, anchorX: 0, anchorY: 0).b, sin(14 * Double.pi / 180), accuracy: 0.001)
        XCTAssertEqual(BubbleMotion.tap(at: 0).opacity, 0)
        XCTAssertEqual(BubbleMotion.tap(at: 1.3 * 0.15).scale, 1.08, accuracy: 0.001)
        XCTAssertEqual(BubbleMotion.tap(at: 1.3).opacity, 0)
        XCTAssertEqual(BubbleMotion.reaction(at: 0.45).opacity, 0)
        XCTAssertEqual(BubbleMotion.reaction(at: 0.85), BubbleMotion.Frame())
        XCTAssertEqual(BubbleMotion.strip(at: 0.8).opacity, 0)
        XCTAssertEqual(BubbleMotion.strip(at: 1.15), BubbleMotion.Frame())
        XCTAssertEqual((0..<5).map { AvatarArt.watcherTilt(index: $0) }, [-14, -6, 6, 14, -14])
        XCTAssertEqual(AvatarArt.watcherTilt(index: nil), 0)
    }

    // MARK: Rozet parıltısı ve pelerin

    func testBlinkMatchesPrototype() {
        XCTAssertEqual(MomentArt.blink(0, period: 2.4), 0.25, accuracy: 0.001)
        XCTAssertEqual(MomentArt.blink(1.2, period: 2.4), 1, accuracy: 0.001)
        XCTAssertEqual(MomentArt.blink(2.4, period: 2.4), 0.25, accuracy: 0.001)
        XCTAssertEqual(MomentArt.blink(0.5, period: 1.8, delay: 1), 1)
        XCTAssertEqual(Rarity.allCases.filter { !MedalArt.isAnimated($0) }, [.nadir])
    }

    func testSupporterCapeFluttersTwiceThenRests() {
        let moment = Moment.supporterThanks(tier: .altin, look: AvatarLook(animal: .kedi))
        XCTAssertEqual(moment.duration, 4.1)
        func svg(_ t: Double) -> String { moment.frame(at: t, theme: .light).svg() }
        XCTAssertNotEqual(svg(2.9), svg(4.1))
        XCTAssertEqual(svg(2.9), svg(3.7), "iki dalgalanma aynıdır")
        XCTAssertEqual(moment.haptics.map(\.kind), [.success, .success])
        XCTAssertEqual(Moment.bubbles(score: 4).haptics.count, 3)
    }

    // MARK: Plandaki durum ve yakınlık kuralları

    func testReportOptionsMatchPlan() {
        XCTAssertEqual(StatusReport.options.map(\.text), ["Temiz", "Kâğıt yok", "Sabun yok", "Kalabalık", "Bozuk", "Kapalı"])
        XCTAssertEqual(StatusReport.options.filter { $0.kind == .ok }.map(\.text), ["Temiz"])
        // Kâğıt Avcısı yalnızca "Kâğıt yok" bildirimini sayar.
        for option in StatusReport.options {
            var g = GameState()
            _ = g.recordStatusReport(text: option.text, placeID: "a", at: date(2026, 6, 1, 12))
            XCTAssertEqual(g.paperReports, option.text == "Kâğıt yok" ? 1 : 0, option.text)
        }
    }

    func testReportsDisappearAfterTwoHours() {
        let start = date(2026, 6, 1, 12)
        let report = OwnReport(id: "a-m0", text: "Temiz", date: start)
        XCTAssertEqual(report.status(now: start)?.ago, "Az önce")
        XCTAssertEqual(report.status(now: start)?.expiresIn, "2 sa sonra kalkar")
        XCTAssertEqual(report.status(now: start.addingTimeInterval(12 * 60))?.ago, "12 dk önce")
        XCTAssertEqual(report.status(now: start.addingTimeInterval(12 * 60))?.expiresIn, "1 sa 48 dk sonra kalkar")
        XCTAssertEqual(report.status(now: start.addingTimeInterval(119 * 60))?.expiresIn, "1 dk sonra kalkar")
        XCTAssertNil(report.status(now: start.addingTimeInterval(120 * 60)))
    }

    func testMockStatusesUseTheSameOptions() {
        let statuses = MockData.places(around: .defaultCenter).flatMap(\.statuses)
        XCTAssertEqual(statuses.count, 6)
        let options = StatusReport.options.map(\.text)
        for status in statuses {
            XCTAssertTrue(options.contains(status.text), status.text)
            XCTAssertEqual(status.kind, StatusReport.kind(of: status.text))
        }
    }

    func testProximityLimitIs150Meters() {
        XCTAssertTrue(ProximityRule.isNear(150))
        XCTAssertFalse(ProximityRule.isNear(151))
        XCTAssertTrue(GameCatalog.fairPlayRules[0].contains("150 m"))
    }
}
