//
//  Apple_test_1App.swift
//  Apple-test-1
//
//  Created by Mr David on 08/11/2025.
//

import SwiftUI
import SwiftData

@main
struct AgakarineApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            LoanEntry.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
