
import SwiftUI

struct RootView: View {
    @StateObject private var authManager = AuthManager()

    var body: some View {
        Group {
            if authManager.isLoading {
                ZStack {
                    Color(red: 0.035, green: 0.055, blue: 0.12)
                        .ignoresSafeArea()

                    ProgressView("Loading FINORA...")
                        .tint(.cyan)
                        .foregroundStyle(.white)
                }
            } else if authManager.isAuthenticated {
                VStack(spacing: 0) {
                    HStack {
                        Text("FINORA")
                            .font(.headline.bold())
                            .foregroundStyle(.cyan)

                        Spacer()

                        Button("Logout") {
                            Task {
                                await authManager.signOut()
                            }
                        }
                        .foregroundStyle(.red)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                    .background(Color(red: 0.035, green: 0.055, blue: 0.12))

                    ContentView()
                }
            } else {
                AuthView(authManager: authManager)
            }
        }
        .preferredColorScheme(.dark)
    }
}
