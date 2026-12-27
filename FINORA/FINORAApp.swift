
import SwiftUI
import Supabase

@main
struct FINORAApp: App {

    var body: some Scene {
        WindowGroup {
            RootView()
                .onOpenURL { url in
                    Task {
                        do {
                            try await supabase.auth.session(from: url)
                        } catch {
                            print("Authentication callback error: \(error.localizedDescription)")
                        }
                    }
                }
        }
    }
}
