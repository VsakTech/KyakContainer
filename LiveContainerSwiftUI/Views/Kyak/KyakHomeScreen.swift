//
//  KyakHomeScreen.swift
//  KyakContainer
//
//  Puts a Runner slot on the home screen with a web clip profile, the same way apps are added.
//

import PhotosUI
import SwiftUI

struct RunnerHomeScreenSheet: View {
    let slot: RunnerSlot

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var symbol = "terminal.fill"
    @State private var color = Color.blue
    @State private var photo: UIImage?
    @State private var choosingPhoto = false
    @State private var safariURL = URL(string: "about:blank")!
    @State private var safariOpened = false
    @State private var failed = false
    @State private var standalone = true

    private let symbols = ["terminal.fill", "gamecontroller.fill", "star.fill", "bolt.fill", "heart.fill", "globe", "hammer.fill", "music.note"]

    init(slot: RunnerSlot) {
        self.slot = slot
        _name = State(initialValue: slot.name)
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Spacer()
                        Image(uiImage: icon)
                            .resizable()
                            .frame(width: 90, height: 90)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .accessibilityHidden(true)
                        Spacer()
                    }
                    TextField("Name".loc, text: $name)
                }
                Section {
                    Toggle("Run on its own (experimental)".loc, isOn: $standalone)
                } footer: {
                    Text("The icon holds a copy of your code and opens without KyakContainer. Add it again after editing. Saved web data may not work.".loc)
                }
                Section {
                    Picker("Symbol".loc, selection: $symbol) {
                        ForEach(symbols, id: \.self) { Image(systemName: $0).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .disabled(photo != nil)
                    ColorPicker("Background".loc, selection: $color, supportsOpacity: false)
                        .disabled(photo != nil)
                    Button("Choose photo".loc) { choosingPhoto = true }
                    if photo != nil {
                        Button("Remove photo".loc, role: .destructive) { photo = nil }
                    }
                } header: {
                    Text("Icon".loc)
                } footer: {
                    Text("After downloading the profile, open the Settings app and tap Profile Downloaded to install it.".loc)
                }
            }
            .navigationTitle("Add to Home Screen".loc)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("lc.common.cancel".loc) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add".loc) { install() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $choosingPhoto) {
            KyakPhotoPicker { photo = $0 }
        }
        .fullScreenCover(isPresented: $safariOpened) {
            SafariView(url: $safariURL)
        }
        .alert("lc.common.error".loc, isPresented: $failed) {
            Button("lc.common.ok".loc, role: .cancel) {}
        }
    }

    private var icon: UIImage {
        let size = CGSize(width: 180, height: 180)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            if let photo, photo.size.width > 0, photo.size.height > 0 {
                // Fill the square and crop the overflow.
                let scale = max(size.width / photo.size.width, size.height / photo.size.height)
                let fitted = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
                photo.draw(in: CGRect(x: (size.width - fitted.width) / 2, y: (size.height - fitted.height) / 2, width: fitted.width, height: fitted.height))
            } else {
                UIColor(color).setFill()
                context.fill(CGRect(origin: .zero, size: size))
                let config = UIImage.SymbolConfiguration(pointSize: 80, weight: .semibold)
                if let glyph = UIImage(systemName: symbol, withConfiguration: config)?.withTintColor(.white, renderingMode: .alwaysOriginal) {
                    glyph.draw(at: CGPoint(x: (size.width - glyph.size.width) / 2, y: (size.height - glyph.size.height) / 2))
                }
            }
        }
    }

    // The whole page lives inside the link, so no server is needed.
    private var standaloneURL: String {
        var html = slot.language.page(for: slot.code)
        let meta = "<meta charset=\"utf-8\"><meta name=\"apple-mobile-web-app-capable\" content=\"yes\">"
        // After <head> or the doctype when there is one, so the page does not fall into quirks mode.
        let anchor = html.range(of: "<head(\\s[^>]*)?>", options: [.regularExpression, .caseInsensitive])
            ?? html.range(of: "<!doctype[^>]*>", options: [.regularExpression, .caseInsensitive])
        html.insert(contentsOf: meta, at: anchor?.upperBound ?? html.startIndex)
        return "data:text/html;charset=utf-8;base64," + Data(html.utf8).base64EncodedString()
    }

    private func install() {
        let label = name.trimmingCharacters(in: .whitespaces)
        let scheme = UserDefaults.lcAppUrlScheme() ?? "livecontainer"
        // Same identifier per slot, so adding it again replaces the old icon.
        let identifier = "com.VsakTech.KyakContainer.runner.\(slot.id.uuidString)"
        let clip: [String: Any] = [
            "FullScreen": true,
            "Icon": icon.pngData() ?? Data(),
            "IgnoreManifestScope": true,
            "IsRemovable": true,
            "Label": label,
            "PayloadDisplayName": label,
            "PayloadIdentifier": identifier + ".clip",
            "PayloadType": "com.apple.webClip.managed",
            "PayloadUUID": UUID().uuidString,
            "PayloadVersion": 1,
            "URL": standalone ? standaloneURL : "\(scheme)://kyak-run?slot=\(slot.id.uuidString)"
        ]
        let profile: [String: Any] = [
            "PayloadContent": [clip],
            "PayloadDisplayName": label,
            "PayloadIdentifier": identifier,
            "PayloadRemovalDisallowed": false,
            "PayloadType": "Configuration",
            "PayloadUUID": slot.id.uuidString,
            "PayloadVersion": 1
        ]
        guard let data = try? PropertyListSerialization.data(fromPropertyList: profile, format: .xml, options: 0),
              let url = URL(string: "data:application/x-apple-aspen-config;base64,\(data.base64EncodedString())") else {
            failed = true
            return
        }
        safariURL = url
        safariOpened = true
    }
}

private struct KyakPhotoPicker: UIViewControllerRepresentable {
    let picked: (UIImage) -> Void

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let picked: (UIImage) -> Void

        init(_ picked: @escaping (UIImage) -> Void) {
            self.picked = picked
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            results.first?.itemProvider.loadObject(ofClass: UIImage.self) { [picked] object, _ in
                if let image = object as? UIImage {
                    DispatchQueue.main.async { picked(image) }
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(picked) }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: PHPickerViewController, context: Context) {}
}
