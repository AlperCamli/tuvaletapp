import Foundation

enum QuestionID: String, CaseIterable, Codable, Sendable {
    case q1, q2, q3, q4, q5, q6, q7, q8, q9, q10, q11, q12, q13, q14, q15, q16, q16b, q17, q18
}

/// Form mantığının dayandığı seçenek metinleri.
enum FormOption {
    static let women = "Kadın"
    static let men = "Erkek"
    static let unisex = "Unisex / tek kabin"
    static let accessible = "Engelli tuvaleti"
    static let babyRoom = "Çocuk bakım odası"

    static let alafranga = "Alafranga klozet"
    static let alaturka = "Alaturka"
    static let urinal = "Pisuar"
    static let sinkOnly = "Sadece lavabo"

    static let noneOfThese = "Hiçbiri yok"
    static let needsCode = "Şifre veya kod gerekiyor"
    static let paid = "Ücretli"
}

struct QuestionInput: Hashable, Sendable {
    /// Bu seçenek işaretliyken metin alanı görünür.
    var whenOption: String
    var placeholder: String
    var numeric: Bool
}

struct Question: Identifiable, Hashable, Sendable {
    enum Kind: Sendable { case single, multi, range }

    let id: QuestionID
    let number: String
    let title: String
    let kind: Kind
    var options: [String] = []
    /// Çoklu seçimde diğerlerini kaldıran seçenek.
    var exclusive: String? = nil
    var note: String? = nil
    var low = ""
    var high = ""
    var required = false
    var why: String? = nil
    var input: QuestionInput? = nil
}

struct RatingAnswers: Equatable, Codable, Sendable {
    var choice: [QuestionID: String] = [:]
    var choices: [QuestionID: [String]] = [:]
    var scores: [QuestionID: Int] = [:]
    var notes: [QuestionID: String] = [:]

    func has(_ id: QuestionID, _ option: String) -> Bool {
        choices[id]?.contains(option) ?? false
    }
}

struct FormStep: Sendable {
    let title: String
    let subtitle: String
    let ids: [QuestionID]
}

struct VisibleStep: Sendable {
    let title: String
    let subtitle: String
    let questions: [Question]
    /// Cevaplara göre bu adımdan çıkarılan soru sayısı.
    let hiddenCount: Int
}

/// 18 soruluk puanlama formu: sorular, adımlar ve görünme kuralları.
enum RatingForm {
    static let questions: [Question] = [
        Question(id: .q1, number: "1", title: "Hangi bölümü kullandın?", kind: .single,
                 options: [FormOption.women, FormOption.men, FormOption.unisex, FormOption.accessible, FormOption.babyRoom],
                 required: true),
        Question(id: .q2, number: "2", title: "Neyi kullandın?", kind: .multi,
                 options: [FormOption.alafranga, FormOption.alaturka, FormOption.urinal, FormOption.sinkOnly],
                 exclusive: FormOption.sinkOnly, note: "Birden fazla seçebilirsin."),
        Question(id: .q3, number: "3", title: "Genel olarak nasıldı?", kind: .range,
                 low: "Berbat", high: "Mükemmel", required: true),
        Question(id: .q4, number: "4", title: "Temizlik", kind: .range, low: "Çok kirli", high: "Pırıl pırıl"),
        Question(id: .q5, number: "5", title: "Koku", kind: .range, low: "Dayanılmaz", high: "Hiç koku yok"),
        Question(id: .q6, number: "6", title: "Sifon, kilit, musluk ve ışık çalışıyor muydu?", kind: .range,
                 low: "Hiçbiri", high: "Hepsi çalışıyordu"),
        Question(id: .q7, number: "7", title: "Kendini ne kadar güvende hissettin?", kind: .range,
                 low: "Hiç güvende değil", high: "Çok güvende"),
        Question(id: .q8, number: "8", title: "Ne kadar beklemen gerekti?", kind: .single,
                 options: ["Sıra yoktu", "1–3 dk", "3–5 dk", "5 dk+"]),
        Question(id: .q9, number: "9", title: "Tuvalet kağıdı", kind: .single,
                 options: ["Var", "Yok / bitmiş"], why: "Klozet kullandığın için"),
        Question(id: .q10, number: "10", title: "Taharet musluğu", kind: .single,
                 options: ["Var, çalışıyor", "Yok", "El duşu / ibrik var"]),
        Question(id: .q11, number: "11", title: "Klozet hijyeni", kind: .multi,
                 options: ["Otomatik örtülü klozet", "Klozet dezenfektanı", FormOption.noneOfThese],
                 exclusive: FormOption.noneOfThese, note: "Birden fazla seçebilirsin.",
                 why: "Alafranga seçtiğin için"),
        Question(id: .q12, number: "12", title: "Çanta / mont askısı", kind: .single,
                 options: ["Var", "Yok", "Raf / tabla var", "Kırık"]),
        Question(id: .q13, number: "13", title: "Sabun", kind: .single, options: ["Var", "Yok / bitmiş"]),
        Question(id: .q14, number: "14", title: "Elini nasıl kuruladın?", kind: .single,
                 options: ["Üflemeli makine", "Peçete / kağıt havlu", "Hiç yok"]),
        Question(id: .q15, number: "15", title: "Ped", kind: .single,
                 options: ["Var", "Yok", "Paralı"], why: "Seçtiğin bölüm için"),
        Question(id: .q16, number: "16", title: "Engelli tuvaletini ne kadar rahat kullanabildin?", kind: .range,
                 low: "Kullanılamaz", high: "Çok rahat", why: "Engelli tuvaleti seçtiğin için"),
        Question(id: .q16b, number: "16b", title: "Neler vardı?", kind: .multi,
                 options: ["Rampa / asansör", "Tutunma barı", "Geniş kabin", "Alçak lavabo", "Acil çağrı butonu"],
                 note: "Birden fazla seçebilirsin."),
        Question(id: .q17, number: "17", title: "Kimler kullanabiliyor?", kind: .single,
                 options: ["Herkese açık", "Sadece müşterilere", FormOption.needsCode],
                 input: QuestionInput(whenOption: FormOption.needsCode,
                                      placeholder: "Kod ya da nerede yazdığı (isteğe bağlı)", numeric: false)),
        Question(id: .q18, number: "18", title: "Ücretli miydi?", kind: .single,
                 options: ["Ücretsiz", FormOption.paid, "Müşteriye ücretsiz"],
                 input: QuestionInput(whenOption: FormOption.paid, placeholder: "Tutar, ₺", numeric: true)),
    ]

