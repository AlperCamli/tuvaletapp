import Combine
import Foundation
import Network
import SwiftUI

enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "Sistem"
        case .light: return "Açık"
        case .dark: return "Koyu"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Tuvalete yakınlık doğrulamasının sonucu.
enum Proximity: Equatable {
    case verified(meters: Int)
    case tooFar(meters: Int)
    case unknown
}

/// Uygulamanın verisi ve kullanıcı durumu.
@MainActor
final class AppStore: ObservableObject {
    let location: LocationManager
    private let service: ToiletService
    private let defaults: UserDefaults

    // Veriler
    @Published private(set) var places: [Place] = []
    @Published private(set) var isLoading = false
    @Published private(set) var hasLoaded = false
    @Published private(set) var anchor: Coordinate = .defaultCenter
    @Published private(set) var lastSync: Date?
    @Published private(set) var support: SupportSummary = MockData.support
    @Published private(set) var isOnline = true

    // Filtre ve sıralama
    @Published var filters = FilterState()
    @Published var sort: SortOrder = .match

    // Kullanıcının bu oturumdaki katkıları
    @Published private(set) var votes: [String: Int] = [:]
    @Published private(set) var myReplies: [String: [ReviewReply]] = [:]
    @Published private(set) var myReports: [String: [LiveStatus]] = [:]
    @Published private(set) var user: UserState {
        didSet { saveUser() }
    }
    /// Seri, toplam puan, rozetler, avatar ve destekçi kademesi.
    @Published private(set) var game: GameState {
        didSet { saveGame() }
    }

