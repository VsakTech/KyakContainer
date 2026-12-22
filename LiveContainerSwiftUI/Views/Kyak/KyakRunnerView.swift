//
//  KyakRunnerView.swift
//  KyakContainer
//
//  Write or import small programs, keep them in named slots and run them full screen.
//

import SwiftUI
import UniformTypeIdentifiers
import WebKit

enum RunnerLanguage: String, Codable, CaseIterable {
    case html = "HTML"
    case javascript = "JavaScript"
    case python = "Python"

    var sample: String {
        switch self {
        case .html: "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n<h1 style=\"font-family: system-ui\">Hello from Kyak</h1>\n"
        case .javascript: "console.log('Hello from Kyak')\n"
        case .python: "print('Hello from Kyak')\n"
        }
    }

    init(fileExtension: String) {
        switch fileExtension.lowercased() {
        case "js": self = .javascript
        case "py": self = .python
        default: self = .html
        }
    }

    /// The HTML page that runs `code` in a web view.
    func page(for code: String) -> String {
        if self == .html { return code }
        // JSONEncoder escapes "/", so the code cannot close the script tag early.
        let literal = (try? JSONEncoder().encode(code)).flatMap { String(data: $0, encoding: .utf8) } ?? "\"\""
        let head = """
        <meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>:root{color-scheme:light dark}body{font:14px ui-monospace,Menlo;padding:12px;white-space:pre-wrap;word-wrap:break-word}</style>
        <body><script>
        const out = t => document.body.append(t + "\\n");
        window.onerror = m => out("Error: " + m);
        window.onunhandledrejection = e => out("Error: " + e.reason);
        </script>
        """
        if self == .javascript {
            return head + """
            <script>
            for (const k of ["log", "info", "warn", "error"]) console[k] = (...a) => out(a.map(v => typeof v === "object" ? JSON.stringify(v) : String(v)).join(" "));
            (0, eval)(\(literal));
            </script>
            """
        }
        return head + """
        <script src="https://cdn.jsdelivr.net/npm/pyodide@314.0.8/pyodide.js"></script>
        <script>
        (async () => {
          out("Loading Python (needs internet)...");
          const py = await loadPyodide();
          document.body.lastChild.remove();
          py.setStdout({ batched: out });
          py.setStderr({ batched: out });
          try { await py.runPythonAsync(\(literal)); } catch (e) { out(e.message); }
        })();
        </script>
        """
    }
}

struct RunnerSlot: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var language: RunnerLanguage
    var code: String
}

final class RunnerStore: ObservableObject {
    private static let key = "KyakRunnerSlots"

    // shortcut: all slots live in UserDefaults; move to files if scripts grow to megabytes.
    @Published var slots: [RunnerSlot] {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(slots), forKey: Self.key) }
    }

    init() {
        let data = UserDefaults.standard.data(forKey: Self.key) ?? Data()
        slots = (try? JSONDecoder().decode([RunnerSlot].self, from: data)) ?? []
    }

    func update(_ slot: RunnerSlot) {
        if let index = slots.firstIndex(where: { $0.id == slot.id }) {
            slots[index] = slot
        }
    }
}

struct KyakRunnerView: View {
    @StateObject private var store = RunnerStore()
    @State private var importing = false
    @State private var running: RunnerSlot?
    @State private var homeScreenSlot: RunnerSlot?
    @State private var errorMessage: String?
    @AppStorage(KyakKey.runnerGrid, store: LCUtils.appGroupUserDefault) private var grid = false

