import MapKit
import SwiftUI

/// Tuvalet sayfası: puanlar, bilmen gerekenler, yol, yorumlar.
struct DetailSheet: View {
    let placeID: String
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var showReport = false
    @State private var replyingTo: String?
    @State private var draft = ""

    var body: some View {
        Group {
            if let place = store.place(placeID) {
                content(place)
            } else {
                Text("Bu tuvalet artık listede yok.")
                    .font(.app(16, .bold))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Theme.surface.ignoresSafeArea())
        .foregroundStyle(Theme.ink)
        .tint(Theme.primaryText)
        .toastOverlay(bottomPadding: 96)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .fullScreenCover(item: $router.detailCover) { cover in
            FullCoverView(cover: cover)
        }
    }

    private func content(_ place: Place) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header(place)
                    liveStatuses(place)
                    SectionTitle(text: "Ayrıntılı puanlar", size: 15).padding(.top, 8).padding(.bottom, 8)
                    subScores(place)
                    SectionTitle(text: "Bilmen gerekenler", size: 15).padding(.top, 18).padding(.bottom, 8)
                    facts(place)
                    SectionTitle(text: "Yol", size: 15).padding(.top, 18).padding(.bottom, 8)
                    routePreview(place)
                    SectionTitle(text: "Son yorumlar", size: 15).padding(.top, 18).padding(.bottom, 8)
                    if place.reviews.isEmpty {
                        // B6: rulo yuvarlanarak gelir, ilk puana davet eder.
                        LoopArtView(art: .tumble).frame(maxWidth: 260).frame(maxWidth: .infinity)
                    }
                    VStack(spacing: 8) {
                        ForEach(place.reviews) { review in
                            reviewCard(review)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 22)
                .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.interactively)

            RowDivider()
            HStack(spacing: 8) {
                Button("Durum bildir") { showReport = true }
                    .buttonStyle(.app(.secondary, fullWidth: false))
                Button("Yol tarifi") { router.startRoute(place.id) }
                    .buttonStyle(.app(.secondary, fullWidth: false))
                Button("Puan ver") { router.startRating(place.id) }
                    .buttonStyle(.appPrimary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .sheet(isPresented: $showReport) {
            ReportSheet(place: place)
        }
    }

    // MARK: Bölümler

    private func header(_ place: Place) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                Text(place.name)
                    .font(.app(25, .extraBold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                IconButton(systemImage: "xmark", label: "Kapat", circular: true) { dismiss() }
            }
            Group {
                Text(place.area)
                Text("\(Fmt.distance(place.distanceMeters)) · \(place.walkMinutes) dk yürüme · \(place.hours)")
            }
            .font(.app(13))
            .foregroundStyle(Theme.muted)

            HStack(spacing: 14) {
                ScoreBadge(text: Fmt.score(place.score), level: place.level, size: .large)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(place.reviewCount) değerlendirme").font(.app(16, .bold))
                    Text("Son değerlendirme \(place.lastReviewAgo)").font(.app(14)).foregroundStyle(Theme.muted)
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private func liveStatuses(_ place: Place) -> some View {
        let statuses = store.statuses(for: place)
        if !statuses.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(statuses) { status in
                    HStack(alignment: .center, spacing: 8) {
                        StatusPill(text: status.text, kind: status.kind)
                        Text(status.isMine ? "\(status.ago) · senin bildirimin · \(status.expiresIn)"
                                           : "\(status.ago) · \(status.confirmations) kişi · \(status.expiresIn)")
                            .font(.app(12))
                            .foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(.bottom, 8)
            .animation(.easeOut(duration: 0.3), value: statuses.count)
        }
    }

    private func subScores(_ place: Place) -> some View {
        let items: [(String, Double)] = [
            ("Temizlik", place.sub.cleanliness), ("Koku", place.sub.smell),
            ("Çalışıyor mu", place.sub.working), ("Güvenlik", place.sub.safety),
        ]
        return VStack(spacing: 10) {
            ForEach(items, id: \.0) { item in
                HStack(spacing: 10) {
                    Text(item.0).font(.app(14)).frame(width: 104, alignment: .leading)
                    ProgressBar(fraction: item.1 / 5, tint: ScoreLevel(item.1).fill)
                    Text(Fmt.score(item.1)).font(.app(14, .bold)).monospacedDigit().frame(width: 34, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.0): 5 üzerinden \(Fmt.score(item.1))")
            }
        }
    }

    private func facts(_ place: Place) -> some View {
        let items: [(String, String)] = [
            ("Tuvalet tipi", place.types), ("Taharet musluğu", place.taharetText),
            ("Ücret", place.fee), ("Kimler kullanabilir", place.access),
            ("Kod / şifre", place.codeText), ("Bekleme", place.waitText),
            ("Engelli erişimi", place.isAccessible ? "Var" : "Yok"), ("Bebek bakım", place.hasBabyCare ? "Var" : "Yok"),
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
            ForEach(items, id: \.0) { item in
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.0).font(.app(12)).foregroundStyle(Theme.muted)
                    Text(item.1).font(.app(14, .bold))
                }
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func routePreview(_ place: Place) -> some View {
        Button {
            router.startRoute(place.id)
        } label: {
            VStack(spacing: 0) {
                Map(initialPosition: .region(MKCoordinateRegion(center: place.coordinate.cl,
                                                                latitudinalMeters: 500, longitudinalMeters: 500))) {
                    Annotation(place.name, coordinate: place.coordinate.cl, anchor: .bottom) {
                        ScorePin(place: place)
                    }
                    .annotationTitles(.hidden)
                }
                .mapStyle(.standard(pointsOfInterest: .excludingAll))
                .frame(height: 110)
                .allowsHitTesting(false)
                .accessibilityHidden(true)

                HStack {
                    Text("\(place.walkMinutes) dk yürüme · \(Fmt.distance(place.distanceMeters))").font(.app(14, .bold))
                    Spacer()
                    Text("Uygulamada aç").font(.app(14, .bold)).foregroundStyle(Theme.primaryText)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Yol tarifini aç")
    }

    // MARK: Yorumlar

    private func reviewCard(_ review: Review) -> some View {
        let replies = store.replies(for: review)
        let isReplying = replyingTo == review.id

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(review.author).font(.app(14, .bold))
                Spacer()
                ScoreBadge(text: "\(review.score)", level: ScoreLevel(Double(review.score)), size: .small)
            }
            Text(review.text).font(.app(14))
            Text("\(review.ago) · konumla doğrulandı").font(.app(12)).foregroundStyle(Theme.muted)

            HStack(spacing: 8) {
                VoteControl(targetID: review.id, baseVotes: review.votes)
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        replyingTo = isReplying ? nil : review.id
                        draft = ""
                    }
                } label: {
                    Label("Yanıtla", systemImage: "bubble.left")
                        .font(.app(13, .bold))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 8)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if !replies.isEmpty {
                    Text("\(replies.count) yanıt").font(.app(12)).foregroundStyle(Theme.muted)
                }
            }
            .padding(.top, 4)

            if !replies.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(replies) { reply in
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(reply.author).font(.app(13, .bold))
                                Text(reply.ago).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                            Text(reply.text).font(.app(14))
                            VoteControl(targetID: reply.id, baseVotes: reply.votes, small: true)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.leading, 12)
                .overlay(alignment: .leading) {
                    Rectangle().fill(Theme.line).frame(width: 2)
                }
                .padding(.leading, 8)
                .padding(.top, 2)
            }

            if isReplying {
                VStack(alignment: .trailing, spacing: 8) {
                    TextField("Yanıtını yaz", text: $draft)
                        .font(.app(16))
                        .submitLabel(.send)
                        .onSubmit { sendReply(to: review) }
                        .padding(.horizontal, 14)
                        .frame(height: 46)
                        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
                    HStack(spacing: 8) {
                        Button("Vazgeç") {
                            replyingTo = nil
                            draft = ""
                        }
                        .buttonStyle(.app(.secondary, compact: true, fullWidth: false))
                        Button("Yanıtı gönder") { sendReply(to: review) }
                            .buttonStyle(.app(.primary, compact: true, fullWidth: false))
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.line))
    }

    private func sendReply(to review: Review) {
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        withAnimation(.easeOut(duration: 0.35)) {
            store.addReply(to: review, text: draft)
            replyingTo = nil
            draft = ""
        }
    }
}

/// Faydalı / faydalı değil oyu.
struct VoteControl: View {
    let targetID: String
    let baseVotes: Int
    var small = false
    @EnvironmentObject private var store: AppStore

    var body: some View {
        let mine = store.vote(for: targetID)
        HStack(spacing: 2) {
            button(up: true, isOn: mine == 1)
            Text("\(baseVotes + mine)")
                .font(.app(14, .bold))
                .monospacedDigit()
                .foregroundStyle(mine == 1 ? Theme.primaryText : mine == -1 ? Theme.bad : Theme.ink)
                .frame(minWidth: 24)
                .contentTransition(.numericText())
            button(up: false, isOn: mine == -1)
        }
        .padding(2)
        .background(Theme.surface2, in: Capsule())
        .animation(.spring(response: 0.28, dampingFraction: 0.6), value: mine)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Oyla, şu an \(baseVotes + mine)")
    }

    private func button(up: Bool, isOn: Bool) -> some View {
        let side: CGFloat = small ? 36 : 40
        return Button {
            store.toggleVote(targetID, value: up ? 1 : -1)
        } label: {
            Image(systemName: (up ? "arrowshape.up" : "arrowshape.down") + (isOn ? ".fill" : ""))
                .font(.system(size: small ? 13 : 15, weight: .semibold))
                .foregroundStyle(isOn ? (up ? Theme.primaryText : Theme.bad) : Theme.muted)
                .scaleEffect(isOn ? 1.12 : 1)
                .frame(width: side, height: side)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(up ? "Faydalı" : "Faydalı değil")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
