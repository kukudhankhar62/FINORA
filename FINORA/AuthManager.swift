
import SwiftUI
import Combine
import Supabase

@MainActor
class AuthManager: ObservableObject {

    @Published var isAuthenticated = false
    @Published var isLoading = true
    @Published var errorMessage: String?

    init() {
        Task {
            await checkSession()
            await listenForAuthChanges()
        }
    }

    // MARK: - Check Existing Session

    func checkSession() async {
        do {
            let _ = try await supabase.auth.session
            isAuthenticated = true
        } catch {
            isAuthenticated = false
        }

        isLoading = false
    }

    // MARK: - Listen For Authentication Changes

    func listenForAuthChanges() async {
        for await (_, session) in supabase.auth.authStateChanges {
            isAuthenticated = session != nil
        }
    }

    // MARK: - Sign Up

    func signUp(email: String, password: String) async {
        errorMessage = nil

        do {
            try await supabase.auth.signUp(
                email: email,
                password: password,
                redirectTo: URL(string: "finora://login-callback")
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async {
        errorMessage = nil

        do {
            try await supabase.auth.signIn(
                email: email,
                password: password
            )

            isAuthenticated = true

        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Sign Out

    func signOut() async {
        errorMessage = nil

        do {
            try await supabase.auth.signOut()
            isAuthenticated = false

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
