import SwiftUI

@main
struct AirHoursApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var health = HealthKitManager()
    @StateObject private var deviceStore = DeviceStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(health)
                .environmentObject(deviceStore)
                .preferredColorScheme(settings.appearance.colorScheme)
                .tint(Theme.accent)
        }
    }
}
