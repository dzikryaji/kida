//
//  kidaApp.swift
//  kida
//
//  Created by Dzikry Aji Santoso on 01/07/26.
//

import SwiftUI
import SwiftData

@main
struct KidaApp: App {
    private let dependencies: AppDependencies

    init() {
        dependencies = .live()
    }

    var body: some Scene {
        WindowGroup {
            RootView(scanDependencies: dependencies.scan)
                .preferredColorScheme(.light)
        }
        .modelContainer(for: ScannedItem.self)
    }
}
