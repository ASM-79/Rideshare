import SwiftUI

/// Shown once after account creation. Sets role on the User record then routes to the right map.
struct RoleSelectionView: View {
    let coordinator: AppCoordinator
    let email: String
    let password: String
    let name: String

    @State private var vm = AuthViewModel()
    @State private var selectedRole: UserRole?

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 8) {
                Text("I want to…")
                    .font(.title.bold())
            }

            HStack(spacing: 20) {
                RoleCard(
                    icon: "figure.wave",
                    title: "Ride",
                    subtitle: "Request rides as a passenger",
                    isSelected: selectedRole == .rider
                ) { selectedRole = .rider }

                RoleCard(
                    icon: "steeringwheel",
                    title: "Drive",
                    subtitle: "Earn money as a driver",
                    isSelected: selectedRole == .driver
                ) { selectedRole = .driver }
            }
            .padding(.horizontal)

            if let error = vm.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            Button {
                guard let role = selectedRole else { return }
                Task {
                    // Re-use credentials stored in vm from sign-up flow
                    vm.email = email
                    vm.password = password
                    vm.name = name
                    if let user = await vm.createUserRecord(role: role) {
                        coordinator.didSignIn(user: user)
                    }
                }
            } label: {
                Group {
                    if vm.isLoading { ProgressView().tint(.white) }
                    else { Text("Continue") }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(selectedRole == nil ? Color.gray : Color.blue)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .disabled(selectedRole == nil || vm.isLoading)
            .padding(.horizontal)

            Spacer()
        }
        .padding(.top, 48)
        .navigationBarBackButtonHidden(true)
        .navigationTitle("")
    }
}

// MARK: - Role Card

private struct RoleCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundStyle(isSelected ? .white : .blue)
                Text(title)
                    .font(.title3.bold())
                    .foregroundStyle(isSelected ? .white : .primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(isSelected ? Color.blue : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        RoleSelectionView(
            coordinator: AppCoordinator(),
            email: "preview@rideshare.com",
            password: "preview",
            name: "Alex Smith"
        )
    }
}
