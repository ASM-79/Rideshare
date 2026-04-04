import SwiftUI

struct SignUpView: View {
    let coordinator: AppCoordinator

    @State private var vm = AuthViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Text("Create Account")
                .font(.title.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 14) {
                TextField("Full Name", text: $vm.name)
                    .textContentType(.name)
                    .textFieldStyle(.roundedBorder)

                TextField("Email", text: $vm.email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .textFieldStyle(.roundedBorder)

                SecureField("Password (min 8 characters)", text: $vm.password)
                    .textContentType(.newPassword)
                    .textFieldStyle(.roundedBorder)

                SecureField("Confirm Password", text: $vm.confirmPassword)
                    .textContentType(.newPassword)
                    .textFieldStyle(.roundedBorder)
            }

            if let error = vm.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .multilineTextAlignment(.center)
            }

            if vm.needsConfirmation {
                confirmationSection
            } else {
                signUpButton
            }

            Spacer()
        }
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Confirmation code entry

    private var confirmationSection: some View {
        VStack(spacing: 16) {
            Text("Check your email for a confirmation code.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            TextField("Confirmation Code", text: $vm.confirmationCode)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)

            Button {
                Task {
                    let confirmed = await vm.confirmSignUp()
                    if confirmed {
                        coordinator.needsRoleSelection(
                            email: vm.email,
                            password: vm.password,
                            name: vm.name
                        )
                    }
                }
            } label: {
                confirmButtonLabel("Verify & Continue")
            }
            .disabled(vm.isLoading)
        }
    }

    private var signUpButton: some View {
        Button {
            Task {
                let done = await vm.signUp()
                if done {
                    // Auto-confirmed: go straight to role selection
                    coordinator.needsRoleSelection(
                        email: vm.email,
                        password: vm.password,
                        name: vm.name
                    )
                }
                // If needsConfirmation becomes true, the view shows the code field automatically
            }
        } label: {
            confirmButtonLabel("Sign Up")
        }
        .disabled(vm.isLoading)
    }

    private func confirmButtonLabel(_ title: String) -> some View {
        Group {
            if vm.isLoading { ProgressView().tint(.white) }
            else { Text(title) }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.blue)
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        SignUpView(coordinator: AppCoordinator())
    }
}
