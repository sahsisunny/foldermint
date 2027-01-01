import AppKit
import SwiftUI

struct MyFoldersView: View {
    @Environment(AppState.self) private var appState

    @State private var itemPendingRestore: FolderItem?
    @State private var itemPendingRemove: FolderItem?
    @State private var showRestoreAllConfirm = false
    @State private var restoreAllResults: [FolderActionResult]?

    var body: some View {
        Group {
            if appState.folderItems.isEmpty {
                ContentUnavailableView {
                    Label("No customised folders yet", systemImage: "folder.badge.gearshape")
                } description: {
                    Text("Pick an icon from Browse or import an image to customise your first folder.")
                } actions: {
                    Button("Browse Icons") {
                        appState.selectedSection = .browse
                    }
                    .studioGlassProminentButton()
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(appState.folderItems.count) tracked \(appState.folderItems.count == 1 ? "folder" : "folders")")
                                    .font(.headline)
                                Text("Backups are stored locally so you can restore the earlier custom icon or macOS default at any time.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.bottom, 4)

                        ForEach(appState.folderItems) { item in
                            folderRow(item)
                        }
                    }
                    .padding(24)
                }
                .studioSoftScrollEdgeEffect(for: [.top, .bottom])
            }
        }
        .navigationTitle("My Folders")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    appState.refreshFolderStatuses()
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .help("Check folder locations and statuses")
            }

