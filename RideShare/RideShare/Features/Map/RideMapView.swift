import SwiftUI
import MapKit

// MARK: - Annotation Models

struct PickupAnnotation: Identifiable {
    let id = "pickup"
    let coordinate: CLLocationCoordinate2D
}

struct DropoffAnnotation: Identifiable {
    let id = "dropoff"
    let coordinate: CLLocationCoordinate2D
}

struct DriverAnnotation: Identifiable {
    let id: String  // driverId
    var coordinate: CLLocationCoordinate2D
    var heading: Double
}

// MARK: - Shared Map View

/// Reusable map component shared by rider and driver screens.
/// All pins + route are passed in; this view has no business logic.
struct RideMapView: View {
    var pickup: CLLocationCoordinate2D?
    var dropoff: CLLocationCoordinate2D?
    var driverAnnotation: DriverAnnotation?
    var route: MKRoute?

    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @Namespace private var mapNamespace

    var body: some View {
        Map(position: $position, scope: mapNamespace) {
            // User's own location (blue dot)
            UserAnnotation()

            // Pickup pin
            if let pickup {
                Annotation("Pickup", coordinate: pickup) {
                    MapPin(color: .green, symbol: "figure.wave")
                }
            }

            // Dropoff pin
            if let dropoff {
                Annotation("Dropoff", coordinate: dropoff) {
                    MapPin(color: .red, symbol: "flag.checkered")
                }
            }

            // Driver marker
            if let driver = driverAnnotation {
                Annotation("Driver", coordinate: driver.coordinate) {
                    DriverMarker(heading: driver.heading)
                }
            }

            // Route polyline
            if let route {
                MapPolyline(route.polyline)
                    .stroke(.blue, lineWidth: 4)
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .onChange(of: coordKey(pickup)) { _, _ in
            guard let p = pickup, dropoff == nil else { return }
            position = .region(MKCoordinateRegion(
                center: p,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            ))
        }
        .onChange(of: coordKey(dropoff)) { _, _ in
            fitAnnotations()
        }
    }

    // MARK: - Helpers

    private func coordKey(_ coord: CLLocationCoordinate2D?) -> String {
        guard let coord else { return "" }
        return "\(coord.latitude),\(coord.longitude)"
    }

    private func fitAnnotations() {
        guard let pickup, let dropoff else { return }
        let midLat = (pickup.latitude  + dropoff.latitude)  / 2
        let midLng = (pickup.longitude + dropoff.longitude) / 2
        let spanLat = abs(pickup.latitude  - dropoff.latitude)  * 1.5
        let spanLng = abs(pickup.longitude - dropoff.longitude) * 1.5
        position = .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: midLat, longitude: midLng),
            span: MKCoordinateSpan(
                latitudeDelta: max(spanLat, 0.01),
                longitudeDelta: max(spanLng, 0.01)
            )
        ))
    }
}

// MARK: - Sub-components

private struct MapPin: View {
    let color: Color
    let symbol: String

    var body: some View {
        ZStack {
            Circle()
                .fill(color)
                .frame(width: 36, height: 36)
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
        }
        .shadow(radius: 3)
    }
}

private struct DriverMarker: View {
    let heading: Double

    var body: some View {
        ZStack {
            Circle()
                .fill(.blue)
                .frame(width: 42, height: 42)
            Image(systemName: "car.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .rotationEffect(.degrees(heading))
        }
        .shadow(radius: 4)
    }
}

#Preview("With Pins") {
    RideMapView(
        pickup:  CLLocationCoordinate2D(latitude: 40.7527, longitude: -73.9772),
        dropoff: CLLocationCoordinate2D(latitude: 40.7580, longitude: -73.9855)
    )
    .ignoresSafeArea()
}

#Preview("Empty") {
    RideMapView()
        .ignoresSafeArea()
}
