import SwiftUI
import UIKit
import WebKit
import UserNotifications
import UniformTypeIdentifiers

@main struct GuideApp: App {
    var body: some Scene { WindowGroup { Home() } }
}

struct Home: View {
    @State private var notice = ""
    @State private var showNotice = false
    @State private var share = false
    @State private var confirm = false
    @State private var pageReady = false
    @State private var loadFailed = false
    @State private var loadID = UUID()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Wholewren AI Guide").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Button("Set daily study reminder at 6 PM", systemImage: "bell") { confirm = true }
                    Button("Remove study reminder", systemImage: "bell.slash") {
                        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["daily-study"])
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 400_000_000)
                            report("Study reminder removed.")
                        }
                    }
                    Button("Share guide link", systemImage: "square.and.arrow.up") {
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 400_000_000)
                            share = true
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title2).frame(minWidth: 44, minHeight: 44)
                        .accessibilityLabel("Study and sharing options")
                }
            }.padding(.horizontal)
            Divider()
            ZStack {
                GuideWebView(pageReady: $pageReady, loadFailed: $loadFailed).id(loadID)
                if !pageReady {
                    VStack(spacing: 14) {
                        if loadFailed {
                            Text("Couldn’t open your guide").font(.headline)
                            Button("Try again") { loadFailed = false; loadID = UUID() }
                        } else {
                            ProgressView()
                            Text("Opening your offline guide…").font(.subheadline)
                        }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(uiColor: .systemBackground))
                }
            }
        }
        .tint(Color(red: 0.04, green: 0.42, blue: 0.38))
        .sheet(isPresented: $share) { ShareSheet() }
        .alert("Study reminder", isPresented: $showNotice) {
            Button("OK", role: .cancel) {}
        } message: { Text(notice) }
        .confirmationDialog("Set a daily study reminder?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Remind me daily at 6 PM") { Task { await scheduleReminder() } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This reminder stays on this device and can be removed any time.") }
    }

    @MainActor private func report(_ text: String) { notice = text; showNotice = true }

    @MainActor private func scheduleReminder() async {
        do {
            let center = UNUserNotificationCenter.current()
            guard try await center.requestAuthorization(options: [.alert, .sound]) else {
                report("Notifications are off. You can change this in iOS Settings."); return
            }
            let content = UNMutableNotificationContent()
            content.title = "A little AI practice"
            content.body = "Open Wholewren AI Guide for a short lesson."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 18, minute: 0), repeats: true)
            try await center.add(UNNotificationRequest(identifier: "daily-study", content: content, trigger: trigger))
            report("Daily reminder set for 6 PM on this device.")
        } catch { report("The reminder couldn’t be set. Please try again.") }
    }
}

private let guideURL = URL(string: "https://marksheininwork-netizen.github.io/wholewren-ai-guide/")!

struct ShareSheet: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [guideURL], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

final class LocalAssets: NSObject, WKURLSchemeHandler {
    static let root = URL(string: "study-guide://local/")!
    static func allowed(_ url: URL) -> Bool {
        url.scheme == "study-guide" && url.host == "local" && url.user == nil && url.password == nil && url.port == nil
    }
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, Self.allowed(url), let resources = Bundle.main.resourceURL,
              task.request.httpMethod == "GET" else {
            task.didFailWithError(URLError(.unsupportedURL)); return
        }
        let base = resources.appendingPathComponent("Web", isDirectory: true).standardizedFileURL
        let parts = url.path.split(separator: "/")
        guard parts.allSatisfy({ $0 != "." && $0 != ".." && !$0.contains("\\") }) else {
            task.didFailWithError(URLError(.noPermissionsToReadFile)); return
        }
        let file = base.appendingPathComponent(parts.isEmpty ? "index.html" : parts.joined(separator: "/"))
            .standardizedFileURL.resolvingSymlinksInPath()
        guard file.path.hasPrefix(base.resolvingSymlinksInPath().path + "/"),
              let data = try? Data(contentsOf: file, options: [.mappedIfSafe]) else {
            task.didFailWithError(URLError(.fileDoesNotExist)); return
        }
        let ext = file.pathExtension.lowercased()
        let mime = ["html":"text/html","js":"text/javascript","mjs":"text/javascript","css":"text/css","json":"application/json",
                    "webmanifest":"application/manifest+json","svg":"image/svg+xml","png":"image/png","woff2":"font/woff2"][ext]
            ?? UTType(filenameExtension: ext)?.preferredMIMEType ?? "application/octet-stream"
        task.didReceive(URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: nil))
        task.didReceive(data); task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

struct GuideWebView: UIViewRepresentable {
    @Binding var pageReady: Bool
    @Binding var loadFailed: Bool
    @Environment(\.dynamicTypeSize) private var font
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeCoordinator() -> Coordinator { Coordinator(ready: $pageReady, failed: $loadFailed) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(LocalAssets(), forURLScheme: "study-guide")
        config.userContentController.add(context.coordinator, name: "nativeShare")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.allowsLinkPreview = false
        view.accessibilityLabel = "Offline AI lessons"
        view.load(URLRequest(url: LocalAssets.root))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        let factors: [DynamicTypeSize: Int] = [.xSmall:85,.small:90,.medium:95,.large:100,.xLarge:112,.xxLarge:124,.xxxLarge:136,
                                                .accessibility1:154,.accessibility2:171,.accessibility3:188,.accessibility4:207,.accessibility5:224]
        context.coordinator.zoom = Double(factors[font] ?? 100) / 100
        context.coordinator.motion = reduceMotion
        context.coordinator.apply(view)
    }
    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "nativeShare")
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        let ready: Binding<Bool>
        let failed: Binding<Bool>
        init(ready: Binding<Bool>, failed: Binding<Bool>) { self.ready = ready; self.failed = failed }
        var zoom = 1.0
        var motion = false
        func apply(_ view: WKWebView) {
            view.pageZoom = 1.0
            view.evaluateJavaScript("document.documentElement.dataset.nativeShell = 'true'; document.documentElement.dataset.reduceMotion = '\(motion)'; document.documentElement.style.setProperty('--native-font-scale','\(zoom)'); document.documentElement.dataset.nativeLarge = '\(zoom >= 1.5)'", completionHandler: nil)
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { apply(webView); ready.wrappedValue = true; failed.wrappedValue = false }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { if (error as NSError).code != NSURLErrorCancelled { failed.wrappedValue = true; ready.wrappedValue = false } }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { if (error as NSError).code != NSURLErrorCancelled { failed.wrappedValue = true; ready.wrappedValue = false } }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = action.request.url, url.absoluteString == "mailto:sales@wholewren.com", action.navigationType == .linkActivated { UIApplication.shared.open(url); decisionHandler(.cancel); return }
            guard let url = action.request.url, LocalAssets.allowed(url), action.targetFrame?.isMainFrame == true else {
                decisionHandler(.cancel); return
            }
            decisionHandler(.allow)
        }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "nativeShare", message.frameInfo.isMainFrame, let requestURL = message.frameInfo.request.url,
                  LocalAssets.allowed(requestURL), let activeURL = message.webView?.url, LocalAssets.allowed(activeURL),
                  let text = message.body as? String, !text.isEmpty, text.count <= 4000 else { return }
            let share = UIActivityViewController(activityItems: [text], applicationActivities: nil)
            guard let view = message.webView, let host = view.window?.rootViewController else { return }
            var presenter = host
            while let next = presenter.presentedViewController { presenter = next }
            share.popoverPresentationController?.sourceView = view
            share.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            presenter.present(share, animated: true)
        }
    }
}
