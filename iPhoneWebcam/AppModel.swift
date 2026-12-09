import SwiftUI

/// Настройки и состояние приложения. Настройки запоминаются между запусками.
final class AppModel: ObservableObject {
    private let defaults = UserDefaults.standard

    @Published var serverURL: String {
        didSet { defaults.set(serverURL, forKey: "serverURL") }
    }
    @Published var room: String {
        didSet { defaults.set(room, forKey: "room") }
    }
    @Published var quality: String {
        didSet { defaults.set(quality, forKey: "quality") }
    }
    @Published var camera: String {
        didSet { defaults.set(camera, forKey: "camera") }
    }
    @Published var autoDim: Int {
        didSet { defaults.set(autoDim, forKey: "autoDim") }
    }

    @Published var streaming = false
    @Published var streamURL: URL? = nil
    @Published var errorMessage: String? = nil

    init() {
        let d = UserDefaults.standard
        serverURL = d.string(forKey: "serverURL") ?? ""
        room = d.string(forKey: "room") ?? ""
        quality = d.string(forKey: "quality") ?? "1080"
        camera = d.string(forKey: "camera") ?? "back"
        autoDim = (d.object(forKey: "autoDim") as? Int) ?? 10
    }

    /// Приводит введённый адрес к виду https://host (без слэша в конце).
    private func normalizedServer() -> String? {
        var s = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.isEmpty { return nil }
        if !s.lowercased().hasPrefix("http://") && !s.lowercased().hasPrefix("https://") {
            s = "https://" + s
        }
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }

    func start() {
        guard let server = normalizedServer() else {
            errorMessage = "Введите адрес сервера. Его показывает панель на компьютере."
            return
        }
        if server.lowercased().hasPrefix("http://") {
            errorMessage = "Нужен адрес, начинающийся с https:// (камера работает только по защищённому соединению)."
            return
        }
        let code = room.uppercased().filter { $0.isLetter || $0.isNumber }
        if code.isEmpty {
            errorMessage = "Введите код комнаты с экрана компьютера."
            return
        }
        var comps = URLComponents(string: server + "/phone.html")
        comps?.queryItems = [
            URLQueryItem(name: "room", value: code),
            URLQueryItem(name: "app", value: "1"),
            URLQueryItem(name: "q", value: quality),
            URLQueryItem(name: "cam", value: camera),
            URLQueryItem(name: "autodim", value: String(autoDim)),
        ]
        guard let url = comps?.url, url.host != nil else {
            errorMessage = "Адрес сервера выглядит неверно."
            return
        }
        room = code
        streamURL = url
        streaming = true
    }

    func stop() {
        streaming = false
        streamURL = nil
    }

    func fail(_ message: String) {
        stop()
        errorMessage = message
    }

    /// Открытие по ссылке из QR-кода: iphonewebcam://connect?server=...&room=...
    func handle(url: URL) {
        guard url.scheme == "iphonewebcam",
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        var server: String?
        var code: String?
        for item in comps.queryItems ?? [] {
            if item.name == "server" { server = item.value }
            if item.name == "room" { code = item.value }
        }
        guard let s = server, let c = code else { return }
        if streaming { stop() }
        serverURL = s
        room = c
        start()
    }
}
