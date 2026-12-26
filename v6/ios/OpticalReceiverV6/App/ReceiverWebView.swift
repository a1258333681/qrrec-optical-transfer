import SwiftUI
import WebKit

struct ReceiverWebView: UIViewRepresentable {
    @Binding var downloadedFile: URL?

    func makeCoordinator() -> Coordinator {
        Coordinator(downloadedFile: $downloadedFile)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.isElementFullscreenEnabled = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.uiDelegate = context.coordinator
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView

        guard let server = LocalWebServer() else {
            webView.loadHTMLString(Self.errorPage("找不到内置的 V6 解码页面"), baseURL: nil)
            return webView
        }
        context.coordinator.server = server
        server.start { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let page):
                    webView.load(URLRequest(url: page))
                case .failure(let error):
                    webView.loadHTMLString(Self.errorPage(error.localizedDescription), baseURL: nil)
                }
            }
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.evaluateJavaScript("document.querySelectorAll('video').forEach(function (v) { if (v.srcObject) v.srcObject.getTracks().forEach(function (t) { t.stop(); }); })")
        uiView.stopLoading()
        coordinator.server?.stop()
    }

    private static func errorPage(_ message: String) -> String {
        let safe = message
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
        return """
        <!doctype html>
        <html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
        <style>body{margin:0;background:#090b10;color:#fff;font-family:-apple-system;padding:28px}code{color:#ff7a8a}</style>
        </head><body><h2>QRREC V6</h2><p>\(safe)</p></body></html>
        """
    }

    final class Coordinator: NSObject, WKUIDelegate, WKNavigationDelegate, WKDownloadDelegate {
        var downloadedFile: Binding<URL?>
        weak var webView: WKWebView?
        var server: LocalWebServer?
        var pendingDownloadURL: URL?

        init(downloadedFile: Binding<URL?>) {
            self.downloadedFile = downloadedFile
        }

        func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                     decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void) {
            decisionHandler(.grant)
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     preferences: WKWebpagePreferences,
                     decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
            if action.shouldPerformDownload {
                decisionHandler(.download, preferences)
            } else {
                decisionHandler(.allow, preferences)
            }
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String) async -> URL? {
            let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let clean = suggestedFilename
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "\\", with: "_")
            var destination = documents.appendingPathComponent(clean.isEmpty ? "received.bin" : clean)
            if FileManager.default.fileExists(atPath: destination.path) {
                let stamp = Int(Date().timeIntervalSince1970)
                let ext = destination.pathExtension
                let base = destination.deletingPathExtension().lastPathComponent
                destination = documents.appendingPathComponent(ext.isEmpty ? "\(base)-\(stamp)" : "\(base)-\(stamp).\(ext)")
            }
            pendingDownloadURL = destination
            return destination
        }

        func downloadDidFinish(_ download: WKDownload) {
            Task { @MainActor in
                self.downloadedFile.wrappedValue = self.pendingDownloadURL
            }
        }

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            Task { @MainActor in
                self.webView?.loadHTMLString(ReceiverWebView.errorPage("文件保存失败：\(error.localizedDescription)"), baseURL: nil)
            }
        }
    }
}
