import SwiftUI

@main
struct GizaApp: App {
    var body: some Scene {
        WindowGroup {
            CrossMediaBar()
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}
