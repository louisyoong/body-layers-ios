import SwiftUI

struct AnimalAtlasView: View {
    @ObservedObject var viewModel: AnimalAtlasViewModel
    /// Returns to the atlas honeycomb.
    var onClose: (() -> Void)?
    @State private var showLayers = false
    @State private var showSpeciesInfo = false
    @Environment(\.colorScheme) private var colorScheme

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    var body: some View {
        ZStack {
            FoldAwareAtlasLayout { framingInsets in
                AnatomySceneView(viewModel: viewModel, framingInsets: framingInsets)
            } header: {
                topBar
                if viewModel.species.count > 1 {
                    speciesStrip
                        .padding(.top, 8)
                }

                if viewModel.isBuilding {
                    ProgressView()
                        .tint(.cyan)
                        .padding(.top, 24)
                }
            } detail: {
                if let detail = viewModel.selectedDetail {
                    DetailCardView(viewModel: viewModel, detail: detail)
                }
            } controls: {
                ViewControlsBar(viewModel: viewModel)
            }
        }
        .sheet(isPresented: $showLayers) {
            AnimalLayersSheetView(viewModel: viewModel)
        }
        .sheet(isPresented: $showSpeciesInfo) {
            SpeciesInfoView(species: viewModel.currentSpecies)
        }
        .onAppear {
            viewModel.loadIfNeeded()
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            if let onClose {
                AllAtlasesButton(action: onClose)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.kind.title)
                    .font(.headline.weight(.bold))
                Text("\(viewModel.kind.group) · \(viewModel.currentSpecies.latin.uppercased())")
                    .font(.caption2)
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(1)
            }
            Spacer()
            Button {
                viewModel.toggleSeeThrough()
            } label: {
                Image(systemName: viewModel.seeThrough ? "cube.transparent.fill" : "cube.transparent")
                    .font(.title3)
            }
            .accessibilityLabel(viewModel.seeThrough ? "Show solid body" : "See through body")
            Button {
                showSpeciesInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.title3)
            }
            .accessibilityLabel("Species field notes")
            Button {
                showLayers = true
            } label: {
                Image(systemName: "square.3.layers.3d")
                    .font(.title3)
            }
            .accessibilityLabel("Body parts")
        }
        .foregroundStyle(theme.primaryText)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var speciesStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(viewModel.species.enumerated()), id: \.element.id) { index, species in
                        let isCurrent = index == viewModel.currentSpeciesIndex
                        Button {
                            viewModel.selectSpecies(index)
                            withAnimation { proxy.scrollTo(species.id, anchor: .center) }
                        } label: {
                            HStack(spacing: 6) {
                                Text(String(format: "%02d", index + 1))
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                Text(species.name)
                                    .font(.subheadline.weight(.semibold))
                                Text(species.type)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(isCurrent ? Color.cyan.opacity(0.25) : theme.panelFill))
                            .overlay(Capsule().stroke(isCurrent ? Color.cyan : .clear, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(theme.primaryText)
                        .id(species.id)
                    }
                }
                .padding(.horizontal, 16)
            }
            // Keep chips out from under the Dynamic Island / iPhone Duo's status column.
            .clipped()
            .onAppear {
                proxy.scrollTo(viewModel.currentSpecies.id, anchor: .center)
            }
        }
    }
}
