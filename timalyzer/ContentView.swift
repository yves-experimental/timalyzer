import FamilyControls
import SwiftUI

struct ContentView: View {
    @ObservedObject private var authorization = AuthorizationCenter.shared

    var body: some View {
        switch authorization.authorizationStatus {
        case .approved:
            UsageScreen()
        case .denied:
            AuthorizationScreen(wasDenied: true)
        default:
            AuthorizationScreen(wasDenied: false)
        }
    }
}

private struct AuthorizationScreen: View {
    let wasDenied: Bool

    @Environment(\.openURL) private var openURL
    @State private var errorMessage: String?

    var body: some View {
        ContentUnavailableView {
            Label("Bildschirmzeit freigeben", systemImage: "hourglass")
        } description: {
            Text("Timalyzer zeigt deine Bildschirmzeit nur für die Kategorien, die du auswählst. Die Daten bleiben auf deinem Gerät.")
            if wasDenied {
                Text("Der Zugriff wurde abgelehnt. Du kannst ihn in den Einstellungen unter „Bildschirmzeit“ wieder erlauben.")
            }
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }
        } actions: {
            Button("Zugriff erlauben") {
                Task { await requestAccess() }
            }
            .buttonStyle(.borderedProminent)

            if wasDenied, let settings = URL(string: UIApplication.openSettingsURLString) {
                Button("Einstellungen öffnen") { openURL(settings) }
            }
        }
    }

    private func requestAccess() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
}
