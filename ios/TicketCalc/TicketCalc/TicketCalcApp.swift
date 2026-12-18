import SwiftUI

@main
struct TicketCalcApp: App {
    @StateObject private var store = CalculatorStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
