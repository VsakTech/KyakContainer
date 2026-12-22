//
//  KyakWindows.swift
//  KyakContainer
//
//  Floating Runner windows, so several programs can run while you use the app.
//

import SwiftUI

struct RunnerWindow: Identifiable {
    let id = UUID()
    let title: String
    let html: String
    var minimized = false
    var z = 0
}

@MainActor
final class RunnerWindows: ObservableObject {
    static let shared = RunnerWindows()
    @Published var windows: [RunnerWindow] = []
    private var topZ = 0

    func open(_ slot: RunnerSlot) {
        topZ += 1
        windows.append(RunnerWindow(title: slot.name, html: slot.language.page(for: slot.code), z: topZ))
    }

    func focus(_ id: UUID) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        windows[index].minimized = false
        if windows[index].z != topZ {
            topZ += 1
            windows[index].z = topZ
        }
    }

    func minimize(_ id: UUID) {
        if let index = windows.firstIndex(where: { $0.id == id }) {
            windows[index].minimized = true
        }
    }

    func close(_ id: UUID) {
        windows.removeAll { $0.id == id }
    }
}

struct RunnerWindowsLayer: View {
    @ObservedObject private var store = RunnerWindows.shared

    var body: some View {
        GeometryReader { screen in
            ZStack(alignment: .topLeading) {
                ForEach(Array(store.windows.enumerated()), id: \.element.id) { index, window in
                    FloatingWindow(window: window, screen: screen.size, cascade: CGFloat(index % 5) * 24)
                        // Minimised windows stay in the tree so their program keeps its state.
                        .opacity(window.minimized ? 0 : 1)
                        .allowsHitTesting(!window.minimized)
                        .accessibilityHidden(window.minimized)
                        .zIndex(Double(window.z))
                }
            }
            .frame(width: screen.size.width, height: screen.size.height, alignment: .topLeading)
            .overlay(alignment: .bottom) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(store.windows.filter(\.minimized)) { window in
                            Button(window.title.isEmpty ? "Runner" : window.title, systemImage: "macwindow") {
                                store.focus(window.id)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(.horizontal)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 70)
            }
        }
    }
}

private struct FloatingWindow: View {
    let window: RunnerWindow
    let screen: CGSize
    let cascade: CGFloat

    @State private var origin: CGPoint?
    @State private var size = CGSize(width: 280, height: 360)
    @State private var maximized = false
    @GestureState private var drag = CGSize.zero
    @GestureState private var stretch = CGSize.zero

    var body: some View {
        let base = origin ?? CGPoint(x: 24 + cascade, y: 60 + cascade)
        let width = maximized ? screen.width : min(max(size.width + stretch.width, 180), screen.width)
        let height = maximized ? screen.height : min(max(size.height + stretch.height, 160), screen.height)
        // Keep the title bar reachable.
        let x = maximized ? 0 : min(max(base.x + drag.width, 60 - width), screen.width - 60)
        let y = maximized ? 0 : min(max(base.y + drag.height, 0), screen.height - 44)

        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text(window.title)
                    .font(.footnote.bold())
                    .lineLimit(1)
                Spacer(minLength: 0)
                button("minus", "Minimise") { RunnerWindows.shared.minimize(window.id) }
                button(maximized ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right", "Full size") { maximized.toggle() }
                button("xmark", "Close") { RunnerWindows.shared.close(window.id) }
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .background(.regularMaterial)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(coordinateSpace: .global)
                    .updating($drag) { value, state, _ in state = value.translation }
                    .onChanged { _ in RunnerWindows.shared.focus(window.id) }
                    .onEnded { origin = CGPoint(x: base.x + $0.translation.width, y: base.y + $0.translation.height) }
            )

            RunnerWebView(html: window.html)
        }
        .frame(width: width, height: height)
        .background(Color(UIColor.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: maximized ? 0 : 14, style: .continuous))
        .shadow(radius: 10)
        .overlay(alignment: .bottomTrailing) {
            if !maximized {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.caption)
                    .padding(8)
                    .background(.regularMaterial, in: Circle())
                    .gesture(
                        DragGesture(coordinateSpace: .global)
                            .updating($stretch) { value, state, _ in state = value.translation }
                            .onEnded { value in size = CGSize(width: max(size.width + value.translation.width, 180), height: max(size.height + value.translation.height, 160)) }
                    )
                    .accessibilityLabel("Resize")
            }
        }
        .offset(x: x, y: y)
    }

    private func button(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.footnote.bold())
                .frame(width: 24, height: 36)
        }
        .accessibilityLabel(label.loc)
    }
}