    // Ayarlar
    @Published var onboardingDone: Bool {
        didSet { defaults.set(onboardingDone, forKey: Keys.onboardingDone) }
    }
    @Published var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }
    @Published var notifyAfterVisit: Bool {
        didSet { defaults.set(notifyAfterVisit, forKey: Keys.notifyAfterVisit) }
    }
    @Published var notifyImpact: Bool {
        didSet { defaults.set(notifyImpact, forKey: Keys.notifyImpact) }
    }
    @Published var notifyBadges: Bool {
        didSet { defaults.set(notifyBadges, forKey: Keys.notifyBadges) }
    }

    // Demo anahtarları
    @Published var demoOffline = false
    @Published var demoLocationDenied = false
    @Published var demoTooFar = false

    @Published private(set) var toast: String?

    /// Zincirle başlatılan son yenileme sunucudan veri getirdi mi.
    private var chainSynced = false
    private var toastTask: Task<Void, Never>?
    private var profileSync: Task<Void, Never>?
    private var cancellables: Set<AnyCancellable> = []
    private let pathMonitor = NWPathMonitor()

    private enum Keys {
        static let onboardingDone = "onboardingDone"
        static let appearance = "appearance"
        static let notifyAfterVisit = "notifyAfterVisit"
        static let notifyImpact = "notifyImpact"
        static let notifyBadges = "notifyBadges"
        static let user = "userState"
        static let game = "gameState"
    }

    init(service: ToiletService, location: LocationManager, defaults: UserDefaults = .standard) {
        self.service = service
        self.location = location
        self.defaults = defaults

        onboardingDone = defaults.bool(forKey: Keys.onboardingDone)
        appearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        notifyAfterVisit = defaults.object(forKey: Keys.notifyAfterVisit) as? Bool ?? true
        notifyImpact = defaults.object(forKey: Keys.notifyImpact) as? Bool ?? true
        notifyBadges = defaults.object(forKey: Keys.notifyBadges) as? Bool ?? true
        if let data = defaults.data(forKey: Keys.user), let saved = try? JSONDecoder().decode(UserState.self, from: data) {
            user = saved
        } else {
            user = UserState()
        }
        if let data = defaults.data(forKey: Keys.game), let saved = try? JSONDecoder().decode(GameState.self, from: data) {
            game = saved
        } else {
            game = Self.freshGame()
        }

        // Konum izni değişince bu store'u izleyen ekranlar da yenilensin.
        location.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        location.$coordinate
            .compactMap { $0 }
            .sink { [weak self] c in self?.locationUpdated(c) }
            .store(in: &cancellables)

        pathMonitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in self?.connectivityChanged(online) }
        }
        pathMonitor.start(queue: DispatchQueue(label: "temizmi.network"))
    }

    // MARK: Yükleme

    func loadIfNeeded() async {
        guard !hasLoaded, !isLoading else { return }
        await load(around: location.coordinate ?? anchor)
    }

    func load(around center: Coordinate) async {
        guard !offline, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            async let fetched = service.fetchPlaces(near: center)
            async let summary = service.fetchSupportSummary()
            places = try await fetched
            support = (try? await summary) ?? support
            anchor = center
            lastSync = Date()
            hasLoaded = true
        } catch {
            showToast("Tuvaletler yüklenemedi. Tekrar dene.")
        }
    }

    /// İlk yükleme henüz yapılamadı (ör. açılışta bağlantı yoktu).
    var needsFirstLoad: Bool { !hasLoaded && !isLoading }

    func retryLoad() {
        Task { await load(around: location.coordinate ?? anchor) }
    }

    private func connectivityChanged(_ online: Bool) {
        isOnline = online
        // Bağlantı geri geldiyse ve elde veri yoksa kendiliğinden yükle.
        if online, onboardingDone, needsFirstLoad, !demoOffline { retryLoad() }
    }

    private func locationUpdated(_ c: Coordinate) {
        // Kullanıcı son yüklenen merkezden belirgin biçimde uzaklaştıysa çevresini yeniden getir.
        guard onboardingDone, !isLoading, anchor.distance(to: c) > 1500 else { return }
        Task { await load(around: c) }
    }

    // MARK: Durum

    var offline: Bool { demoOffline || !isOnline }

    /// Konum kullanılamıyor: izin yok ya da demo anahtarı açık.
    var locationDenied: Bool { demoLocationDenied || !location.isAuthorized }

    var offlineText: String {
        guard let lastSync else { return "Bağlantı yok." }
        let minutes = demoOffline ? 18 : Int(Date().timeIntervalSince(lastSync) / 60)
        let when = minutes < 1 ? "Az önce" : "\(minutes) dk önce"
        return "Bağlantı yok. \(when) kaydedilen bilgileri görüyorsun."
    }

    var locationStatusText: String {
        if demoLocationDenied { return "Kapalı" }
        switch location.status {
        case .authorizedAlways: return "Her zaman"
        case .authorizedWhenInUse: return "Uygulamayı kullanırken"
        case .notDetermined: return "Sorulmadı"
        default: return "Kapalı"
        }
    }

    // MARK: Listeler

    var filteredPlaces: [Place] { places.filter(filters.passes) }

    var sortedPlaces: [Place] { PlaceRanking.sorted(filteredPlaces, by: sort) }

    var bestPlace: Place? {
        locationDenied ? nil : PlaceRanking.best(in: filteredPlaces)
    }

    func place(_ id: String) -> Place? { places.first { $0.id == id } }

    func statuses(for place: Place) -> [LiveStatus] {
        (myReports[place.id] ?? []) + place.statuses
    }

    func replies(for review: Review) -> [ReviewReply] {
        review.replies + (myReplies[review.id] ?? [])
    }

    // MARK: Yakınlık

    func proximity(to place: Place) -> Proximity {
        if demoTooFar { return .tooFar(meters: 1200) }
        if AppConfig.demoMode { return .verified(meters: 20) }
        guard location.isAuthorized, let me = location.coordinate else { return .unknown }
        let meters = Int(me.distance(to: place.coordinate).rounded())
        return Double(meters) <= AppConfig.ratingRadiusMeters ? .verified(meters: meters) : .tooFar(meters: meters)
    }

    // MARK: Oy, yanıt, durum, puan

    func vote(for id: String) -> Int { votes[id] ?? 0 }

    func toggleVote(_ id: String, value: Int) {
        let new = votes[id] == value ? 0 : value
        votes[id] = new
        Task { try? await service.submitVote(targetID: id, value: new) }
    }

    func addReply(to review: Review, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let existing = myReplies[review.id] ?? []
        let reply = ReviewReply(id: "\(review.id)-m\(existing.count)", author: "Sen", text: trimmed,
                                ago: "Az önce", votes: 0, isMine: true)
        myReplies[review.id] = existing + [reply]
        showToast(offline ? "Bağlantı gelince gönderilecek." : "Yanıtın eklendi.")
        Task { try? await service.submitReply(reviewID: review.id, text: trimmed) }
    }

    /// Durum bildirimini yayınlar. Kazanılan rozetler, teşekkür animasyonu bitince `announce` ile duyurulur.
    func sendReport(for place: Place, text: String) -> StatusReportOutcome {
        let kind = MockData.reportOptions.first { $0.text == text }?.kind ?? .warn
        let existing = myReports[place.id] ?? []
        let status = LiveStatus(id: "\(place.id)-m\(existing.count)", text: text, kind: kind, ago: "Az önce",
                                expiresIn: "3 sa sonra kalkar", confirmations: 1, isMine: true)
        myReports[place.id] = [status] + existing
        user.sentReports += 1
        let outcome = game.recordStatusReport(text: text, placeID: place.id, at: Date())
        Task { try? await service.submitStatusReport(placeID: place.id, text: text) }
        return outcome
    }

    /// Puanlamayı kaydeder; oynayacak animasyonu ve kazanılanları döndürür.
    func submitRating(for place: Place, answers: RatingAnswers) -> RatingOutcome {
        let clean = RatingForm.sanitized(answers)
        let score = clean.scores[.q3] ?? 0
        user.recordRating(placeName: place.name, score: score)
        var verified = false
        if case .verified = proximity(to: place) { verified = true }
        let event = RatingEvent(score: score, placeID: place.id, placeName: place.name, date: Date(), verified: verified,
                                firstForPlace: place.reviewCount == 0,
                                accessible: place.isAccessible, babyCare: place.hasBabyCare)
        let outcome = game.record(event)
        Task { try? await service.submitRating(placeID: place.id, answers: clean) }
        return outcome
    }

    // MARK: Oyunlaştırma

    private static func freshGame() -> GameState {
        AppConfig.demoMode ? GameState.demo(now: Date()) : GameState()
    }

    /// Animasyonsuz kazanılan rozeti kısa bir bildirimle duyurur; rozet profilde “yeni” olarak bekler.
    func announce(_ badges: [String]) {
        guard let key = badges.first, let badge = GameCatalog.badge(key) else { return }
        showToast("Yeni rozet: \(badge.name). Profilinde seni bekliyor.")
    }

    /// Avatar, vitrin, unvan gibi yerel değişiklikler.
    func updateGame(_ change: (inout GameState) -> Void) {
        var next = game
        change(&next)
        guard next != game else { return }
        let profileChanged = next.look != game.look || next.hiddenFromLeaderboard != game.hiddenFromLeaderboard
        game = next
        if profileChanged { syncProfile() }
    }

    private func syncProfile() {
        profileSync?.cancel()
        profileSync = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled, let self else { return }
            let g = self.game
            try? await self.service.saveProfile(nickname: g.nickname, look: g.look, hiddenFromLeaderboard: g.hiddenFromLeaderboard)
        }
    }

    /// Zinciri çekerek yenileme.
    func chainRefresh() async {
        chainSynced = false
        if offline {
            showToast("Bağlantı yok. Liste yenilenemedi.")
            return
        }
        let before = lastSync
        await load(around: location.coordinate ?? anchor)
        chainSynced = lastSync != before
    }

    /// Girdap durup içerik yerine dönerken: yenilemeyi sayar ve sonucu yazar.
    func finishChainRefresh() {
        guard chainSynced else { return }
        chainSynced = false
        let fresh = game.recordChainRefresh(at: Date())
        if fresh.isEmpty { showToast("Az önce güncellendi", seconds: 1.6) } else { announce(fresh) }
    }

    func avatarTapped() {
        announce(game.recordAvatarTap(at: Date()))
    }

    /// Profil açılınca avatarın vereceği tepkiyi alır ve temizler.
    func takeReaction() -> PendingReaction? {
        guard let reaction = game.pendingReaction else { return nil }
        game.pendingReaction = nil
        return reaction
    }

    var nicknameWaitDays: Int {
        Nickname.daysUntilChange(changes: game.nicknameChanges, lastChange: game.nicknameChangedAt, now: Date())
    }

    /// Takma adı kaydeder. Sorun varsa döndürür.
    func setNickname(_ name: String) async -> Nickname.Problem? {
        if let problem = Nickname.validate(name) { return problem }
        if name == game.nickname { return nil }
        let free = (try? await service.isNicknameAvailable(name)) ?? false
        guard free else { return .taken }
        let hadOne = game.hasNickname
        game.nickname = name
        if hadOne {
            game.nicknameChanges += 1
            game.nicknameChangedAt = Date()
        }
        syncProfile()
        return nil
    }

    /// App Store satın alması tamamlanınca çağrılır.
    @discardableResult
    func completeSupport(_ option: SupportOption, transactionID: String?) -> SupportOutcome {
        let outcome = game.recordSupport(option, at: Date(), foundingPeriod: MockData.foundingPeriod)
        // Bu rozetler teşekkür ekranında gösterilir.
        for key in outcome.newBadges { game.markSeen(key) }
        Task { try? await service.registerSupport(productID: option.id, transactionID: transactionID) }
        return outcome
    }

    func searchPlayers(_ query: String) async -> [LeaderboardEntry]? {
        guard !offline else { return nil }
        return try? await service.searchPlayers(query)
    }

    /// Marketten Damla ile eşya alır ve takar.
    @discardableResult
    func buy(_ item: ItemDef) -> Bool {
        guard let price = game.price(of: item), game.buy(item) else { return false }
        if !game.isWearing(item) { game.toggle(item) }
        syncProfile()
        Task { try? await service.registerMarketPurchase(key: item.id, price: price) }
        return true
    }

    @discardableResult
    func buyPattern(_ key: String) -> Bool {
        let animal = game.look.animal
        guard game.buyPattern(key, for: animal) else { return false }
        game.look.pattern = key
        syncProfile()
        Task { try? await service.registerMarketPurchase(key: "\(animal.rawValue):\(key)", price: GameCatalog.patternPrice) }
        return true
    }

    func leaderboard(_ tab: LeaderboardTab) async -> LeaderboardPage? {
        guard !offline, let entries = try? await service.fetchLeaderboard() else { return nil }
        let me = game.leaderboardEntry(city: MockData.city, now: Date())
        return Leaderboard.page(all: entries, me: me, tab: tab, hiddenCrowd: MockData.hiddenCrowd(for: tab))
    }

    // MARK: Diğer

    func showToast(_ text: String, seconds: Double = 2.6) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        toastTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.2)) { self?.toast = nil }
        }
    }

    /// Demo: uygulamayı ilk açılış haline döndürür.
    func resetEverything() {
        filters.clear()
        sort = .match
        votes = [:]
        myReplies = [:]
        myReports = [:]
        user = UserState()
        game = Self.freshGame()
        demoOffline = false
        demoLocationDenied = false
        demoTooFar = false
        onboardingDone = false
    }

    private func saveGame() {
        if let data = try? JSONEncoder().encode(game) {
            defaults.set(data, forKey: Keys.game)
        }
    }

    private func saveUser() {
        if let data = try? JSONEncoder().encode(user) {
            defaults.set(data, forKey: Keys.user)
        }
    }
}
