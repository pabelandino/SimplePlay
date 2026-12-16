//
//  WorkspaceView.swift
//  LvoqPlayback
//

import SwiftUI

struct WorkspaceView: View {
    @Bindable var viewModel: WorkspaceViewModel
    @Bindable private var language = AppLanguageStore.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var appTourAnchors: [AppTourAnchorID: CGRect] = [:]

    var body: some View {
        let _ = language.revision
        ZStack {
            Group {
#if os(iOS)
                if DAWTheme.isPhone {
                    iPhoneWorkspaceView(viewModel: viewModel)
                } else {
                    StandardWorkspaceView(viewModel: viewModel)
                }
#else
                StandardWorkspaceView(viewModel: viewModel)
#endif
            }

            if viewModel.isAppTourPresented {
                AppTourOverlay(anchors: appTourAnchors, onFinish: viewModel.completeAppTour)
                    .zIndex(40)
            }
        }
        .coordinateSpace(name: "appTour")
        .onPreferenceChange(AppTourAnchorKey.self) { appTourAnchors = $0 }
        .modifier(WorkspacePresentationModifier(viewModel: viewModel))
        .modifier(WorkspaceLifecycleModifier(viewModel: viewModel, scenePhase: scenePhase))
    }
}

private struct WorkspaceLifecycleModifier: ViewModifier {
    let viewModel: WorkspaceViewModel
    let scenePhase: ScenePhase

    func body(content: Content) -> some View {
        content
            .onAppear {
                viewModel.setApplicationSceneActive(true)
                if !AppTourStore.hasCompleted {
                    AppTourStore.markCompleted()
                    viewModel.isAppTourPresented = true
                }
            }
            .onChange(of: scenePhase) { _, phase in
                viewModel.setApplicationSceneActive(phase == .active)
            }
            .onChange(of: viewModel.showMixerPanel) { _, _ in
                viewModel.syncMeterMonitoring()
            }
    }
}

#Preview {
    WorkspaceView(viewModel: WorkspaceViewModel())
        .frame(width: 1280, height: 800)
}
