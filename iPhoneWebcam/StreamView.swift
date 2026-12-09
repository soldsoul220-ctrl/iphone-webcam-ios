import SwiftUI
import WebKit

/// Экран трансляции: полноэкранный WKWebView со страницей телефона (phone.html).
/// Сам WebRTC работает внутри страницы; эта оболочка даёт ей разрешение на камеру,
/// не даёт экрану заблокироваться и умеет гасить яркость.
struct StreamView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let url = model.streamURL {
                WebContainer(
                    url: url,
                    onExit: { model.stop() },
                    onFail: { message in model.fail(message) }
                )
                .ignoresSafeArea()
            }
        }
        .statusBarHidden(true)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            ScreenDimmer.shared.restore()
        }
    }
}

struct WebContainer: UIViewRepresentable {
    let url: URL
    let onExit: () -> Void
    let onFail: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(allowedHost: url.host ?? "", onExit: onExit, onFail: onFail)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(context.coordinator, name: "native")

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        context.coordinator.attach(web)
        web.load(URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 30))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "native")
        uiView.stopLoading()
        uiView.loadHTMLString("", baseURL: nil) // освобождает камеру
        coordinator.detach()
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        private let allowedHost: String
        private let onExit: () -> Void
        private let onFail: (String) -> Void
        private weak var webView: WKWebView?
        private var resumeObserver: NSObjectProtocol?

        init(allowedHost: String, onExit: @escaping () -> Void, onFail: @escaping (String) -> Void) {
            self.allowedHost = allowedHost
            self.onExit = onExit
            self.onFail = onFail
        }

        func attach(_ web: WKWebView) {
            webView = web
            // Когда приложение возвращается на экран (например, после блокировки),
            // просим страницу заново включить камеру.
            resumeObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.webView?.evaluateJavaScript("window.onNativeResume && window.onNativeResume()", completionHandler: nil)
            }
        }

        func detach() {
            if let o = resumeObserver { NotificationCenter.default.removeObserver(o) }
            resumeObserver = nil
        }

        // Разрешение на камеру — только для нашего сервера.
        func webView(_ webView: WKWebView,
                     requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                     initiatedByFrame frame: WKFrameInfo,
                     type: WKMediaCaptureType,
                     decisionHandler: @escaping (WKPermissionDecision) -> Void) {
            decisionHandler(origin.host == allowedHost ? .grant : .deny)
        }

        // Команды от страницы: погасить/вернуть экран, выйти.
        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any],
                  let type = body["type"] as? String else { return }
            switch type {
            case "dim":
                if (body["on"] as? Bool) == true {
                    ScreenDimmer.shared.dim()
                } else {
                    ScreenDimmer.shared.restore()
                }
            case "exit":
                ScreenDimmer.shared.restore()
                onExit()
            default:
                break
            }
        }

        // Ошибки загрузки страницы (нет сети, туннель не отвечает, сервер выключен).
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code == NSURLErrorCancelled { return }
            onFail("Не удалось связаться с сервером. Проверьте, что на компьютере запущен iPhone Webcam, и что адрес и код верны.\n\n(\(error.localizedDescription))")
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if let http = navigationResponse.response as? HTTPURLResponse, http.statusCode >= 400 {
                decisionHandler(.cancel)
                onFail("Сервер ответил ошибкой \(http.statusCode). Возможно, туннель на компьютере перезапустился и адрес изменился. Отсканируйте QR-код заново.")
                return
            }
            decisionHandler(.allow)
        }
    }
}