    static let steps: [FormStep] = [
        FormStep(title: "Hangi tuvalet?", subtitle: "Cevabına göre sadece seninle ilgili soruları soracağız.", ids: [.q1, .q2]),
        FormStep(title: "İlk izlenim", subtitle: "Bir rakama dokunman yeter.", ids: [.q3, .q4, .q5]),
        FormStep(title: "Her şey çalışıyor muydu?", subtitle: "Sıradaki kişi ne bulacağını bilsin.", ids: [.q6, .q7, .q8]),
        FormStep(title: "Kabin içi", subtitle: "Kağıt, taharet, askı. Hızlıca işaretle.", ids: [.q9, .q10, .q11, .q12]),
        FormStep(title: "Lavabo", subtitle: "Sabun ve kurutma.", ids: [.q13, .q14]),
        FormStep(title: "Bölüme özel", subtitle: "Bu bilgiyi arayan çok kişi var.", ids: [.q15, .q16, .q16b]),
        FormStep(title: "Mekan", subtitle: "Kapıda sürpriz olmasın.", ids: [.q17, .q18]),
    ]

    static func question(_ id: QuestionID) -> Question {
        questions.first { $0.id == id }!
    }

    // MARK: Görünme kuralları

    /// Kabin (alafranga ya da alaturka) kullanıldı mı?
    static func usedCabin(_ a: RatingAnswers) -> Bool {
        a.has(.q2, FormOption.alafranga) || a.has(.q2, FormOption.alaturka)
    }

    static func isVisible(_ id: QuestionID, _ a: RatingAnswers) -> Bool {
        let section = a.choice[.q1]
        switch id {
        case .q2:
            return section != FormOption.babyRoom
        case .q9, .q10, .q12:
            return usedCabin(a)
        case .q11:
            return a.has(.q2, FormOption.alafranga)
        case .q15:
            return [FormOption.women, FormOption.unisex, FormOption.accessible].contains(section ?? "")
        case .q16, .q16b:
            return section == FormOption.accessible
        default:
            return true
        }
    }

    static func isAnswered(_ q: Question, _ a: RatingAnswers) -> Bool {
        switch q.kind {
        case .single: return a.choice[q.id] != nil
        case .multi: return !(a.choices[q.id] ?? []).isEmpty
        case .range: return a.scores[q.id] != nil
        }
    }

    /// Pisuar yalnızca Erkek bölümünde sunulur.
    static func options(for q: Question, _ a: RatingAnswers) -> [String] {
        q.options.filter { !($0 == FormOption.urinal && a.choice[.q1] != FormOption.men) }
    }

    private static func lockDropped(_ a: RatingAnswers) -> Bool {
        !(a.choices[.q2] ?? []).isEmpty && !usedCabin(a)
    }

    static func title(for q: Question, _ a: RatingAnswers) -> String {
        if q.id == .q6 && lockDropped(a) { return "Sifon, musluk ve ışık çalışıyor muydu?" }
        return q.title
    }

    static func why(for q: Question, _ a: RatingAnswers) -> String? {
        if q.id == .q6 { return lockDropped(a) ? "Kabin kullanmadığın için kilit sorulmuyor" : nil }
        return q.why
    }

