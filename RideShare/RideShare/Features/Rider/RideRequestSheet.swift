import SwiftUI
import MapKit

/// Bottom sheet for entering pickup + destination before requesting a ride.
struct RideRequestSheet: View {
    @Bindable var vm: RideRequestViewModel
    let riderId: String
    let onConfirm: () -> Void

    @State private var originResults: [MKMapItem] = []
    @State private var destResults:   [MKMapItem] = []
    @State private var originFocused  = false

    @State private var isFetchingLocation = false
    @State private var locationFetchError: String?
    private let locationFetcher = RiderLocationFetcher()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchFields
                Divider()
                resultsList
                Spacer()
                confirmButton
            }
            .navigationTitle("Plan Your Ride")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Search Fields

    private var searchFields: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "circle.fill")
                    .foregroundStyle(.green)
                    .font(.system(size: 12))
                TextField("Pickup location", text: $vm.originAddress)
                    .onTapGesture { originFocused = true }
                    .onChange(of: vm.originAddress) { _, v in search(query: v, isOrigin: true) }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))

            currentLocationButton

            HStack {
                Image(systemName: "mappin.circle.fill")
                    .foregroundStyle(.red)
                    .font(.system(size: 12))
                TextField("Destination", text: $vm.destAddress)
                    .onTapGesture { originFocused = false }
                    .onChange(of: vm.destAddress) { _, v in search(query: v, isOrigin: false) }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding()
    }

    private var currentLocationButton: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                useCurrentLocation()
            } label: {
                HStack(spacing: 6) {
                    if isFetchingLocation {
                        ProgressView().scaleEffect(0.8)
                    } else {
                        Image(systemName: "location.fill").font(.caption)
                    }
                    Text(isFetchingLocation ? "Fetching location…" : "Use Current Location")
                        .font(.subheadline)
                }
                .foregroundStyle(isFetchingLocation ? Color.secondary : Color.blue)
            }
            .disabled(isFetchingLocation)

            if let err = locationFetchError {
                Text(err).font(.caption).foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    // MARK: - Results

    private var resultsList: some View {
        let results = originFocused ? originResults : destResults
        return List(results, id: \.self) { item in
            Button {
                selectItem(item, isOrigin: originFocused)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name ?? "")
                        .font(.subheadline)
                    Text(item.placemark.title ?? "")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.primary)
        }
        .listStyle(.plain)
    }

    // MARK: - Confirm Button

    private var confirmButton: some View {
        Button(action: onConfirm) {
            Label("Request Ride", systemImage: "car.fill")
                .frame(maxWidth: .infinity)
                .padding()
                .background(canRequest ? Color.blue : Color.gray)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .disabled(!canRequest)
        .padding()
    }

    private var canRequest: Bool {
        vm.originCoordinate != nil && vm.destCoordinate != nil
    }

    // MARK: - Search Logic

    private func search(query: String, isOrigin: Bool) {
        guard !query.isEmpty else {
            if isOrigin { originResults = [] } else { destResults = [] }
            return
        }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            request.resultTypes = [.address, .pointOfInterest]
            let items = (try? await MKLocalSearch(request: request).start())?.mapItems ?? []
            if isOrigin { originResults = items } else { destResults = items }
        }
    }

    private func selectItem(_ item: MKMapItem, isOrigin: Bool) {
        let coord   = item.placemark.coordinate
        let address = item.name ?? item.placemark.title ?? ""
        if isOrigin {
            vm.originAddress    = address
            vm.originCoordinate = coord
            originResults       = []
        } else {
            vm.destAddress    = address
            vm.destCoordinate = coord
            destResults       = []
        }
    }

    private func useCurrentLocation() {
        isFetchingLocation = true
        locationFetchError = nil
        originFocused = false
        Task {
            do {
                let (coord, address) = try await locationFetcher.fetch()
                vm.originCoordinate = coord
                vm.originAddress    = address
                originResults       = []
            } catch {
                locationFetchError = error.localizedDescription
            }
            isFetchingLocation = false
        }
    }
}

#Preview {
    RideRequestSheet(vm: RideRequestViewModel(), riderId: "preview-rider", onConfirm: {})
}
