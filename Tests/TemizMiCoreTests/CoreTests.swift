import XCTest
@testable import TemizMiCore

final class RatingFormTests: XCTestCase {
    private func q(_ id: QuestionID) -> Question { RatingForm.question(id) }

    private func visibleIDs(_ a: RatingAnswers) -> [QuestionID] {
        RatingForm.questions.map(\.id).filter { RatingForm.isVisible($0, a) }
    }

    func testEmptyFormHidesConditionalQuestions() {
        let a = RatingAnswers()
        XCTAssertEqual(visibleIDs(a), [.q1, .q2, .q3, .q4, .q5, .q6, .q7, .q8, .q13, .q14, .q17, .q18])
        XCTAssertEqual(RatingForm.hiddenCount(a), 7)
        XCTAssertFalse(RatingForm.canSend(a))
        // Kabin içi ve bölüme özel adımlar tümüyle gizli.
        XCTAssertEqual(RatingForm.visibleSteps(a).map(\.title),
                       ["Hangi tuvalet?", "İlk izlenim", "Her şey çalışıyor muydu?", "Lavabo", "Mekan"])
    }

    func testAccessibleSectionOpens15And16() {
        var a = RatingAnswers()
        RatingForm.select(FormOption.accessible, for: q(.q1), in: &a)
        RatingForm.select(FormOption.alafranga, for: q(.q2), in: &a)
        XCTAssertEqual(visibleIDs(a).count, 19)
        XCTAssertEqual(RatingForm.visibleSteps(a).count, 7)
    }

    func testUrinalOnlyForMenAndDropsLock() {
        var a = RatingAnswers()
        XCTAssertFalse(RatingForm.options(for: q(.q2), a).contains(FormOption.urinal))
        RatingForm.select(FormOption.men, for: q(.q1), in: &a)
        XCTAssertTrue(RatingForm.options(for: q(.q2), a).contains(FormOption.urinal))
        RatingForm.select(FormOption.urinal, for: q(.q2), in: &a)

        XCTAssertFalse(RatingForm.isVisible(.q9, a))
        XCTAssertFalse(RatingForm.isVisible(.q11, a))
        XCTAssertFalse(RatingForm.isVisible(.q15, a))
        XCTAssertEqual(RatingForm.title(for: q(.q6), a), "Sifon, musluk ve ışık çalışıyor muydu?")
        XCTAssertNotNil(RatingForm.why(for: q(.q6), a))

        // Bölüm değişince pisuar seçimi düşer.
        RatingForm.select(FormOption.women, for: q(.q1), in: &a)
        XCTAssertEqual(a.choices[.q2], [])
        XCTAssertEqual(RatingForm.title(for: q(.q6), a), "Sifon, kilit, musluk ve ışık çalışıyor muydu?")
        XCTAssertTrue(RatingForm.isVisible(.q15, a))
    }

    func testSinkOnlyIsExclusive() {
        var a = RatingAnswers()
        RatingForm.select(FormOption.alafranga, for: q(.q2), in: &a)
        RatingForm.select(FormOption.alaturka, for: q(.q2), in: &a)
        XCTAssertEqual(a.choices[.q2], [FormOption.alafranga, FormOption.alaturka])
        RatingForm.select(FormOption.sinkOnly, for: q(.q2), in: &a)
        XCTAssertEqual(a.choices[.q2], [FormOption.sinkOnly])
        XCTAssertFalse(RatingForm.usedCabin(a))
        RatingForm.select(FormOption.alaturka, for: q(.q2), in: &a)
        XCTAssertEqual(a.choices[.q2], [FormOption.alaturka])
        XCTAssertTrue(RatingForm.isVisible(.q9, a))
        XCTAssertFalse(RatingForm.isVisible(.q11, a), "Klozet hijyeni yalnızca alafrangada")
    }