            #if compiler(>=6.2)
            if #available(macOS 26.0, *) {
                ToolbarSpacer(.fixed, placement: .primaryAction)
            }
            #endif

            ToolbarItem(placement: .primaryAction) {
                Button(role: .destructive) {
                    showRestoreAllConfirm = true
                } label: {
                    Label("Restore All", systemImage: "arrow.uturn.backward")
                }
                .disabled(appState.folderItems.isEmpty)
            }
        }
        .confirmationDialog(
            "Restore “\(itemPendingRestore?.folderName ?? "folder")”?",
            isPresented: Binding(
                get: { itemPendingRestore != nil },
                set: { if !$0 { itemPendingRestore = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Restore Icon") {
                if let item = itemPendingRestore {
                    let result = appState.restoreItem(item)
                    if !result.succeeded {
                        appState.presentError(title: "Restore Failed", message: result.message)
                    }
                }
                itemPendingRestore = nil
            }
            Button("Cancel", role: .cancel) {
                itemPendingRestore = nil
            }
        } message: {
            if let item = itemPendingRestore {
                Text(
                    item.hadPreviousCustomIcon
                        ? "This returns the folder’s backed-up custom icon and removes its record."
                        : "This returns the default macOS folder icon and removes its record."
                )
            }
        }
        .confirmationDialog(
            "Remove record for “\(itemPendingRemove?.folderName ?? "folder")”?",
            isPresented: Binding(
                get: { itemPendingRemove != nil },
                set: { if !$0 { itemPendingRemove = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Remove Record", role: .destructive) {
                if let item = itemPendingRemove {
                    appState.removeRecord(item)
                }
                itemPendingRemove = nil
            }
            Button("Cancel", role: .cancel) {
                itemPendingRemove = nil
            }
        } message: {
            Text("The folder keeps its current icon, and its backup will be deleted.")
        }
        .confirmationDialog(
            "Restore all \(appState.folderItems.count) folders?",
            isPresented: $showRestoreAllConfirm,
            titleVisibility: .visible
        ) {
            Button("Restore All", role: .destructive) {
                let results = appState.restoreAll()
                restoreAllResults = results
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every tracked folder will return to its backed-up custom icon or the macOS default. Any failures stay listed so you can retry.")
        }
        .sheet(isPresented: Binding(
            get: { restoreAllResults != nil },
            set: { if !$0 { restoreAllResults = nil } }
        )) {
            if let results = restoreAllResults {
                RestoreAllResultsSheet(results: results) {
                    restoreAllResults = nil
                }
            }
        }
    }

    private func folderRow(_ item: FolderItem) -> some View {
        HStack(spacing: 14) {
            LocalThumbnailImage(
                url: item.appliedImagePath.map { URL(fileURLWithPath: $0) },
                maxPixelSize: 128
            )
            .frame(width: 52, height: 52)
            .padding(4)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(item.folderName)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)

                    statusBadge(for: item.status)

                    if item.hadPreviousCustomIcon {
                        PillBadge(text: "Backup saved", symbol: "clock.arrow.circlepath", tint: .secondary)
                    }
                }

                Text(abbreviatePath(item.folderPath))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                if let error = item.lastError, !item.status.isHealthy {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(item.status == .failedRestore ? .red : .orange)
                }
            }

            Spacer(minLength: 12)

            StudioGlassContainer(spacing: 8) {
                HStack(spacing: 8) {
                    if item.status == .missing {
                        Button {
                            appState.relocateItem(item)
                        } label: {
                            Label("Locate…", systemImage: "folder.badge.questionmark")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassProminentButton()
                        .controlSize(.regular)
                    } else {
                        Button {
                            appState.revealFolder(item)
                        } label: {
                            Label("Finder", systemImage: "arrow.up.forward.app")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()
                        .controlSize(.regular)
                        .help("Reveal in Finder")

                        Button {
                            appState.presentChangeIcon(for: item)
                        } label: {
                            Label("Change", systemImage: "paintbrush")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()
                        .controlSize(.regular)
                        .help("Choose a different icon")

                        Button {
                            itemPendingRestore = item
                        } label: {
                            Label(
                                item.status == .failedRestore ? "Retry Restore" : "Restore",
                                systemImage: "arrow.uturn.backward"
                            )
                            .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()
                        .controlSize(.regular)
                        .tint(item.status == .failedRestore ? .red : nil)
                        .help(item.hadPreviousCustomIcon ? "Restore backed-up custom icon" : "Restore default macOS folder icon")
                    }

                    Menu {
                        if item.status != .missing {
                            Button {
                                appState.revealFolder(item)
                            } label: {
                                Label("Reveal in Finder", systemImage: "arrow.up.forward.app")
                            }
                            Button {
                                appState.relocateItem(item)
                            } label: {
                                Label("Locate Moved Folder…", systemImage: "folder.badge.questionmark")
                            }
                            Divider()
                        }
                        Button(role: .destructive) {
                            itemPendingRemove = item
                        } label: {
                            Label("Remove Record", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 28, height: 28)
                            .contentShape(Circle())
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .frame(width: 28, height: 28)
                    .studioGlassSurface(in: Circle(), interactive: true)
                    .help("More actions")
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .studioCard(cornerRadius: 14)
    }

    private func abbreviatePath(_ path: String) -> String {
        path.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~")
    }

    private func statusBadge(for status: FolderItemStatus) -> some View {
        switch status {
        case .active:
            return PillBadge(text: status.displayLabel, tint: .green)
        case .moved:
            return PillBadge(text: status.displayLabel, symbol: "arrow.right", tint: .blue)
        case .missing:
            return PillBadge(text: status.displayLabel, symbol: "exclamationmark.triangle.fill", tint: .orange)
        case .failedApply, .failedRestore:
            return PillBadge(text: status.displayLabel, symbol: "xmark.octagon.fill", tint: .red)
        }
    }
}

private struct RestoreAllResultsSheet: View {
    let results: [FolderActionResult]
    let onDismiss: () -> Void

    private var succeededCount: Int { results.filter(\.succeeded).count }
    private var failedCount: Int { results.filter { !$0.succeeded }.count }
    private var isAllSuccess: Bool { failedCount == 0 && succeededCount > 0 }

    var body: some View {
        let accent: Color = isAllSuccess ? .green : .orange

        VStack(spacing: 18) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(accent.opacity(0.14))
                        .frame(width: 60, height: 60)
                    Image(systemName: isAllSuccess ? "arrow.uturn.backward.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 32, weight: .semibold))
                        .foregroundStyle(accent)
                }

                Text(isAllSuccess ? "All folders restored" : "Restore finished with issues")
                    .font(.title3.weight(.bold))

                HStack(spacing: 8) {
                    PillBadge(text: "\(succeededCount) Restored", symbol: "checkmark", tint: .green)
                    if failedCount > 0 {
                        PillBadge(text: "\(failedCount) Failed", symbol: "xmark", tint: .red)
                    }
                }
            }
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(accent.opacity(0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(accent.opacity(0.20), lineWidth: 1)
            )

            ScrollView {
                VStack(spacing: 8) {
                    ForEach(results) { result in
                        HStack(spacing: 12) {
                            Image(systemName: result.succeeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.title3)
                                .foregroundStyle(result.succeeded ? .green : .red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.folderName)
                                    .font(.callout.weight(.semibold))
                                Text(result.message)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if result.succeeded && !result.folderPath.isEmpty {
                                Button("Finder") {
                                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: result.folderPath)])
                                }
                                .studioGlassButton()
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .studioCard(cornerRadius: 12)
                    }
                }
            }
            .studioSoftScrollEdgeEffect(for: [.top, .bottom])
            .frame(minHeight: 160, maxHeight: 280)

            HStack {
                Spacer()
                Button("Done", action: onDismiss)
                    .studioGlassProminentButton()
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 500)
    }
}
