import SwiftUI

@main
struct iPhoneWebcamApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            Group {
                if model.streaming {
                    StreamView()
                } else {
                    SetupView()
                }
            }
            .environmentObject(model)
            .preferredColorScheme(.dark)
            .onOpenURL { url in
                model.handle(url: url)
            }
        }
    }
}
