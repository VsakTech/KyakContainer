//
//  KyakWeather.swift
//  KyakContainer
//
//  Decorative rain, snow and thunder drawn over the app. Not a forecast.
//

import SwiftUI

enum KyakWeather: String {
    case none, rain, snow, thunder
}

struct KyakWeatherLayer: View {
    @AppStorage(KyakKey.weather, store: LCUtils.appGroupUserDefault) private var weather = KyakWeather.none
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    var body: some View {
        // ZStack, not Group: it keeps listening while nothing is drawn.
        ZStack {
            layer
        }
        .kyakLowPower($lowPower)
    }

    @ViewBuilder private var layer: some View {
        if weather != .none && !reduceMotion && !lowPower {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    draw(context, size, timeline.date.timeIntervalSinceReferenceDate)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    // Each particle's position comes from its index and the time, so nothing needs storing.
    private func draw(_ context: GraphicsContext, _ size: CGSize, _ time: Double) {
        let snow = weather == .snow
        let tint = colorScheme == .dark ? Color.white : Color(red: 0.3, green: 0.45, blue: 0.65)
        let span = size.height + 40
        for i in 0..<(snow ? 90 : 120) {
            let seed = Double(i)
            let spread = (seed * 0.618034).truncatingRemainder(dividingBy: 1)
            let speed = snow ? 30 + Double(i % 7) * 8 : 500 + Double(i % 7) * 60
            let y = (seed * 97 + time * speed).truncatingRemainder(dividingBy: span) - 20
            var x = spread * size.width
            if snow {
                x += sin(time + seed) * 14
                let radius = 1.5 + Double(i % 3)
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(tint.opacity(0.5)))
            } else {
                var drop = Path()
                drop.move(to: CGPoint(x: x, y: y))
                drop.addLine(to: CGPoint(x: x - 3, y: y + 16))
                context.stroke(drop, with: .color(tint.opacity(0.3)), lineWidth: 1)
            }
        }
        // One soft flash and a bolt every 7 seconds; kept faint and rare on purpose.
        let phase = time.truncatingRemainder(dividingBy: 7)
        if weather == .thunder && phase < 0.35 {
            let strength = 1 - phase / 0.35
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.12 * strength)))
            var x = size.width * (0.2 + 0.6 * (floor(time / 7) * 0.618034).truncatingRemainder(dividingBy: 1))
            var bolt = Path()
            bolt.move(to: CGPoint(x: x, y: 0))
            for step in 1...8 {
                x += step.isMultiple(of: 2) ? 22 : -16
                bolt.addLine(to: CGPoint(x: x, y: Double(step) * size.height / 18))
            }
            context.stroke(bolt, with: .color(.yellow.opacity(0.8 * strength)), lineWidth: 2.5)
        }
    }
}
