import SwiftUI
import WebKit

/// APK 的 iOS 等价容器：本地 HTML 界面 + 与 univ.cc.cd 同源的会话和接口请求。
struct DashboardWebView: UIViewRepresentable {
    private static let serviceURL = URL(string: "http://univ.cc.cd/")!

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default() // 持久化登录 Cookie
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let preferences = WKPreferences()
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.886, green: 0.929, blue: 0.976, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.scrollView.bounces = false
        webView.customUserAgent = "UnivDash/1.2 iOS"

        guard let htmlURL = Bundle.main.url(forResource: "ui", withExtension: "html"),
              let html = try? String(contentsOf: htmlURL, encoding: .utf8) else {
            preconditionFailure("缺少内置界面资源 ui.html")
        }

        // baseURL 决定 fetch("/") 的实际服务地址，与 Android loadDataWithBaseURL 一致。
        webView.loadHTMLString(html, baseURL: Self.serviceURL)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = navigationAction.url else {
                decisionHandler(.allow)
                return
            }

            if let host = url.host?.lowercased(), host == "univ.cc.cd" || host.hasSuffix(".univ.cc.cd") {
                decisionHandler(.allow)
                return
            }

            // 高德导航、地图瓦片及其他外部链接交给系统处理，不打断本地控车页面。
            if let scheme = url.scheme?.lowercased(), scheme != "about", scheme != "blob" {
                if scheme == "http" || scheme == "https" {
                    if navigationAction.targetFrame == nil {
                        decisionHandler(.cancel)
                        webView.load(URLRequest(url: url))
                        return
                    }
                } else {
                    decisionHandler(.cancel)
                    UIApplication.shared.open(url)
                    return
                }
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView,
                     runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping () -> Void) {
            presentAlert(on: webView, title: nil, message: message, completion: completionHandler)
        }

        private func presentAlert(on webView: WKWebView,
                                  title: String?,
                                  message: String,
                                  completion: @escaping () -> Void) {
            guard let controller = webView.window?.rootViewController else {
                completion()
                return
            }
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completion() })
            controller.present(alert, animated: true)
        }
    }
}
