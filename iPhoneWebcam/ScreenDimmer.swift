import UIKit

/// Гасит экран (яркость 0) и возвращает прежнюю яркость.
/// Яркость возвращается, когда приложение уходит с экрана или закрывается,
/// и снова гасится при возврате, если режим всё ещё включён.
final class ScreenDimmer {
    static let shared = ScreenDimmer()

    private var savedBrightness: CGFloat?
    private(set) var wantsDim = false
    private var observers: [NSObjectProtocol] = []

    private init() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UIApplication.willResignActiveNotification,
                                            object: nil, queue: .main) { [weak self] _ in
            self?.revert()
        })
        observers.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                            object: nil, queue: .main) { [weak self] _ in
            if let self = self, self.wantsDim { self.apply() }
        })
    }

    func dim() {
        wantsDim = true
        apply()
    }

    func restore() {
        wantsDim = false
        revert()
    }

    private func apply() {
        if savedBrightness == nil {
            savedBrightness = UIScreen.main.brightness
        }
        UIScreen.main.brightness = 0.0
    }

    private func revert() {
        if let b = savedBrightness {
            UIScreen.main.brightness = b
            savedBrightness = nil
        }
    }
}
