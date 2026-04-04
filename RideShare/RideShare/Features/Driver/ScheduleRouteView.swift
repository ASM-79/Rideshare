import SwiftUI
import MapKit

struct ScheduleRouteView: View {
    @Bindable var vm: ScheduleRouteViewModel
    let driverId: String
    let onScheduled: (DriverRoute) -> Void

    @State private var startResults: [MKMapItem] = []
    @State private var destResults:  [MKMapItem] = []
    @State private var startFocused  = true
    @State private var isFetchingLocation = false
    @State private var locationFetchError: String?

    private let locationFetcher = RiderLocationFetcher()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 14) {
                        // Start location
                        VStack(spacing: 8) {
                            locationRow(
                                icon: "circle.fill", color: .green,
                                placeholder: "Start location",
                                text: $vm.startAddress,
                                onTap: { startFocused = true },
                                onChange: { search(query: $0, isStart: true) }
                            )
                            currentLocationButton
                        }

                        // Destination
                        locationRow(
                            icon: "mappin.circle.fill", color: .red,
                            placeholder: "Destination",
                            text: $vm.destAddress,
                            onTap: { startFocused = false },
                            onChange: { search(query: $0, isStart: false) }
                        )

                        Divider()

                        DatePicker("Depart after",
                                   selection: $vm.startTime,
                                   in: Date()...,
                                   displayedComponents: [.date, .hourAndMinute])

                        DatePicker("Arrive by",
                                   selection: $vm.endTime,
                                   in: vm.startTime...,
                                   displayedComponents: [.date, .hourAndMinute])

                        Stepper(
                            "Time flexibility: ±\(vm.timeFreedomMinutes) min",
                            value: $vm.timeFreedomMinutes, in: 5...60, step: 5
                        )
                        .font(.subheadline)

                        if let err = vm.errorMessage {
                            Text(err).foregroundStyle(.red).font(.footnote)
                        }
                    }
                    .padding()
                }

                let results = startFocused ? startResults : destResults
                if !results.isEmpty {
                    List(results, id: \.self) { item in
                        Button {
                            selectItem(item, isStart: startFocused)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name ?? "").font(.subheadline)
                                Text(item.placemark.title ?? "").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .tint(.primary)
                    }
                    .listStyle(.plain)
                    .frame(maxHeight: 220)
                }

                Button {
                    Task {
                        if let route = await vm.schedule(driverId: driverId) {
                            onScheduled(route)
                        }
                    }
                } label: {
                    Group {
                        if vm.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Label("Schedule Route", systemImage: "calendar.badge.plus")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(vm.canSchedule ? Color.blue : Color.gray)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!vm.canSchedule || vm.isLoading)
                .padding()
            }
            .navigationTitle("Schedule Route")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Current Location Button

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

    // MARK: - Location row

    private func locationRow(
        icon: String, color: Color,
        placeholder: String, text: Binding<String>,
        onTap: @escaping () -> Void,
        onChange: @escaping (String) -> Void
    ) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(color).font(.system(size: 12))
            TextField(placeholder, text: text)
                .onTapGesture(perform: onTap)
                .onChange(of: text.wrappedValue) { _, v in onChange(v) }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Search

    private func search(query: String, isStart: Bool) {
        guard !query.isEmpty else {
            if isStart { startResults = [] } else { destResults = [] }
            return
        }
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = query
            request.resultTypes = [.address, .pointOfInterest]
            let items = (try? await MKLocalSearch(request: request).start())?.mapItems ?? []
            if isStart { startResults = items } else { destResults = items }
        }
    }

    private func selectItem(_ item: MKMapItem, isStart: Bool) {
        let coord   = item.placemark.coordinate
        let address = item.name ?? item.placemark.title ?? ""
        if isStart {
            vm.startAddress    = address
            vm.startCoordinate = coord
            startResults       = []
        } else {
            vm.destAddress    = address
            vm.destCoordinate = coord
            destResults       = []
        }
    }

    private func useCurrentLocation() {
        isFetchingLocation = true
        locationFetchError = nil
        startFocused = false
        Task {
            do {
                let (coord, address) = try await locationFetcher.fetch()
                vm.startCoordinate = coord
                vm.startAddress    = address
                startResults       = []
            } catch {
                locationFetchError = error.localizedDescription
            }
            isFetchingLocation = false
        }
    }
}

#Preview {
    ScheduleRouteView(vm: ScheduleRouteViewModel(), driverId: "preview-driver") { _ in }
}
