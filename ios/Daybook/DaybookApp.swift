import SwiftUI

@main
struct DaybookApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                #if DEBUG
                .task { await SampleEvents.seedIfAsked() }
                #endif
        }
    }
}
