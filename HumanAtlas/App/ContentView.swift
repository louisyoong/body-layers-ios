import SwiftUI

enum AppTab: Hashable {
    case all, profile
}

/// Root: a tab bar with every atlas ("All") and the profile. On iOS 26+ the system draws
/// it as a floating Liquid Glass bar (a top bar on iPad), and the 3D scenes extend
/// underneath it. The "All" tab shows the atlas honeycomb; tapping a bubble zooms into
/// that atlas, and its top-bar honeycomb button zooms back out. Every atlas view model
/// lives here so its loaded geometry survives switching atlases and tabs.
struct ContentView: View {
    @StateObject private var humanViewModel = AnatomyViewModel()
    @StateObject private var whaleViewModel = AnimalAtlasViewModel(kind: .whales)
    @StateObject private var birdViewModel = AnimalAtlasViewModel(kind: .birds)
    @State private var selectedTab: AppTab = .all
    @State private var openAtlas: AtlasDestination?
    @State private var showSplash = true

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                allAtlases
                    .tabItem { Label("All", systemImage: "circle.hexagongrid.fill") }
                    .tag(AppTab.all)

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

    /// The honeycomb, with the open atlas (if any) zoomed in on top of it.
    private var allAtlases: some View {
        ZStack {
            AtlasHomeView { destination in
                withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { openAtlas = destination }
            }
            // Like the watch, the honeycomb grows and fades as an atlas zooms in.
            .scaleEffect(openAtlas == nil ? 1 : 1.3)
            .opacity(openAtlas == nil ? 1 : 0)
            .allowsHitTesting(openAtlas == nil)
            .accessibilityHidden(openAtlas != nil)

            if let openAtlas {
                atlas(openAtlas)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
                    .zIndex(1)
            }
        }
    }

    @ViewBuilder
    private func atlas(_ destination: AtlasDestination) -> some View {
        switch destination {
        case .human:
            HumanAtlasView(viewModel: humanViewModel, onClose: closeAtlas)
        case .whales:
            AnimalAtlasView(viewModel: whaleViewModel, onClose: closeAtlas)
        case .birds:
            AnimalAtlasView(viewModel: birdViewModel, onClose: closeAtlas)
        }
    }

    private func closeAtlas() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.88)) { openAtlas = nil }
    }
}

#Preview {
    ContentView()
        .environmentObject(AccountStore())
}
