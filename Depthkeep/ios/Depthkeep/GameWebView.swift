import SwiftUI
import WebKit

/// Loads the bundled Three.js MYTHRA / Depthkeep web build (`web/index.html`).
struct GameWebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        if #available(iOS 14.0, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        }
        // Allow ES module imports from bundled file:// resources.
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        config.setValue(true, forKey: "allowUniversalAccessFromFileURLs")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.1, green: 0.08, blue: 0.06, alpha: 1)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.alwaysBounceVertical = false
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        // Critical for FPS touch: don't wait ~150ms to see if a scroll begins.
        webView.scrollView.delaysContentTouches = false
        webView.scrollView.canCancelContentTouches = false
        webView.scrollView.isDirectionalLockEnabled = true
        webView.allowsBackForwardNavigationGestures = false
        webView.isMultipleTouchEnabled = true
        webView.navigationDelegate = context.coordinator

        // Strip UIKit recognizers that steal / delay game touches (pinch-zoom, pan).
        for recognizer in webView.scrollView.gestureRecognizers ?? [] {
            recognizer.isEnabled = false
        }
        if let recognizers = webView.gestureRecognizers {
            for recognizer in recognizers {
                if recognizer is UIPinchGestureRecognizer || recognizer is UIPanGestureRecognizer {
                    recognizer.isEnabled = false
                }
            }
        }

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else if let url = Bundle.main.url(forResource: "index", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate {
        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Re-assert after load — WebKit sometimes re-enables scroll delay.
            webView.scrollView.delaysContentTouches = false
            webView.scrollView.canCancelContentTouches = false
            webView.scrollView.isScrollEnabled = false
            for recognizer in webView.scrollView.gestureRecognizers ?? [] {
                recognizer.isEnabled = false
            }
            // Hint CSS touch-action in case the sheet toggled it.
            webView.evaluateJavaScript(
                "document.documentElement.style.touchAction='none';document.body&&(document.body.style.touchAction='none');",
                completionHandler: nil
            )
        }
    }
}
