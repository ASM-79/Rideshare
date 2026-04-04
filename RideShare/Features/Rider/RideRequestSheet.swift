import SwiftUI
import MapKit

/// Bottom sheet for entering pickup + destination before requesting a ride.
struct RideRequestSheet: View {
    @Bindable var vm: RideRequestViewModel
    let riderId: String
    let onConfirm: () -> Void

    @State private var originSearch  = ""
    @State private var destSearch    = ""
    @State private var originResults: [MKLocalSearchCompletion] = []
    @State private var destResults:   [MKLocalSearchCompletion] = []
    @State private var originFocused = false

    private let completer = MKLocalSearchCompleter()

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

    // MARK: - Results

    private var resultsList: some View {
        let results = originFocused ? originResults : destResults
        return List(results, id: \.self) { completion in
            Button {
                selectCompletion(completion, isOrigin: originFocused)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(completion.title)
                        .font(.subheadline)
                    Text(completion.subtitle)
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
        let completer = MKLocalSearchCompleter()
        completer.queryFragment = query
        completer.resultTypes = [.address, .pointOfInterest]
        // Results come via delegate — use a short Task to capture them
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            if isOrigin { originResults = completer.results }
            else        { destResults   = completer.results }
        }
    }

    private func selectCompletion(_ completion: MKLocalSearchCompletion, isOrigin: Bool) {
        Task {
            let searchRequest = MKLocalSearch.Request(completion: completion)
            let search = MKLocalSearch(request: searchRequest)
            guard let response = try? await search.start(),
                  let item = response.mapItems.first else { return }
            let coord   = item.location.coordinate
            let address = item.name ?? ""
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
    }
}
