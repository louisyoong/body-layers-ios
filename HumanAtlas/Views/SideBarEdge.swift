import SwiftUI
import UIKit

extension View {
    /// Reports the edge where iPhone Duo puts its vertical bar (the side column with the
    /// status icons and the tab bar), or `nil` where the system never uses one: every
    /// other device, and iOS versions before 27.1.
    func onSideBarEdgeChange(_ action: @escaping (HorizontalEdge?) -> Void) -> some View {
        background(SideBarEdgeReader(action: action).allowsHitTesting(false).accessibilityHidden(true))
    }
}

/// SwiftUI has no environment value for this as of iOS 27.1, so read the UIKit trait.
private struct SideBarEdgeReader: UIViewRepresentable {
    let action: (HorizontalEdge?) -> Void

    func makeUIView(context: Context) -> ReaderView { ReaderView() }
    func updateUIView(_ view: ReaderView, context: Context) { view.action = action }

    final class ReaderView: UIView {
        var action: ((HorizontalEdge?) -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            if #available(iOS 27.1, *) {
                registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (view: ReaderView, _) in
                    view.report()
                }
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { report() }
        }

        private func report() {
            var edge: HorizontalEdge?
            if #available(iOS 27.1, *) {
                switch traitCollection.verticalBarEdge {
                case .leading: edge = .leading
                case .trailing: edge = .trailing
                default: break
                }
            }
            // Not during SwiftUI's own update pass, which is what adds this view.
            DispatchQueue.main.async { [weak self] in self?.action?(edge) }
        }
    }
}

/// Places a control at the bottom of iPhone Duo's side column, centered under the status
/// icons and clear of the bottom of the screen.
private struct SideColumn<Content: View>: View {
    let edge: HorizontalEdge
    @ViewBuilder var content: Content

    /// From the screen's side to the middle of the column (where the clock is centered).
    private static var centerInset: CGFloat { 48 }
    private static var bottomMargin: CGFloat { 64 }

    var body: some View {
        // Measured from the screen's edges: the system reserves the column as safe area.
        content
            .frame(width: Self.centerInset * 2)
            .padding(.bottom, Self.bottomMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: edge == .trailing ? .bottomTrailing : .bottomLeading)
            .ignoresSafeArea()
    }
}

/// iPhone Duo's tab bar. The system's own one packs the icons tightly and sits low in
/// the corner, with no way to adjust either, so the app hides it and draws this instead.
struct SideBarMenu: View {
    let edge: HorizontalEdge
    @Binding var selection: AppTab

    var body: some View {
        SideColumn(edge: edge) {
            VStack(spacing: 16) {
                item(.all, "Discover", systemImage: "circle.hexagongrid.fill")
                item(.profile, "Profile", systemImage: "person.crop.circle")
            }
            .padding(5)
            .modifier(Glass(shape: Capsule()))
        }
    }

    private func item(_ tab: AppTab, _ title: String, systemImage: String) -> some View {
        let isSelected = selection == tab
        return Button {
            withAnimation(.snappy(duration: 0.25)) { selection = tab }
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 23, weight: .medium))
                .foregroundStyle(isSelected ? AnyShapeStyle(.cyan) : AnyShapeStyle(.primary))
                .frame(width: 48, height: 48)
                .background(Circle().fill(.cyan.opacity(isSelected ? 0.18 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The back button in iPhone Duo's side column, in place of the menu inside an atlas.
struct SideBarBackButton: View {
    let edge: HorizontalEdge
    let action: () -> Void

    var body: some View {
        SideColumn(edge: edge) {
            Button(action: action) {
                Image(systemName: "chevron.backward")
                    .font(.title3.weight(.semibold))
                    .frame(width: 58, height: 58)
                    .contentShape(Circle())
                    .modifier(Glass(shape: Circle()))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to Discover")
        }
    }
}

private struct Glass<S: Shape>: ViewModifier {
    let shape: S

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular.interactive(), in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}
