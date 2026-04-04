import SwiftUI

struct LoginView: View {
    let coordinator: AppCoordinator

    @State private var vm = AuthViewModel()
    @State private var showSignUp = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                header

                VStack(spacing: 16) {
                    TextField("Email", text: $vm.email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .textFieldStyle(.roundedBorder)

                    SecureField("Password", text: $vm.password)
                        .textContentType(.password)
                        .textFieldStyle(.roundedBorder)
                }

                if let error = vm.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }

                Button {
                    Task {
                        if let user = await vm.signIn() {
                            coordinator.didSignIn(user: user)
                        }
                    }
                } label: {
                    Group {
                        if vm.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Sign In")
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.blue)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(vm.isLoading)

                Button("Don't have an account? Sign Up") {
                    showSignUp = true
                }
                .font(.subheadline)

                Spacer()
            }
            .padding(.horizontal, 28)
            .padding(.top, 40)
            .navigationTitle("")
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showSignUp) {
                SignUpView(coordinator: coordinator)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "car.fill")
                .font(.system(size: 52))
                .foregroundStyle(.blue)
            Text("RideShare")
                .font(.title.bold())
            Text("Sign in to continue")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