    func testBabyRoomHidesQ2AndClearsIt() {
        var a = RatingAnswers()
        RatingForm.select(FormOption.alafranga, for: q(.q2), in: &a)
        RatingForm.select(FormOption.babyRoom, for: q(.q1), in: &a)
        XCTAssertFalse(RatingForm.isVisible(.q2, a))
        XCTAssertEqual(a.choices[.q2], [])
        XCTAssertEqual(RatingForm.visibleSteps(a)[0].hiddenCount, 1)
    }

    func testRequiredQuestionsGateSendAndSteps() {
        var a = RatingAnswers()
        let first = RatingForm.visibleSteps(a)[0]
        XCTAssertEqual(RatingForm.blocker(for: first, a), "Devam etmek için bölümünü seç")
        XCTAssertEqual(RatingForm.nextLabel(step: first, isLast: false, a), "Devam")

        RatingForm.select(FormOption.women, for: q(.q1), in: &a)
        XCTAssertNil(RatingForm.blocker(for: RatingForm.visibleSteps(a)[0], a))
        let second = RatingForm.visibleSteps(a)[1]
        XCTAssertEqual(RatingForm.blocker(for: second, a), "Devam etmek için genel puanı ver")
        XCTAssertFalse(RatingForm.canSend(a))

        RatingForm.setScore(4, for: q(.q3), in: &a)
        XCTAssertTrue(RatingForm.canSend(a))
        // Aynı rakama tekrar dokunmak puanı kaldırır.
        RatingForm.setScore(4, for: q(.q3), in: &a)
        XCTAssertFalse(RatingForm.canSend(a))

        let third = RatingForm.visibleSteps(a)[2]
        XCTAssertEqual(RatingForm.nextLabel(step: third, isLast: false, a), "Bu adımı atla")
        XCTAssertEqual(RatingForm.nextLabel(step: third, isLast: true, a), "Gönder")
    }

    func testWordsAndCheer() {
        XCTAssertEqual(RatingForm.word(for: q(.q3), value: nil), "Seç")
        XCTAssertEqual(RatingForm.word(for: q(.q3), value: 1), "Berbat")
        XCTAssertEqual(RatingForm.word(for: q(.q3), value: 3), "İdare eder")
        XCTAssertEqual(RatingForm.word(for: q(.q3), value: 5), "Mükemmel")
        XCTAssertNil(RatingForm.cheer(stepIndex: 0, stepCount: 5, hidden: 7))
        XCTAssertEqual(RatingForm.cheer(stepIndex: 1, stepCount: 5, hidden: 7), "Seçimine göre 7 soruyu atladık")
        XCTAssertEqual(RatingForm.cheer(stepIndex: 1, stepCount: 7, hidden: 0), "Güzel başlangıç")
        XCTAssertEqual(RatingForm.cheer(stepIndex: 4, stepCount: 5, hidden: 0), "Son adım!")
        XCTAssertEqual(RatingForm.cheer(stepIndex: 3, stepCount: 5, hidden: 0), "Çok iyi gidiyorsun")
    }

    func testSanitizedDropsHiddenAnswers() {
        var a = RatingAnswers()
        RatingForm.select(FormOption.accessible, for: q(.q1), in: &a)
        RatingForm.setScore(5, for: q(.q16), in: &a)
        RatingForm.select(FormOption.paid, for: q(.q18), in: &a)
        a.notes[.q18] = " 10 "
        a.notes[.q17] = "kullanılmayan not"
        RatingForm.select(FormOption.men, for: q(.q1), in: &a)

        let clean = RatingForm.sanitized(a)
        XCTAssertNil(clean.scores[.q16])
        XCTAssertEqual(clean.choice[.q1], FormOption.men)
        XCTAssertEqual(clean.notes, [.q18: "10"])
    }
}

final class PlaceLogicTests: XCTestCase {
    private let places = MockData.places(around: .defaultCenter)

    func testMockPlacesSitAtTheirStatedDistance() {
        for p in places {
            let d = Coordinate.defaultCenter.distance(to: p.coordinate)
            XCTAssertEqual(d, Double(p.distanceMeters), accuracy: 5, p.name)
        }
    }