    static func note(for q: Question, _ a: RatingAnswers) -> String? {
        if q.id == .q2 && a.choice[.q1] != FormOption.men {
            return (q.note ?? "") + " Pisuar seçeneği Erkek bölümünde çıkar."
        }
        return q.note
    }

    static func showsInput(for q: Question, _ a: RatingAnswers) -> Bool {
        guard let input = q.input else { return false }
        return a.choice[q.id] == input.whenOption
    }

    /// 1–5 puanın yanında görünen kelime.
    static func word(for q: Question, value: Int?) -> String {
        guard let v = value else { return "Seç" }
        switch v {
        case 1: return q.low
        case 2: return "Kötü"
        case 3: return "İdare eder"
        case 4: return "İyi"
        default: return q.high
        }
    }

    // MARK: Cevap değiştirme

    static func select(_ option: String, for q: Question, in a: inout RatingAnswers) {
        switch q.kind {
        case .multi:
            var current = a.choices[q.id] ?? []
            if current.contains(option) {
                current.removeAll { $0 == option }
            } else if option == q.exclusive {
                current = [option]
            } else {
                current.removeAll { $0 == q.exclusive }
                current.append(option)
            }
            a.choices[q.id] = current
        case .single:
            a.choice[q.id] = a.choice[q.id] == option ? nil : option
        case .range:
            return
        }
        if q.id == .q1 {
            if a.choice[.q1] != FormOption.men {
                a.choices[.q2]?.removeAll { $0 == FormOption.urinal }
            }
            if a.choice[.q1] == FormOption.babyRoom {
                a.choices[.q2] = []
            }
        }
    }

    static func setScore(_ value: Int, for q: Question, in a: inout RatingAnswers) {
        a.scores[q.id] = a.scores[q.id] == value ? nil : value
    }

    // MARK: Adımlar

    static func visibleSteps(_ a: RatingAnswers) -> [VisibleStep] {
        steps.compactMap { step in
            let shown = step.ids.filter { isVisible($0, a) }.map(question)
            guard !shown.isEmpty else { return nil }
            return VisibleStep(title: step.title, subtitle: step.subtitle,
                               questions: shown, hiddenCount: step.ids.count - shown.count)
        }
    }

    static func hiddenCount(_ a: RatingAnswers) -> Int {
        questions.filter { !isVisible($0.id, a) }.count
    }

    static func answeredCount(_ a: RatingAnswers) -> Int {
        questions.filter { isVisible($0.id, a) && isAnswered($0, a) }.count
    }

    /// Zorunlu sorular (1 ve 3) cevaplandıysa form gönderilebilir.
    static func canSend(_ a: RatingAnswers) -> Bool {
        questions.filter(\.required).allSatisfy { isAnswered($0, a) }
    }

    /// Adımdaki cevaplanmamış zorunlu soru için uyarı; yoksa `nil`.
    static func blocker(for step: VisibleStep, _ a: RatingAnswers) -> String? {
        guard let missing = step.questions.first(where: { $0.required && !isAnswered($0, a) }) else { return nil }
        return missing.id == .q1 ? "Devam etmek için bölümünü seç" : "Devam etmek için genel puanı ver"
    }

    static func nextLabel(step: VisibleStep, isLast: Bool, _ a: RatingAnswers) -> String {
        if isLast { return "Gönder" }
        let anyAnswered = step.questions.contains { isAnswered($0, a) }
        return (anyAnswered || blocker(for: step, a) != nil) ? "Devam" : "Bu adımı atla"
    }

    /// Adım başındaki kısa teşvik mesajı.
    static func cheer(stepIndex: Int, stepCount: Int, hidden: Int) -> String? {
        if stepIndex == 1 { return hidden > 0 ? "Seçimine göre \(hidden) soruyu atladık" : "Güzel başlangıç" }
        if stepIndex == 2 { return "Süper, en önemli kısım tamam" }
        if stepIndex > 0 && stepIndex == stepCount - 1 { return "Son adım!" }
        if stepIndex > 0 { return "Çok iyi gidiyorsun" }
        return nil
    }

    /// Gizlenen sorulara ait cevapları ayıklar; sunucuya bu hali gönderilir.
    static func sanitized(_ a: RatingAnswers) -> RatingAnswers {
        var out = RatingAnswers()
        for q in questions where isVisible(q.id, a) {
            out.choice[q.id] = a.choice[q.id]
            if let c = a.choices[q.id], !c.isEmpty { out.choices[q.id] = c }
            out.scores[q.id] = a.scores[q.id]
            if showsInput(for: q, a), let note = a.notes[q.id]?.trimmingCharacters(in: .whitespaces), !note.isEmpty {
                out.notes[q.id] = note
            }
        }
        return out
    }
}
