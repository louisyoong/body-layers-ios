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
    /// Set only on iPhone Duo: the side its tab bar column is on.
    @State private var sideBarEdge: HorizontalEdge?

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                allAtlases
                    // Inside an atlas the model gets the whole screen; the back button
                    // in its top bar returns to the honeycomb and brings the bar back.
                    .toolbar(openAtlas == nil && sideBarEdge == nil ? .visible : .hidden, for: .tabBar)
                    .tabItem { Label("Discover", systemImage: "circle.hexagongrid.fill") }
                    .tag(AppTab.all)

                ProfileView()
                    .toolbar(sideBarEdge == nil ? .visible : .hidden, for: .tabBar)
                    .tabItem { Label("Profile", systemImage: "person.crop.circle") }
                    .tag(AppTab.profile)
            }
            .tint(.cyan)

            // iPhone Duo's menu, in the side column.
            if let sideBarEdge, openAtlas == nil || selectedTab != .all {
                SideBarMenu(edge: sideBarEdge, selection: $selectedTab)
                    .transition(.opacity)
            }

            if showSplash {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .onSideBarEdgeChange { sideBarEdge = $0 }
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
                    // On iPhone Duo the way back sits in the side column, where the tab
                    // bar was, instead of in the atlas's top bar.
                    .overlay {
                        if let sideBarEdge {
                            SideBarBackButton(edge: sideBarEdge) { closeAtlas() }
                        }
                    }
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
                    .zIndex(1)
            }
        }
    }

    /// The atlases' own top-bar back button, left out when the side column has one.
    private var topBarClose: (() -> Void)? {
        guard sideBarEdge == nil else { return nil }
        return { closeAtlas() }
    }

    @ViewBuilder
    private func atlas(_ destination: AtlasDestination) -> some View {
        switch destination {
        case .human:
            HumanAtlasView(viewModel: humanViewModel, onClose: topBarClose)
        case .whales:
            AnimalAtlasView(viewModel: whaleViewModel, onClose: topBarClose)
        case .birds:
            AnimalAtlasView(viewModel: birdViewModel, onClose: topBarClose)
        case .dogs:
            AnimalAtlasView(viewModel: dogViewModel, onClose: topBarClose)
        case .cats:
            AnimalAtlasView(viewModel: catViewModel, onClose: topBarClose)
        case .horses:
            AnimalAtlasView(viewModel: horseViewModel, onClose: topBarClose)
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