    func testBestIsNearestGoodOpenPlace() {
        XCTAssertEqual(PlaceRanking.best(in: places)?.id, "p1")
        var f = FilterState()
        f.minScore = 4
        f.toggle(.free)
        XCTAssertEqual(places.filter(f.passes).map(\.id), ["p1", "p6"])
        f.clear()
        f.noCodeOnly = true
        XCTAssertFalse(places.filter(f.passes).contains { $0.id == "p3" })
        XCTAssertEqual(f.activeCount, 1)
    }

    func testNoBestWhenOnlyClosedOrLowScores() {
        let only = places.filter { !$0.isOpen || $0.score < 4 }
        XCTAssertNil(PlaceRanking.best(in: only))
    }

    func testSorting() {
        XCTAssertEqual(PlaceRanking.sorted(places, by: .nearest).first?.id, "p3")
        XCTAssertEqual(PlaceRanking.sorted(places, by: .highest).first?.id, "p6")
        XCTAssertEqual(PlaceRanking.sorted(places, by: .match).map(\.id).prefix(2), ["p1", "p3"])
    }

    func testSearchIsTurkishCaseInsensitive() {
        XCTAssertEqual(PlaceSearch.results(for: "kafe", in: places).map(\.id), ["p3"])
        XCTAssertEqual(PlaceSearch.results(for: "İSTASYON", in: places).map(\.id), ["p4"])
        XCTAssertEqual(PlaceSearch.results(for: "ÇINAR", in: places).map(\.id), ["p1"])
        XCTAssertTrue(PlaceSearch.results(for: "otogar", in: places).isEmpty)
        XCTAssertEqual(PlaceSearch.results(for: "  ", in: places).map(\.id), ["p6", "p1", "p3", "p5"])
    }
}

final class FormattingAndUserTests: XCTestCase {
    func testFormatting() {
        XCTAssertEqual(Fmt.score(4.6), "4,6")
        XCTAssertEqual(Fmt.score(5), "5,0")
        XCTAssertEqual(Fmt.distance(220), "220 m")
        XCTAssertEqual(Fmt.distance(1200), "1,2 km")
        XCTAssertEqual(Fmt.lira(50), "50 ₺")
        XCTAssertEqual(Fmt.lira(10000), "10.000 ₺")
        XCTAssertEqual(Fmt.lira(1234567), "1.234.567 ₺")
        XCTAssertEqual(Fmt.initials("Alper"), "AL")
    }

    func testTenthRatingEarnsBadgeOnce() {
        var u = UserState()
        XCTAssertEqual(u.reviewCount, 9)
        XCTAssertTrue(u.recordRating(placeName: "Halk Kütüphanesi", score: 5))
        XCTAssertEqual(u.reviewCount, 10)
        XCTAssertEqual(u.history.first?.when, "Az önce")
        XCTAssertFalse(u.recordRating(placeName: "Halk Kütüphanesi", score: 4))
        XCTAssertEqual(u.explorerProgress, 10)
        XCTAssertTrue(u.badges.first { $0.title == "Temizlik Kâşifi" }!.earned)
    }

    func testSupportMath() {
        let s = MockData.support
        XCTAssertEqual(s.goalText(), "6.400 ₺ / 10.000 ₺")
        XCTAssertEqual(s.fraction(), 0.64, accuracy: 0.0001)
        XCTAssertEqual(s.fraction(adding: 9000), 1)
        XCTAssertEqual(s.impactText(amount: 100, monthly: false), "100 ₺ yaklaşık 2 günlük sunucu masrafını karşılar.")
        XCTAssertEqual(s.impactText(amount: 20, monthly: false), "Her katkı işe yarar, teşekkürler.")
        XCTAssertEqual(s.impactText(amount: 0, monthly: true), "Bir tutar yaz.")
        XCTAssertEqual(s.donateLabel(amount: 250, monthly: true), "Her ay 250 ₺ destek ol")
        XCTAssertEqual(SupportSummary.parseAmount("1.250 ₺"), 1250)
        XCTAssertEqual(SupportSummary.parseAmount("abc"), 0)
    }
}
