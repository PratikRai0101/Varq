//
//  VarqApp.swift
//  Varq
//
//  Created by Pratik Rai on 21/07/26.
//

import SwiftUI
import SwiftData

@main
struct VarqApp: App {
    @NSApplicationDelegateAdaptor(VarqAppDelegate.self) var appDelegate

    let importViewModel: ImportViewModel
    let privateBookViewModel: PrivateBookViewModel
    let managedLibraryDirectory: URL

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
            Book.self,
            ReadingProgress.self,
            Highlight.self,
            ReadingNote.self,
            BookCollection.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: AppEnvironment.isTemporary)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        guard let applicationSupportDirectory = AppEnvironment.applicationSupportDirectory else {
            fatalError("The app sandbox did not provide an Application Support directory.")
        }

        managedLibraryDirectory = applicationSupportDirectory
            .appendingPathComponent("Varq", isDirectory: true)
            .appendingPathComponent("Library", isDirectory: true)
        let recoveryViewModel = PrivateBookViewModel()
        privateBookViewModel = recoveryViewModel
        let importingViewModel = ImportViewModel(
            importer: ImportService(libraryDirectory: managedLibraryDirectory),
            onRecoveryRequired: { recoveryViewModel.requireImportRecovery($0) }
        )
        importViewModel = importingViewModel
        recoveryViewModel.setImportActivityCheck { [weak importingViewModel] in
            importingViewModel?.isImporting == true
        }
        #if DEBUG
        if AppEnvironment.usesSampleLibrary {
            SampleLibrary.fill(sharedModelContainer.mainContext, libraryDirectory: managedLibraryDirectory)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView(
                importViewModel: importViewModel,
                privateBookViewModel: privateBookViewModel,
                managedLibraryDirectory: managedLibraryDirectory
            )
            .varqPalette()
        }
        .modelContainer(sharedModelContainer)
    }
}
