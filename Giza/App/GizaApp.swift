import SwiftUI

@main
struct GizaApp: App {
    init() {
        URLCache.shared = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024,
            diskPath: "giza-artwork"
        )
        MediaStore.shared.trimCache()
        _ = PlayerEngine.shared
    }

    var body: some Scene {
        WindowGroup {
            CrossMediaBar()
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}
