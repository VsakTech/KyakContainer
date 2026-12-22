//
//  KyakRainbow.swift
//  KyakContainer
//
//  Moving rainbow edges. Plain SwiftUI gradients: Metal shaders need iOS 17, the app runs on 15.
//

import SwiftUI

extension View {
    func kyakLowPower(_ value: Binding<Bool>) -> some View {
        onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main)) { _ in
            value.wrappedValue = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    func kyakRainbow(cornerRadius: Double) -> some View {
        overlay(KyakRainbow(cornerRadius: cornerRadius))
    }
}

struct KyakRainbow: View {
    let cornerRadius: Double

    @AppStorage(KyakKey.rainbow, store: LCUtils.appGroupUserDefault) private var enabled = false
    @AppStorage(KyakKey.rainbowSpeed, store: LCUtils.appGroupUserDefault) private var speed = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    // First and last colour match, so the loop has no seam.
    private let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple, .red]

    var body: some View {
        // ZStack, not Group: it keeps listening while nothing is drawn.
        ZStack {
            if enabled {
                // Still rainbow instead of a moving one under Reduce Motion or Low Power Mode.
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || lowPower)) { timeline in
                    let turn = (timeline.date.timeIntervalSinceReferenceDate * speed * 60).truncatingRemainder(dividingBy: 360)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(AngularGradient(colors: colors, center: .center, angle: .degrees(turn)), lineWidth: 2)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .kyakLowPower($lowPower)
    }
}
