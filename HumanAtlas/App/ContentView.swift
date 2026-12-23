import SwiftUI

enum AppTab: Hashable {
    case all, profile
}

/// Root: a tab bar with every atlas ("Discover") and the profile. On iOS 26+ the system draws
/// it as a floating Liquid Glass bar (a top bar on iPad), and the 3D scenes extend
/// underneath it. The "Discover" tab shows the atlas honeycomb; tapping a bubble zooms
/// into that atlas and hides the tab bar, and its top-bar back button zooms back out. Every atlas view model
/// lives here so its loaded geometry survives switching atlases and tabs.
struct ContentView: View {
    @StateObject private var humanViewModel = AnatomyViewModel()
    @StateObject private var whaleViewModel = AnimalAtlasViewModel(kind: .whales)
    @StateObject private var birdViewModel = AnimalAtlasViewModel(kind: .birds)
    @StateObject private var dogViewModel = AnimalAtlasViewModel(kind: .dogs)
    @StateObject private var catViewModel = AnimalAtlasViewModel(kind: .cats)
    @StateObject private var horseViewModel = AnimalAtlasViewModel(kind: .horses)
    @State private var selectedTab: AppTab = .all
    @State private var openAtlas: AtlasDestination? = ContentView.launchAtlas
    @State private var showSplash = true

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                allAtlases
                    // Inside an atlas the model gets the whole screen; the back button
                    // in its top bar returns to the honeycomb and brings the bar back.
                    .toolbar(openAtlas == nil ? .visible : .hidden, for: .tabBar)
                    .tabItem { Label("Discover", systemImage: "circle.hexagongrid.fill") }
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

    /// Debug builds only: launch with OPEN_ATLAS=<name> (human, whales, birds, dogs,
    /// cats, horses) to open straight on that atlas, for screenshots.
    private static var launchAtlas: AtlasDestination? {
        #if DEBUG
        let all: [String: AtlasDestination] = ["human": .human, "whales": .whales, "birds": .birds,
                                               "dogs": .dogs, "cats": .cats, "horses": .horses]
        if let name = ProcessInfo.processInfo.environment["OPEN_ATLAS"] { return all[name] }
        #endif
        return nil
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
        case .dogs:
            AnimalAtlasView(viewModel: dogViewModel, onClose: closeAtlas)
        case .cats:
            AnimalAtlasView(viewModel: catViewModel, onClose: closeAtlas)
        case .horses:
            AnimalAtlasView(viewModel: horseViewModel, onClose: closeAtlas)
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
