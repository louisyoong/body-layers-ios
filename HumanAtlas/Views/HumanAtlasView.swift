import SwiftUI

struct HumanAtlasView: View {
    @ObservedObject var viewModel: AnatomyViewModel
    /// Returns to the atlas honeycomb.
    var onClose: (() -> Void)?
    @State private var showLayers = false
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    var body: some View {
        ZStack {
            FoldAwareAtlasLayout { framingInsets in
                AnatomySceneView(viewModel: viewModel, framingInsets: framingInsets)
            } header: {
                topBar
                CategoryStripView(viewModel: viewModel)
                    .padding(.top, 8)
            } detail: {
                if let detail = viewModel.selectedDetail {
                    DetailCardView(viewModel: viewModel, detail: detail)
                }
            } controls: {
                ViewControlsBar(viewModel: viewModel)
            }

            if !viewModel.isLoaded {
                LoadingOverlayView(viewModel: viewModel)
                    // Loading carries on in the background, so let people leave meanwhile.
                    .overlay(alignment: .topLeading) {
                        if let onClose {
                            AllAtlasesButton(action: onClose)
                                .foregroundStyle(theme.primaryText)
                                .padding(.horizontal, 16)
                                .padding(.top, 8)
                        }
                    }
            }
        }
        .sheet(isPresented: $showLayers) {
            LayersSheetView(viewModel: viewModel)
        }
        .onAppear {
            // Unstructured so leaving mid-load doesn't cancel it; `load()` no-ops if
            // already loading or loaded.
            Task { await viewModel.load() }
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            if let onClose {
                AllAtlasesButton(action: onClose)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("HUMAN ATLAS")
                    .font(.headline.weight(.bold))
                Text("3D ANATOMY EXPLORER")
                    .font(.caption2)
                    .foregroundStyle(theme.secondaryText)
            }
            Spacer()
            Button {
                showLayers = true
            } label: {
                Image(systemName: "square.3.layers.3d")
                    .font(.title3)
            }
            .accessibilityLabel("Body systems")
        }
        .foregroundStyle(theme.primaryText)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

#Preview {
    HumanAtlasView(viewModel: AnatomyViewModel())
}
