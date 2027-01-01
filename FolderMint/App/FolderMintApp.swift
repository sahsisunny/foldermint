import AppKit
import SwiftData
import SwiftUI

@main
struct FolderMintApp: App {
    private let modelContainer: ModelContainer
    @State private var appState: AppState

    init() {
        let schema = Schema([FolderIcon.self, FolderItem.self, IconPack.self])
        let storagePaths = StoragePaths.defaultApplicationSupport()
        try? storagePaths.ensureDirectoriesExist()

        let storeURL = storagePaths.rootURL.appendingPathComponent("FolderMint.store")
        let config = ModelConfiguration(schema: schema, url: storeURL)
        let container: ModelContainer
        do {
            container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Fallback to in-memory store if on-disk store cannot be opened rather than crashing.
            let memoryConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            container = try! ModelContainer(for: schema, configurations: [memoryConfig])
        }

        self.modelContainer = container
        let repository = FolderRepository(modelContext: container.mainContext, storagePaths: storagePaths)
        let state = AppState(repository: repository)
        _appState = State(initialValue: state)
        state.appearanceManager.applyToApplication()
    }

    var body: some Scene {
        WindowGroup(AppConfig.appName) {
            ContentView()
                .environment(appState)
                .frame(minWidth: 940, minHeight: 620)
                .onAppear {
                    appState.appearanceManager.applyToApplication()
                }
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1120, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Import Image…") {
                    appState.handleImportImageFlow()
                }
                .keyboardShortcut("i", modifiers: [.command])

                Button("Choose Folder to Customise…") {
                    let urls = appState.folderManager.pickFolders(allowMultiple: true)
                    guard !urls.isEmpty, let icon = appState.icons.first else {
                        return
                    }
                    appState.presentPreview(for: icon, preselectedFolders: urls)
                }
                .keyboardShortcut("o", modifiers: [.command])

                Button("Bulk AI Sort (First-Level Folders)…") {
                    appState.presentBulkCategorize()
                }
                .keyboardShortcut("b", modifiers: [.command, .shift])
            }

            CommandGroup(after: .appSettings) {
                Button("Check for Updates…") {
                    appState.selectedSection = .about
                    Task { await appState.updateManager.checkForUpdates() }
                }
            }

            CommandGroup(replacing: .help) {
                Button("FolderMint Support & FAQ") {
                    NSWorkspace.shared.open(AppConfig.supportURL)
                }
                Button("FolderMint Website") {
                    NSWorkspace.shared.open(AppConfig.websiteURL)
                }
                Button("Release Notes") {
                    NSWorkspace.shared.open(AppConfig.changelogURL)
                }
                Divider()
                Button("Privacy Policy") {
                    NSWorkspace.shared.open(AppConfig.privacyPolicyURL)
                }
                Button("Terms of Use") {
                    NSWorkspace.shared.open(AppConfig.termsURL)
                }
            }
        }
    }
}
