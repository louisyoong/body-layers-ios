import SwiftUI

enum AppTab: Hashable {
    case human, animal, profile
}

/// Root: a tab bar with the human atlas, the animal atlas and the profile. On iOS 26+ the
/// system draws it as a floating Liquid Glass bar (a top bar on iPad), and the 3D scenes
/// extend underneath it. Both atlas view models live here so their loaded geometry
/// survives switching tabs.
struct ContentView: View {
    @StateObject private var humanViewModel = AnatomyViewModel()
    @StateObject private var animalViewModel = AnimalAtlasViewModel()
    @State private var selectedTab: AppTab = .human
    @State private var showSplash = true

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                HumanAtlasView(viewModel: humanViewModel)
                    .tabItem { Label("Human", systemImage: "figure.stand") }
                    .tag(AppTab.human)

                AnimalAtlasView(viewModel: animalViewModel)
                    // SF Symbols has no whale, so this is a template vector in the asset
                    // catalog; the tab bar tints it like the system icons.
                    .tabItem { Label("Animal", image: "WhaleTab") }
                    .tag(AppTab.animal)

                ProfileView()
                    .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                    .tag(AppTab.profile)
            }
            .tint(.cyan)

            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeInOut(duration: 0.4)) { showSplash = false }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AccountStore())
}
