import SwiftUI

// ContentView is no longer the entry point.
// Entry: RideShareApp.swift → RootView → AppCoordinator
// This file is kept to avoid breaking the Xcode target reference.
struct ContentView: View {
    var body: some View {
        RootView()
    }
}
