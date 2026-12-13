import MapKit
import SwiftUI

/// Uygulama içi yürüyüş tarifi.
struct RouteScreen: View {
    let place: Place
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var router: Router
    @Environment(\.dismiss) private var dismiss
    @State private var route: MKRoute?
    @State private var camera: MapCameraPosition = .automatic

    private var origin: Coordinate {
        store.locationDenied ? store.anchor : (store.location.coordinate ?? store.anchor)
    }

    /// Gerçek konum yoksa başlangıç noktası elle çizilir.
    private var showsOriginDot: Bool {
        store.locationDenied || store.location.coordinate == nil
    }

    private var lineStyle: StrokeStyle {
        StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round, dash: [2, 11])
    }

    var body: some View {
        Map(position: $camera) {
            if showsOriginDot {
                Annotation("Başlangıç", coordinate: origin.cl) {
                    Circle()
                        .fill(Theme.primary)
                        .frame(width: 20, height: 20)
                        .overlay(Circle().strokeBorder(Theme.surface, lineWidth: 3))
                }
                .annotationTitles(.hidden)
            }
            if !showsOriginDot {
                UserAnnotation()
            }
            if let route {
                MapPolyline(route.polyline).stroke(Theme.primary, style: lineStyle)
            }
            if route == nil {
                MapPolyline(coordinates: [origin.cl, place.coordinate.cl]).stroke(Theme.primary, style: lineStyle)
            }
            Annotation(place.name, coordinate: place.coordinate.cl, anchor: .bottom) {
                ScorePin(place: place)
            }
            .annotationTitles(.hidden)
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .mapControlVisibility(.hidden)
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomCard }
        .onAppear { camera = .region(region) }
        .task { await loadRoute() }
    }

    private var region: MKCoordinateRegion {
        let o = origin
        let d = place.coordinate
        let center = Coordinate(latitude: (o.latitude + d.latitude) / 2, longitude: (o.longitude + d.longitude) / 2)
        let span = max(350, o.distance(to: d) * 2.4)
        return MKCoordinateRegion(center: center.cl, latitudinalMeters: span, longitudinalMeters: span)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            IconButton(systemImage: "chevron.left", label: "Geri", fill: Theme.surface, shadow: true) { dismiss() }
            VStack(alignment: .leading, spacing: 1) {
                Text(place.name).font(.app(15, .bold))
                Text(place.area).font(.app(13)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(padding: 10, shadow: true)
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
    }

    private var bottomCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(walkMinutes) dk").font(.app(32, .extraBold)).foregroundStyle(Theme.primaryText)
                Text("\(Fmt.distance(distanceMeters)) · yürüyerek").font(.app(15)).foregroundStyle(Theme.muted)
            }
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 10) {
                        StepNumber(number: index + 1)
                        Text(step).font(.app(14)).padding(.top, 5)
                    }
                }
            }
            if place.needsCode {
                StatusPill(text: "Şifre gerekiyor: \(place.codeText)", kind: .warn)
            }
            HStack(spacing: 10) {
                Button("Bitir") { dismiss() }
                    .buttonStyle(.appSecondary)
                Button("Vardım") { router.showBanner(for: place.id) }
                    .buttonStyle(.appPrimary)
            }
        }
        .card(padding: 18, shadow: true)
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }

    // MARK: Rota

    private var walkMinutes: Int {
        guard let route else { return place.walkMinutes }
        return max(1, Int((route.expectedTravelTime / 60).rounded()))
    }

    private var distanceMeters: Int {
        guard let route else { return place.distanceMeters }
        return Int((route.distance / 10).rounded()) * 10
    }

    private var steps: [String] {
        let real = (route?.steps ?? []).map(\.instructions).filter { !$0.isEmpty }
        if !real.isEmpty { return Array(real.prefix(3)) }
        return ["Kuzeye düz devam et, \(place.firstLegText)", "Sağa dön, girişten sonra tabelaları izle"]
    }

    /// Apple Haritalar'dan yürüyüş rotası ister; alınamazsa düz çizgi ve örnek tarif kalır.
    private func loadRoute() async {
        guard !store.offline else { return }
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: origin.cl))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate.cl))
        request.transportType = .walking
        guard let response = try? await MKDirections(request: request).calculate(),
              let first = response.routes.first else { return }
        withAnimation { route = first }
    }
}
