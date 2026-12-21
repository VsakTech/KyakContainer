//
//  LCAccentColor.swift
//  LiveContainerSwiftUI
//

import SwiftUI

// User-chosen app tint, stored as "RRGGBB" in the shared defaults. Empty means the AccentColor asset.
enum LCAccentColor {
    static let key = "LCAccentColorHex"

    static func color(from hex: String) -> Color? {
        guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
        return Color(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    static func hex(from color: Color) -> String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ c: CGFloat) -> Int { Int((min(max(c, 0), 1) * 255).rounded()) }
        return String(format: "%02X%02X%02X", byte(r), byte(g), byte(b))
    }

    static var uiColor: UIColor? {
        color(from: LCUtils.appGroupUserDefault.string(forKey: key) ?? "").map { UIColor($0) }
    }

    static func binding(for storage: Binding<String>) -> Binding<Color> {
        Binding(
            get: { Self.color(from: storage.wrappedValue) ?? .accentColor },
            set: { storage.wrappedValue = Self.hex(from: $0) }
        )
    }
}
