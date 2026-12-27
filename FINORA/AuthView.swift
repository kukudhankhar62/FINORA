
import SwiftUI

struct AuthView: View {
    @ObservedObject var authManager: AuthManager

    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var isWorking = false
    @State private var successMessage = ""

    private let cyan = Color(red: 0.15, green: 0.85, blue: 0.95)

    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.055, blue: 0.12)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "wallet.pass.fill")
                    .font(.system(size: 55))
                    .foregroundStyle(cyan)

                Text("FINORA")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(cyan)

                Text(isSignUp ? "Create your account" : "Welcome back")
                    .font(.title3.bold())
                    .foregroundStyle(.white)

                VStack(spacing: 16) {
                    TextField("Email address", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding()
                        .background(Color.white.opacity(0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)

                    SecureField("Password (minimum 6 characters)", text: $password)
                        .padding()
                        .background(Color.white.opacity(0.09))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }

                if let error = authManager.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !successMessage.isEmpty {
                    Text(successMessage)
                        .font(.caption)
                        .foregroundStyle(.green)
                }

                Button {
                    Task {
                        isWorking = true
                        successMessage = ""

                        if isSignUp {
                            await authManager.signUp(
                                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                password: password
                            )

                            if authManager.errorMessage == nil {
                                successMessage = "Account request submitted. Check your email if confirmation is required."
                            }
                        } else {
                            await authManager.signIn(
                                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                                password: password
                            )
                        }

                        isWorking = false
                    }
                } label: {
                    HStack {
                        if isWorking {
                            ProgressView()
                                .tint(.black)
                        } else {
                            Text(isSignUp ? "Create Account" : "Login")
                                .fontWeight(.bold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(cyan)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(
                    isWorking ||
                    email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                    password.count < 6
                )

                Button {
                    isSignUp.toggle()
                    successMessage = ""
                    authManager.errorMessage = nil
                } label: {
                    Text(isSignUp
                         ? "Already have an account? Login"
                         : "New to FINORA? Create Account")
                        .font(.subheadline)
                        .foregroundStyle(cyan)
                }

                Spacer()
            }
            .padding(25)
        }
        .preferredColorScheme(.dark)
    }
}
