//
//  LCAppBanner.swift
//  LiveContainerSwiftUI
//
//  Created by s s on 2024/8/21.
//

import Foundation
import SwiftUI
import UIKit

protocol LCAppBannerDelegate {
    func removeApp(app: LCAppModel)
    func installMdm(data: Data)
    func openNavigationView(view: AnyView)
    func promptForGeneratedIconStyle() async -> GeneratedIconStyle?
}

struct LCAppBanner: UIViewControllerRepresentable {
    var delegate: LCAppBannerDelegate

    @ObservedObject var model: LCAppModel

    @AppStorage("dynamicColors", store: LCUtils.appGroupUserDefault) private var dynamicColors = true
    @AppStorage("darkModeIcon", store: LCUtils.appGroupUserDefault) private var darkModeIcon = false
    @AppStorage(LCAccentColor.key, store: LCUtils.appGroupUserDefault) private var accentHex = ""
    @AppStorage(KyakKey.cardCorner, store: LCUtils.appGroupUserDefault) private var cardCorner = 22.0
    @AppStorage(KyakKey.circleIcons, store: LCUtils.appGroupUserDefault) private var circleIcons = false
    @AppStorage(KyakKey.cardStrength, store: LCUtils.appGroupUserDefault) private var cardStrength = 0.5
    @AppStorage(KyakKey.showVersion, store: LCUtils.appGroupUserDefault) private var showVersion = true
    @AppStorage(KyakKey.showFolder, store: LCUtils.appGroupUserDefault) private var showFolder = true
    @AppStorage(KyakKey.appsGrid, store: LCUtils.appGroupUserDefault) private var appsGrid = false
    @AppStorage(KyakKey.appsIconSize, store: LCUtils.appGroupUserDefault) private var iconSize = 60.0
    @AppStorage(KyakKey.appsNames, store: LCUtils.appGroupUserDefault) private var appsNames = true
    private let sharedModel = DataManager.shared.model

    init(appModel: LCAppModel, delegate: LCAppBannerDelegate) {
        _model = ObservedObject(wrappedValue: appModel)
        self.delegate = delegate
    }

    func makeUIViewController(context: Context) -> UIViewController {
        let viewController = LCAppBannerViewController(delegate: delegate, config: LCAppBannerConfiguration(model: model, dynamicColors: dynamicColors, darkModeIcon: darkModeIcon))
        return viewController
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        guard let viewController = uiViewController as? LCAppBannerViewController else {
            return
        }
        _ = (accentHex, cardCorner, circleIcons, cardStrength, showVersion, showFolder, appsGrid, iconSize, appsNames) // re-run this update when these change
        viewController.update(
            model: model,
            dynamicColors: dynamicColors,
            darkModeIcon: darkModeIcon
        )
    }

    @available(iOS 16.0, *)
    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: UIViewController, context: Context) -> CGSize? {
        guard let width = proposal.width else {
            return nil
        }
        return CGSize(width: width, height: appsGrid ? LCAppBannerRootView.tileHeight : LCAppBannerRootView.bannerHeight)
    }
}