    var body: some View {
        NavigationView {
            Group {
                if grid {
                    ScrollView {
                        if store.slots.isEmpty { emptyText.padding() }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                            ForEach(store.slots) { slot in
                                NavigationLink {
                                    RunnerEditor(slot: slot, store: store)
                                } label: {
                                    VStack(spacing: 8) {
                                        Image(systemName: "chevron.left.forwardslash.chevron.right")
                                            .font(.title)
                                        Text(slot.name.isEmpty ? "Untitled".loc : slot.name)
                                            .font(.subheadline.bold())
                                            .lineLimit(1)
                                        Text(slot.language.rawValue)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 110)
                                    .padding(8)
                                    .background(Color(UIColor.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .kyakRainbow(cornerRadius: 16)
                                }
                                .contextMenu { actions(for: slot) }
                            }
                        }
                        .padding()
                    }
                } else {
                    List {
                        if store.slots.isEmpty { emptyText }
                        ForEach(store.slots) { slot in
                            NavigationLink {
                                RunnerEditor(slot: slot, store: store)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(slot.name.isEmpty ? "Untitled".loc : slot.name)
                                        .bold()
                                    Text(slot.language.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .contextMenu { actions(for: slot) }
                            .swipeActions(edge: .leading) {
                                Button("Run".loc, systemImage: "play.fill") { running = slot }
                                    .tint(.green)
                                Button("Window".loc, systemImage: "macwindow") { RunnerWindows.shared.open(slot) }
                                    .tint(.blue)
                            }
                        }
                        .onDelete { store.slots.remove(atOffsets: $0) }
                    }
                }
            }
            .kyakScreen()
            .navigationTitle("Runner")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        ForEach(RunnerLanguage.allCases, id: \.self) { language in
                            Button(String(format: "New %@".loc, language.rawValue)) {
                                store.slots.append(RunnerSlot(name: "Slot \(store.slots.count + 1)", language: language, code: language.sample))
                            }
                        }
                        Button("Import file".loc, systemImage: "square.and.arrow.down") { importing = true }
                    } label: {
                        Label("Add".loc, systemImage: "plus")
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .betterFileImporter(isPresented: $importing, types: [.html, .javaScript, .pythonScript, .plainText], multiple: false, callback: { urls in
            importFile(urls[0])
        }, onDismiss: {
            importing = false
        })
        .sheet(item: $homeScreenSlot) { slot in
            RunnerHomeScreenSheet(slot: slot)
        }
        // A home screen icon was tapped. Also fires on first appearance, so cold launches work.
        .onReceive(DataManager.shared.model.$runnerDeepLink) { id in
            guard let id else { return }
            DispatchQueue.main.async {
                DataManager.shared.model.runnerDeepLink = nil
                running = store.slots.first { $0.id == id }
            }
        }
        .fullScreenCover(item: $running) { slot in
            RunnerScreen(html: slot.language.page(for: slot.code))
        }
        .alert("lc.common.error".loc, isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("lc.common.ok".loc, role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var emptyText: some View {
        Text("No saved slots yet. Tap + to write one or import a file.".loc)
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func actions(for slot: RunnerSlot) -> some View {
        Button("Run".loc, systemImage: "play.fill") { running = slot }
        Button("Run in window".loc, systemImage: "macwindow") { RunnerWindows.shared.open(slot) }
        Menu {
            Button("Add to Home Screen".loc, systemImage: "plus.square") { homeScreenSlot = slot }
        } label: {
            Label("Share…".loc, systemImage: "square.and.arrow.up")
        }
        Button("Delete".loc, systemImage: "trash", role: .destructive) {
            store.slots.removeAll { $0.id == slot.id }
        }
    }

    private func importFile(_ url: URL) {
        do {
            let code = try String(contentsOf: url, encoding: .utf8)
            store.slots.append(RunnerSlot(
                name: url.deletingPathExtension().lastPathComponent,
                language: RunnerLanguage(fileExtension: url.pathExtension),
                code: code
            ))
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct RunnerEditor: View {
    @State var slot: RunnerSlot
    let store: RunnerStore
    @State private var running = false
    @AppStorage(KyakKey.codeSize, store: LCUtils.appGroupUserDefault) private var codeSize = 14

    var body: some View {
        VStack(spacing: 8) {
            TextField("Slot name".loc, text: $slot.name)
                .textFieldStyle(.roundedBorder)
            Picker("Language".loc, selection: $slot.language) {
                ForEach(RunnerLanguage.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            CodeEditor(text: $slot.code, size: CGFloat(codeSize))
        }
        .padding(.horizontal)
        .madeByFooter()
        .navigationTitle(slot.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Run in window".loc, systemImage: "macwindow") { RunnerWindows.shared.open(slot) }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Run".loc, systemImage: "play.fill") { running = true }
            }
        }
        .onChange(of: slot) { store.update($0) } // saved as you type
        .fullScreenCover(isPresented: $running) {
            RunnerScreen(html: slot.language.page(for: slot.code))
        }
    }
}

// TextEditor turns quotes into curly quotes, which breaks code.
private struct CodeEditor: UIViewRepresentable {
    @Binding var text: String
    let size: CGFloat

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        init(_ text: Binding<String>) { self.text = text }
        func textViewDidChange(_ textView: UITextView) { text.wrappedValue = textView.text }
    }

    func makeCoordinator() -> Coordinator { Coordinator($text) }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.smartInsertDeleteType = .no
        view.keyboardDismissMode = .interactive
        view.backgroundColor = .secondarySystemBackground
        view.layer.cornerRadius = 12
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.text = $text
        if view.text != text { view.text = text }
        view.font = .monospacedSystemFont(ofSize: size, weight: .regular)
    }
}

struct RunnerScreen: View {
    let html: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        RunnerWebView(html: html)
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title)
                        .symbolRenderingMode(.hierarchical)
                        .padding(8)
                }
                .accessibilityLabel("Close".loc)
                .opacity(0.6)
            }
            .statusBarHidden(true)
    }
}

struct RunnerWebView: UIViewRepresentable {
    let html: String

    // WKWebView ignores alert, confirm and prompt (Python's input) without these.
    final class Coordinator: NSObject, WKUIDelegate {
        private func show(_ message: String, input: String?, cancel: Bool, done: @escaping (Bool, String?) -> Void) {
            guard let top = UIViewController.lcTop() else { return done(false, nil) }
            let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
            if let input { alert.addTextField { $0.text = input } }
            if cancel {
                alert.addAction(UIAlertAction(title: "lc.common.cancel".loc, style: .cancel) { _ in done(false, nil) })
            }
            alert.addAction(UIAlertAction(title: "lc.common.ok".loc, style: .default) { [weak alert] _ in
                done(true, alert?.textFields?.first?.text)
            })
            top.present(alert, animated: true)
        }

        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async {
            await withCheckedContinuation { (next: CheckedContinuation<Void, Never>) in
                show(message, input: nil, cancel: false) { _, _ in next.resume() }
            }
        }

        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async -> Bool {
            await withCheckedContinuation { next in
                show(message, input: nil, cancel: true) { ok, _ in next.resume(returning: ok) }
            }
        }

        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo) async -> String? {
            await withCheckedContinuation { next in
                show(prompt, input: defaultText ?? "", cancel: true) { ok, text in next.resume(returning: ok ? text : nil) }
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.uiDelegate = context.coordinator
        // A made-up origin so pages can use localStorage.
        view.loadHTMLString(html, baseURL: URL(string: "https://runner.kyak.invalid/"))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}
