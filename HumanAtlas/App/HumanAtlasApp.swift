import SwiftUI

@main
struct HumanAtlasApp: App {
    @AppStorage("appearanceMode") private var appearanceModeRaw: String = AppearanceMode.dark.rawValue
    @StateObject private var account = AccountStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(account)
                .preferredColorScheme((AppearanceMode(rawValue: appearanceModeRaw) ?? .dark).colorScheme)
        }
    }
}
