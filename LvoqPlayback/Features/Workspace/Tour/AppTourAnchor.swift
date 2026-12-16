//
//  AppTourAnchor.swift
//  LvoqPlayback
//

import SwiftUI

struct AppTourAnchorKey: PreferenceKey {
    static var defaultValue: [AppTourAnchorID: CGRect] = [:]

    static func reduce(
        value: inout [AppTourAnchorID: CGRect],
        nextValue: () -> [AppTourAnchorID: CGRect]
    ) {
        value.merge(nextValue(), uniquingKeysWith: { _, next in next })
    }
}

extension View {
    /// Reports this view’s frame for a coach-mark arrow. The ancestor must name the `appTour` space.
    func appTourAnchor(_ id: AppTourAnchorID) -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(
                    key: AppTourAnchorKey.self,
                    value: [id: proxy.frame(in: .named("appTour"))]
                )
            }
        }
    }
}
