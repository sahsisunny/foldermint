import AppKit
import ImageIO
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import FolderMint

@MainActor
final class FolderMintTests: XCTestCase {
    nonisolated(unsafe) private var tempRoot: URL!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("FolderMintTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempRoot {
            try? FileManager.default.removeItem(at: tempRoot)
        }
    }

    private func makeTestPNG(at url: URL, color: NSColor, size: Int = 256) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(color.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeTestJPEG(at url: URL, size: Int = 128) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        ctx.setFillColor(NSColor.systemOrange.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeTestHEIC(at url: URL, size: Int = 128) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        ctx.setFillColor(NSColor.systemIndigo.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.heic.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([FolderIcon.self, FolderItem.self, IconPack.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    // MARK: - Image Validation

    func testImageProcessorImportsValidPNGAndJPEGAndHEIC() throws {
        let processor = ImageProcessor()
        let importsDir = tempRoot.appendingPathComponent("Imports", isDirectory: true)
        let pngURL = tempRoot.appendingPathComponent("sample.png")
        let jpgURL = tempRoot.appendingPathComponent("photo.jpg")
        let heicURL = tempRoot.appendingPathComponent("shot.heic")
        try makeTestPNG(at: pngURL, color: .systemBlue)
        try makeTestJPEG(at: jpgURL)
        try makeTestHEIC(at: heicURL)

        let importedPNG = try processor.validateAndImport(sourceURL: pngURL, into: importsDir)
        let importedJPG = try processor.validateAndImport(sourceURL: jpgURL, into: importsDir)
        let importedHEIC = try processor.validateAndImport(sourceURL: heicURL, into: importsDir)

        XCTAssertTrue(FileManager.default.fileExists(atPath: importedPNG.savedURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: importedJPG.savedURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: importedHEIC.savedURL.path))
        XCTAssertEqual(importedPNG.displayName, "sample")
        XCTAssertEqual(importedJPG.displayName, "photo")
        XCTAssertEqual(importedHEIC.displayName, "shot")
    }

    func testImageProcessorRejectsUnsupportedAndCorruptFiles() throws {
        let processor = ImageProcessor()
        let importsDir = tempRoot.appendingPathComponent("Imports", isDirectory: true)

        let txtURL = tempRoot.appendingPathComponent("notes.txt")
        try "hello".write(to: txtURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try processor.validateAndImport(sourceURL: txtURL, into: importsDir))

        let fakePNG = tempRoot.appendingPathComponent("fake.png")
        try "not actually a png".write(to: fakePNG, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try processor.validateAndImport(sourceURL: fakePNG, into: importsDir))
    }

    // MARK: - Permissions

    func testPermissionManagerRejectsSystemAndMissingAndFiles() throws {
        let pm = PermissionManager()

        switch pm.validateFolderURL(URL(fileURLWithPath: "/System")) {
        case .success: XCTFail("Expected /System to be rejected")
        case .failure(let err): XCTAssertNotNil(err.errorDescription)
        }

        switch pm.validateFolderURL(tempRoot.appendingPathComponent("does-not-exist")) {
        case .success: XCTFail("Expected missing folder to be rejected")
        case .failure: break
        }

        let fileURL = tempRoot.appendingPathComponent("file.txt")
        try "x".write(to: fileURL, atomically: true, encoding: .utf8)
        switch pm.validateFolderURL(fileURL) {
        case .success: XCTFail("Expected regular file to be rejected")
        case .failure: break
        }

        let validDir = tempRoot.appendingPathComponent("ValidProject", isDirectory: true)
        try FileManager.default.createDirectory(at: validDir, withIntermediateDirectories: true)
        switch pm.validateFolderURL(validDir) {
        case .success(let resolved): XCTAssertEqual(resolved.path, validDir.standardizedFileURL.path)
        case .failure(let err): XCTFail("Expected valid folder, got \(err)")
        }
    }

    // MARK: - Icon Apply, Backup & Restore

    func testIconApplyBackupAndRestoreDefaultAndPreviousCustom() throws {
        let iconManager = IconManager()
        let backupsDir = tempRoot.appendingPathComponent("Backups", isDirectory: true)
        let folderURL = tempRoot.appendingPathComponent("TargetFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

        let icon1URL = tempRoot.appendingPathComponent("icon1.png")
        let icon2URL = tempRoot.appendingPathComponent("icon2.png")
        try makeTestPNG(at: icon1URL, color: .systemRed)
        try makeTestPNG(at: icon2URL, color: .systemGreen)

        XCTAssertFalse(iconManager.hasCustomIcon(at: folderURL))

        // First apply: folder had NO previous custom icon.
        let firstBackup = try iconManager.applyIcon(from: icon1URL, to: folderURL, backupsDirectory: backupsDir)
        XCTAssertFalse(firstBackup.hadPreviousCustomIcon)
        XCTAssertNil(firstBackup.previousBackupURL)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))

        // Second apply: folder NOW has a custom icon (red), so a backup PNG should be saved.
        let secondBackup = try iconManager.applyIcon(from: icon2URL, to: folderURL, backupsDirectory: backupsDir)
        XCTAssertTrue(secondBackup.hadPreviousCustomIcon)
        let savedBackup = try XCTUnwrap(secondBackup.previousBackupURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: savedBackup.path))

        // Restore previous custom icon (should keep custom icon set).
        try iconManager.restoreIcon(at: folderURL, hadPreviousCustomIcon: true, previousBackupPath: savedBackup.path)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))

        // Restore macOS default icon (should clear custom icon marker).
        try iconManager.restoreIcon(at: folderURL, hadPreviousCustomIcon: false, previousBackupPath: nil)
        XCTAssertFalse(iconManager.hasCustomIcon(at: folderURL))
    }

    // MARK: - Bookmark Tracking for Moved Folders

    func testBookmarkTracksMovedFolder() throws {
        let fm = FolderManager()
        let original = tempRoot.appendingPathComponent("OriginalName", isDirectory: true)
        let moved = tempRoot.appendingPathComponent("RenamedFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: original, withIntermediateDirectories: true)

        let bookmark = try XCTUnwrap(fm.makeBookmark(for: original))
        try FileManager.default.moveItem(at: original, to: moved)

        let info = fm.resolveFolder(bookmark: bookmark, fallbackPath: original.path)
        XCTAssertEqual(info.status, .moved)
        XCTAssertEqual(info.url.path, moved.standardizedFileURL.path)
    }

    // MARK: - Repository Seeding & Apply Record Semantics

    func testCatalogSeedingAndIdempotencyAndReapplyPreservesOriginalBackupFlag() throws {
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupport", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)

        repo.seedBundledCatalogIfNeeded()
        let firstIcons = repo.fetchIcons()
        let firstPacks = repo.fetchPacks()
        XCTAssertEqual(firstPacks.count, 29)
        XCTAssertEqual(firstIcons.count, 370)

        // Toggle favorite and re-seed — favorites must persist.
        let slate = try XCTUnwrap(firstIcons.first(where: { $0.id == "minimal-slate" }))
        repo.toggleFavorite(slate)
        repo.seedBundledCatalogIfNeeded()
        XCTAssertEqual(repo.fetchIcons().count, 370)
        XCTAssertTrue(repo.fetchFavorites().contains(where: { $0.id == "minimal-slate" }))

        // Apply twice to the same folder; second apply must preserve original hadPreviousCustomIcon == false!
        let folder = tempRoot.appendingPathComponent("ProjectA", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dummyIconURL = tempRoot.appendingPathComponent("dummy.png")
        try makeTestPNG(at: dummyIconURL, color: .systemTeal)
        let strayBackup = tempRoot.appendingPathComponent("stray.png")
        try makeTestPNG(at: strayBackup, color: .systemPurple)

        let item1 = repo.recordSuccessfulApply(
            folderURL: folder,
            bookmark: nil,
            appliedIcon: slate,
            resolvedIconURL: dummyIconURL,
            hadPreviousCustomIcon: false,
            newBackupURL: nil
        )
        XCTAssertFalse(item1.hadPreviousCustomIcon)

        let item2 = repo.recordSuccessfulApply(
            folderURL: folder,
            bookmark: nil,
            appliedIcon: slate,
            resolvedIconURL: dummyIconURL,
            hadPreviousCustomIcon: true,
            newBackupURL: strayBackup
        )
        XCTAssertEqual(item1.id, item2.id)
        XCTAssertFalse(item2.hadPreviousCustomIcon)
        XCTAssertNil(item2.previousIconPath)
        XCTAssertFalse(FileManager.default.fileExists(atPath: strayBackup.path))

        // Clear history cleans records.
        repo.clearHistoryAndBackups()
        XCTAssertTrue(repo.fetchFolderItems().isEmpty)
    }

    // MARK: - Bundled WebP Assets & Update Comparison

    func testBundledCatalogWebPAssetsLoadAndApplyLosslessly() throws {
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportWebP", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        repo.seedBundledCatalogIfNeeded()

        let packs = repo.fetchPacks()
        let icons = repo.fetchIcons()
        XCTAssertEqual(packs.count, 29)
        XCTAssertEqual(icons.count, 370)

        let ftPack = try XCTUnwrap(packs.first(where: { $0.id == "pack-folder-types" }))
        XCTAssertTrue(ftPack.isBundled)
        let ftIcons = icons.filter { $0.packID == "pack-folder-types" }
        XCTAssertEqual(ftIcons.count, 50)
        for ft in ftIcons {
            let ftURL = try XCTUnwrap(storage.resolveIconURL(imagePath: ft.imagePath, isImported: false), "Missing bundled Folder Types icon: \(ft.id)")
            let img = try XCTUnwrap(ImageProcessor().loadFullImage(from: ftURL), "Failed decode: \(ft.id)")
            let rep = try XCTUnwrap(img.representations.first)
            XCTAssertEqual(rep.pixelsWide, 1024)
            XCTAssertEqual(rep.pixelsHigh, 1024)
        }

        let packsByID = Dictionary(uniqueKeysWithValues: packs.map { ($0.id, $0) })
        let processor = ImageProcessor()
        for pack in packs {
            XCTAssertTrue(pack.coverImagePath.hasSuffix(".webp"), "Expected WebP cover: \(pack.coverImagePath)")
            let url = try XCTUnwrap(storage.resolveIconURL(imagePath: pack.coverImagePath, isImported: false))
            XCTAssertNotNil(ThumbnailCache.loadDownsampledImage(from: url, maxPixelSize: 256), "Failed cover decode: \(pack.id)")
            if !pack.isBundled {
                let dl = try XCTUnwrap(pack.downloadURL, "Missing downloadURL for remote pack: \(pack.id)")
                XCTAssertTrue(dl.hasPrefix("https://"), "Expected HTTPS downloadURL for \(pack.id)")
                XCTAssertGreaterThan(pack.downloadSizeBytes ?? 0, 0, "Expected downloadSizeBytes for \(pack.id)")
                XCTAssertEqual(pack.sha256?.count, 64, "Expected 64-char SHA-256 for \(pack.id)")
            }
        }
        for icon in icons {
            XCTAssertTrue(icon.imagePath.hasSuffix(".webp"), "Expected WebP icon: \(icon.imagePath)")
            let pack = icon.packID.flatMap { packsByID[$0] }
            if pack?.isBundled ?? true {
                XCTAssertNotNil(storage.resolveIconURL(imagePath: icon.imagePath, isImported: false), "Missing bundled icon file: \(icon.id)")
            } else {
                let previewPath = try XCTUnwrap(icon.previewImagePath, "Missing previewImagePath for remote icon: \(icon.id)")
                XCTAssertTrue(previewPath.hasSuffix(".webp"), "Expected WebP preview: \(previewPath)")
                let previewURL = try XCTUnwrap(storage.resolveIconURL(imagePath: previewPath, isImported: false), "Missing preview file: \(icon.id)")
                XCTAssertNotNil(ThumbnailCache.loadDownsampledImage(from: previewURL, maxPixelSize: 256), "Failed preview decode: \(icon.id)")
            }
        }

        let sample = try XCTUnwrap(icons.first(where: { $0.id == "minimal-slate" }))
        let sampleURL = try XCTUnwrap(storage.resolveIconURL(imagePath: sample.imagePath, isImported: false))
        let loaded = try XCTUnwrap(processor.loadFullImage(from: sampleURL))
        let rep = try XCTUnwrap(loaded.representations.first)
        XCTAssertEqual(rep.pixelsWide, 1024)
        XCTAssertEqual(rep.pixelsHigh, 1024)

        let folderURL = tempRoot.appendingPathComponent("WebPTarget", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        let iconManager = IconManager(imageProcessor: processor)
        _ = try iconManager.applyIcon(from: sampleURL, to: folderURL, backupsDirectory: storage.backupsURL)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))
    }

    func testUpdateVersionComparison() {
        XCTAssertTrue(UpdateManager.isNewerVersion("1.1.0", than: "1.0.0"))
        XCTAssertTrue(UpdateManager.isNewerVersion("1.0.1", than: "1.0.0"))
        XCTAssertFalse(UpdateManager.isNewerVersion("1.0.0", than: "1.0.0"))
        XCTAssertFalse(UpdateManager.isNewerVersion("0.9.9", than: "1.0.0"))
    }

    func testCustomImageComposerRendersAllModes() throws {
        let processor = ImageProcessor()
        let srcURL = tempRoot.appendingPathComponent("art.png")
        let outDir = tempRoot.appendingPathComponent("Composed", isDirectory: true)
        try makeTestPNG(at: srcURL, color: .systemPink, size: 400)

        for mode in CustomImageFitMode.allCases {
            var cfg = CustomImageEditConfig()
            cfg.mode = mode
            cfg.offsetX = 0.08
            cfg.offsetY = -0.05
            cfg.scale = 1.2
            cfg.rotationDegrees = 12
            let saved = try processor.renderCustomComposition(
                sourceURL: srcURL,
                config: cfg,
                outputDirectory: outDir,
                preferredName: "Custom-\(mode.rawValue)"
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: saved.savedURL.path))
            XCTAssertEqual(saved.displayName, "Custom-\(mode.rawValue)")
            let img = try XCTUnwrap(NSImage(contentsOf: saved.savedURL))
            XCTAssertEqual(Int(img.size.width), 1024)
            XCTAssertEqual(Int(img.size.height), 1024)
        }
    }

    func testCustomIconRendererGeneratesAllTypesAndPersistsSubtypes() throws {
        let outDir = tempRoot.appendingPathComponent("CustomTypes", isDirectory: true)
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportCustom", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)

        let kinds: [(CustomIconKind, CustomTextureStyle)] = [
            (.symbol, .smooth),
            (.emoji, .leather),
            (.monogram, .denim),
            (.color, .carbon),
        ]
        for (kind, tex) in kinds {
            var spec = CustomFolderSpec()
            spec.kind = kind
            spec.texture = tex
            spec.emojiText = "🚀"
            spec.monogramText = "MEDIA"
            let saved = try CustomIconRenderer.saveCustomFolderPNG(
                spec: spec,
                outputDirectory: outDir,
                preferredName: "Test \(kind.rawValue)"
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: saved.savedURL.path))
            let icon = repo.addCustomIcon(name: saved.displayName, subtype: kind.rawValue, savedURL: saved.savedURL)
            XCTAssertEqual(icon.category, "Custom")
            XCTAssertEqual(icon.customSubtype, kind.rawValue)
            XCTAssertTrue(icon.isImported)
        }

        let all = repo.fetchIcons()
        XCTAssertEqual(all.count, 4)

        let copy = try XCTUnwrap(repo.duplicateCustomIcon(all[0]))
        XCTAssertEqual(copy.category, "Custom")
        XCTAssertTrue(copy.name.hasSuffix("Copy"))
        XCTAssertEqual(repo.fetchIcons().count, 5)
    }

    // MARK: - Appearance Switching

    func testAppearanceManagerResetsToSystemFromLightAndDark() throws {
        struct ColorSchemeProbe: View {
            @Environment(\.colorScheme) private var colorScheme
            let onUpdate: (ColorScheme) -> Void

            var body: some View {
                Color.clear
                    .frame(width: 40, height: 40)
                    .onAppear { onUpdate(colorScheme) }
                    .onChange(of: colorScheme) { _, newValue in onUpdate(newValue) }
            }
        }

        let suiteName = "com.foldermint.tests.appearance.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let previousAppearance = NSApp.appearance
        defer { NSApp.appearance = previousAppearance }

        NSApp.appearance = nil
        let systemMatch = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
        let expectedSystemScheme: ColorScheme = systemMatch == .darkAqua ? .dark : .light

        var observedScheme: ColorScheme?
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 80, height: 80),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = NSHostingView(rootView: ColorSchemeProbe { observedScheme = $0 })
        window.orderFront(nil)

        func pumpRunLoop() {
            for _ in 0..<5 {
                RunLoop.main.run(until: Date().addingTimeInterval(0.03))
            }
        }

        let manager = AppearanceManager(defaults: defaults)
        XCTAssertEqual(manager.appearance, .system)
        manager.applyToApplication()
        pumpRunLoop()
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, expectedSystemScheme)

        // Light -> System
        manager.appearance = .light
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.light.rawValue)
        XCTAssertEqual(NSApp.appearance?.name, .aqua)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, .light)

        manager.appearance = .system
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.system.rawValue)
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), systemMatch)
        XCTAssertEqual(observedScheme, expectedSystemScheme)

        // Dark -> System
        manager.appearance = .dark
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.dark.rawValue)
        XCTAssertEqual(NSApp.appearance?.name, .darkAqua)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, .dark)

        manager.appearance = .system
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.system.rawValue)
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), systemMatch)
        XCTAssertEqual(observedScheme, expectedSystemScheme)
    }

    // MARK: - Bulk AI Categorization (First-Level Only)

    func testScanFirstLevelSubfoldersIgnoresNestedPackagesHiddenFilesAndSymlinks() throws {
        let fm = FileManager.default
        let parent = tempRoot.appendingPathComponent("Workspace", isDirectory: true)
        let alpha = parent.appendingPathComponent("Alpha", isDirectory: true)
        let nested = alpha.appendingPathComponent("NestedChild", isDirectory: true)
        let beta = parent.appendingPathComponent("Beta", isDirectory: true)
        let hiddenDir = parent.appendingPathComponent(".hidden", isDirectory: true)
        let appBundle = parent.appendingPathComponent("Sample.app", isDirectory: true)
        let xcodeProj = parent.appendingPathComponent("Demo.xcodeproj", isDirectory: true)
        let outside = tempRoot.appendingPathComponent("Outside", isDirectory: true)
        let symlink = parent.appendingPathComponent("LinkedFolder")
        let regularFile = parent.appendingPathComponent("notes.txt")

        for dir in [alpha, nested, beta, hiddenDir, appBundle, xcodeProj, outside] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        try fm.createSymbolicLink(at: symlink, withDestinationURL: outside)
        try "hello".write(to: regularFile, atomically: true, encoding: .utf8)

        // Direct file in Alpha vs nested file ONLY inside Alpha/NestedChild; numeric extension ".1" is ignored.
        try "print(1)".write(to: alpha.appendingPathComponent("main.swift"), atomically: true, encoding: .utf8)
        try "ver".write(to: alpha.appendingPathComponent("tool.1"), atomically: true, encoding: .utf8)
        try "deep".write(to: nested.appendingPathComponent("secret.mp4"), atomically: true, encoding: .utf8)

        let scanned = try FolderCategorizer.scanFirstLevelSubfolders(in: parent)
        XCTAssertEqual(scanned.map(\.name), ["Alpha", "Beta"])

        let alphaSnap = try XCTUnwrap(scanned.first(where: { $0.name == "Alpha" }))
        // Alpha contains main.swift + tool.1 + NestedChild (3 direct entries), ignoring ".1" and nested ".mp4".
        XCTAssertEqual(alphaSnap.directItemCount, 3)
        XCTAssertEqual(alphaSnap.topExtensions, ["swift"])
        XCTAssertFalse(alphaSnap.topExtensions.contains("mp4"))
        XCTAssertFalse(alphaSnap.topExtensions.contains("1"))
        XCTAssertFalse(alphaSnap.hasExistingCustomIcon)
        XCTAssertTrue(alphaSnap.isValid)
    }

    func testSmartRulesClassifiesByNameContentsAndWordBoundaries() {
        func makeSnap(name: String, exts: [String] = [], files: [String] = []) -> FirstLevelFolderSnapshot {
            FirstLevelFolderSnapshot(
                id: "/tmp/\(name)",
                url: URL(fileURLWithPath: "/tmp/\(name)"),
                name: name,
                directItemCount: max(exts.count, files.count),
                topExtensions: exts,
                sampleFileNames: files,
                hasExistingCustomIcon: false,
                isValid: true,
                validationMessage: nil
            )
        }

        // Name-based classification (source == .folderName)
        let invoices = FolderCategorizer.classifyWithRules(makeSnap(name: "Invoices"))
        XCTAssertEqual(invoices.category, .finance)
        XCTAssertEqual(invoices.source, .folderName)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Vacation Photos")).category, .photos)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Podcasts")).category, .audio)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Recipes")).category, .food)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Workouts")).category, .fitness)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "University Notes")).category, .study)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Old Backups")).category, .archive)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Installers", exts: ["dmg"])).category, .archive)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "coverage-dashboard", exts: ["css", "html", "js"])).category, .developer)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "shadi-invites")).category, .personal)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Client Contracts")).category, .work)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Art")).category, .design)

        // Word-boundary safety: "Party" must NOT match "Art" (.design)
        XCTAssertEqual(FolderCategorizer.classifyWithRules(makeSnap(name: "Party")).category, .personal)

        // Direct first-level contents classification for generic folder names
        XCTAssertEqual(
            FolderCategorizer.classifyWithRules(makeSnap(name: "ProjectX", exts: ["swift", "json"], files: ["Package.swift", "main.swift"])).category,
            .developer
        )
        let stuffVideo = FolderCategorizer.classifyWithRules(makeSnap(name: "Stuff", exts: ["mp4", "mov"]))
        XCTAssertEqual(stuffVideo.category, .video)
        XCTAssertEqual(stuffVideo.source, .smartRules)
        XCTAssertEqual(
            FolderCategorizer.classifyWithRules(makeSnap(name: "Folder1", exts: ["mp3", "flac"])).category,
            .audio
        )
        XCTAssertEqual(
            FolderCategorizer.classifyWithRules(makeSnap(name: "Misc")).category,
            .archive
        )
        XCTAssertEqual(
            FolderCategorizer.classifyWithRules(makeSnap(name: "Zzz")).category,
            .other
        )
    }

    func testBulkIconMatchingRespectsAvailabilityAndCategoryRendererProduces1024PNG() throws {
        let candidates: [BulkIconCandidate] = [
            BulkIconCandidate(id: "minimal-code", name: "Code", category: "Minimal", packID: "pack-minimal", isImported: false, isLocallyAvailable: true),
            BulkIconCandidate(id: "minimal-archive", name: "Archive", category: "Minimal", packID: "pack-minimal", isImported: false, isLocallyAvailable: true),
            BulkIconCandidate(id: "work-invoices", name: "Invoices", category: "Work & Office", packID: "pack-work-office", isImported: false, isLocallyAvailable: false),
            BulkIconCandidate(id: "food-recipes", name: "Recipes", category: "Food & Kitchen", packID: "pack-food-kitchen", isImported: false, isLocallyAvailable: false),
            BulkIconCandidate(id: "creator-video", name: "Video Edit", category: "Creator", packID: "pack-creator", isImported: false, isLocallyAvailable: false),
            BulkIconCandidate(id: "creator-photo", name: "Raw Photos", category: "Creator", packID: "pack-creator", isImported: false, isLocallyAvailable: false),
        ]

        // Available-only mode must NOT pick remote undownloaded icons.
        XCTAssertNil(FolderCategorizer.assignIconID(for: .finance, folderName: "Invoices", candidates: candidates, availableOnly: true))
        XCTAssertNil(FolderCategorizer.assignIconID(for: .food, folderName: "Recipes", candidates: candidates, availableOnly: true))
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .developer, folderName: "MyApp", candidates: candidates, availableOnly: true), "minimal-code")

        // Full-catalog mode picks exact folder name match and correct photo icon (not video clapperboard).
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .finance, folderName: "Invoices", candidates: candidates, availableOnly: false), "work-invoices")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .food, folderName: "Recipes", candidates: candidates, availableOnly: false), "food-recipes")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .photos, folderName: "Screenshots", candidates: candidates, availableOnly: false), "creator-photo")

        // Every preferredIconID across all categories must exist in the bundled catalog.json.
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportPreferredIDs", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        repo.seedBundledCatalogIfNeeded()
        let allCatalogIDs = Set(repo.fetchIcons().map(\.id))
        for category in BulkFolderCategory.allCases {
            for iconID in category.preferredIconIDs {
                XCTAssertTrue(allCatalogIDs.contains(iconID), "Missing catalog icon ID '\(iconID)' for category \(category.rawValue)")
            }
        }

        // Cohesive category renderer outputs a valid 1024x1024 PNG and reuses cached file.
        let outDir = tempRoot.appendingPathComponent("BulkCategoryIcons", isDirectory: true)
        let url1 = try FolderCategorizer.ensureCategoryIconPNG(category: .developer, texture: .smooth, outputDirectory: outDir)
        let url2 = try FolderCategorizer.ensureCategoryIconPNG(category: .developer, texture: .smooth, outputDirectory: outDir)
        XCTAssertEqual(url1.path, url2.path)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url1.path))
        let image = try XCTUnwrap(NSImage(contentsOf: url1))
        XCTAssertEqual(Int(image.size.width), 1024)
        XCTAssertEqual(Int(image.size.height), 1024)
    }

    func testBulkApplyRecordSupportsNilIconIDAndKeepsBackupSafety() throws {
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportBulk", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        let folder = tempRoot.appendingPathComponent("DevFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let iconURL = try FolderCategorizer.ensureCategoryIconPNG(category: .developer, texture: .leather, outputDirectory: storage.bulkCategoryIconsURL)
        let item = repo.recordSuccessfulBulkApply(
            folderURL: folder,
            bookmark: nil,
            appliedIcon: nil,
            resolvedIconURL: iconURL,
            hadPreviousCustomIcon: false,
            newBackupURL: nil
        )
        XCTAssertNil(item.appliedIconID)
        XCTAssertEqual(item.appliedImagePath, iconURL.path)
        XCTAssertFalse(item.hadPreviousCustomIcon)
        XCTAssertEqual(repo.fetchFolderItems().count, 1)
    }

    func testIconPresetsAreValidHaveTagsAndEveryCatalogIconIsTagged() throws {
        // 40-60 curated presets with unique IDs, tags, and real macOS SF Symbols.
        let presets = FolderCategorizer.iconPresets
        XCTAssertGreaterThanOrEqual(presets.count, 40)
        XCTAssertEqual(Set(presets.map(\.id)).count, presets.count, "Duplicate preset IDs found")
        for preset in presets {
            XCTAssertFalse(preset.tags.isEmpty, "Preset \(preset.id) is missing tags")
            XCTAssertNotNil(
                NSImage(systemSymbolName: preset.sfSymbol, accessibilityDescription: nil),
                "Invalid SF Symbol '\(preset.sfSymbol)' on preset \(preset.id)"
            )
        }

        // Folder-specific preset selection
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .archive, folderName: "Installers", extensions: ["dmg"]), "preset-arch-installers")
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .archive, folderName: "slackdump_macOS_x86_64", extensions: []), "preset-arch-backup")
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .photos, folderName: "Screenshots", extensions: ["png"]), "preset-photos-screenshots")
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .developer, folderName: "coverage-dashboard", extensions: ["css", "html", "js"]), "preset-dev-web")
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .finance, folderName: "Invoices", extensions: ["pdf"]), "preset-fin-invoices")
        XCTAssertEqual(FolderCategorizer.assignPresetID(for: .personal, folderName: "shadi-invites", extensions: []), "preset-personal-events")

        // Every bundled/remote catalog icon carries semantic tags and related lookup ranks Finance icons first.
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportTags", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        repo.seedBundledCatalogIfNeeded()
        let icons = repo.fetchIcons()
        XCTAssertEqual(icons.count, 370)
        for icon in icons {
            XCTAssertFalse(icon.tags.isEmpty, "Catalog icon \(icon.id) is missing tags")
        }

        let candidates = icons.map {
            BulkIconCandidate(
                id: $0.id,
                name: $0.name,
                category: $0.category,
                packID: $0.packID,
                tags: $0.tags,
                isImported: $0.isImported,
                isLocallyAvailable: true
            )
        }
        // Real bundled Folder Types icons match accurately by folder type, name, tags, and compound name.
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .archive, folderName: "Installers", candidates: candidates, availableOnly: true), "ft-installers")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .archive, folderName: "Archives", candidates: candidates, availableOnly: true), "ft-archives")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .archive, folderName: "slackdump_macOS_x86_64", candidates: candidates, availableOnly: true), "ft-backups")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .photos, folderName: "Screenshots", candidates: candidates, availableOnly: true), "ft-screenshots")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .developer, folderName: "coverage-dashboard", candidates: candidates, availableOnly: true), "ft-web-dashboard")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .finance, folderName: "Invoices", candidates: candidates, availableOnly: true), "ft-invoices")
        XCTAssertEqual(FolderCategorizer.assignIconID(for: .personal, folderName: "shadi-invites", candidates: candidates, availableOnly: true), "ft-events")

        let relatedFinance = FolderCategorizer.relatedLibraryIconIDs(for: .finance, folderName: "Finance", candidates: candidates)
        XCTAssertTrue(relatedFinance.prefix(6).contains("ft-finance"))
        XCTAssertTrue(relatedFinance.prefix(6).contains("ft-invoices"))
        XCTAssertTrue(relatedFinance.prefix(6).contains("work-finance"))
        XCTAssertFalse(relatedFinance.prefix(6).contains("ft-gaming"))

        // Preset PNG renders at 1024x1024.
        let installerPreset = try XCTUnwrap(FolderCategorizer.preset(for: "preset-arch-installers"))
        let presetURL = try FolderCategorizer.ensurePresetIconPNG(preset: installerPreset, texture: .smooth, outputDirectory: storage.bulkCategoryIconsURL)
        let img = try XCTUnwrap(NSImage(contentsOf: presetURL))
        XCTAssertEqual(Int(img.size.width), 1024)
        XCTAssertEqual(Int(img.size.height), 1024)
    }

    func testBulkSortSessionRunsInBackgroundAndSetsUnreadReadyBadge() async throws {
        let fm = FileManager.default
        let parent = tempRoot.appendingPathComponent("BgParent", isDirectory: true)
        let invoices = parent.appendingPathComponent("Invoices", isDirectory: true)
        let photos = parent.appendingPathComponent("Photos", isDirectory: true)
        try fm.createDirectory(at: invoices, withIntermediateDirectories: true)
        try fm.createDirectory(at: photos, withIntermediateDirectories: true)

        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportBg", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        let appState = AppState(repository: repo)

        let session = appState.bulkSort
        session.preferAppleIntelligence = false
        session.markHidden()
        session.selectParentFolder(parent)

        // Wait for background preview scan to finish.
        for _ in 0..<40 where session.isPreviewScanning {
            try await Task.sleep(for: .milliseconds(25))
        }
        XCTAssertFalse(session.isPreviewScanning)
        XCTAssertEqual(session.scannedSnapshots.map(\.name), ["Invoices", "Photos"])

        session.startScanAndClassify(appState: appState)
        for _ in 0..<40 where session.isAnalyzing {
            try await Task.sleep(for: .milliseconds(25))
        }
        XCTAssertFalse(session.isAnalyzing)
        XCTAssertEqual(session.analyzeCompletedCount, 2)
        XCTAssertEqual(session.analyzeTotalCount, 2)
        XCTAssertEqual(session.analyzeProgress, 1.0)
        XCTAssertEqual(session.currentStep, 2)
        XCTAssertEqual(session.planItems.count, 2)
        XCTAssertTrue(session.hasReadyReview)
        XCTAssertEqual(session.sidebarBadgeText, "Ready")

        // Verify zero fake progress while count is 0 during an active phase.
        session.isAnalyzing = true
        session.analyzeCompletedCount = 0
        session.analyzeTotalCount = 10
        XCTAssertNil(session.sidebarProgressValue)
        XCTAssertEqual(session.sidebarBadgeText, "0/10")
        session.analyzeCompletedCount = 4
        XCTAssertEqual(session.sidebarProgressValue, 0.4)
        XCTAssertEqual(session.sidebarBadgeText, "4/10")
        session.isAnalyzing = false

        session.markViewed()
        XCTAssertFalse(session.hasReadyReview)
        XCTAssertNil(session.sidebarBadgeText)

        // Quick-cycling a related icon chooses a different related choice and skips sibling icon duplicates.
        let photosItem = try XCTUnwrap(session.planItems.first(where: { $0.snapshot.name == "Photos" }))
        let beforeChoice = session.effectiveIconChoice(for: photosItem)
        let cycled = try XCTUnwrap(session.cycleRelatedIcon(for: photosItem.id, appState: appState))
        XCTAssertNotEqual(cycled, beforeChoice)
        XCTAssertTrue(session.relatedIconChoices(for: photosItem, appState: appState).contains(cycled))

        session.resetForAnotherFolder()
        XCTAssertNil(session.parentFolderURL)
        XCTAssertTrue(session.planItems.isEmpty)
        XCTAssertEqual(session.currentStep, 1)
    }

    func testUpdateManifestResolvesEditionZipAndFallbackDMG() throws {
        let slimSHA = String(repeating: "a", count: 64)
        let fullSHA = String(repeating: "b", count: 64)
        let dualJSON = """
        {
          "version": "1.2.0",
          "notes": "In-app zip update.",
          "downloadURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.dmg",
          "sha256": "\(slimSHA)",
          "zipURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.zip",
          "zipSHA256": "\(slimSHA)",
          "zipSizeBytes": 27000000,
          "editions": {
            "slim": {
              "fileName": "FolderMint-1.2.0.dmg",
              "downloadURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.dmg",
              "sha256": "\(slimSHA)",
              "sizeBytes": 29000000,
              "zipFileName": "FolderMint-1.2.0.zip",
              "zipURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.zip",
              "zipSHA256": "\(slimSHA)",
              "zipSizeBytes": 27000000
            },
            "full": {
              "fileName": "FolderMint-1.2.0-Full.dmg",
              "downloadURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0-Full.dmg",
              "sha256": "\(fullSHA)",
              "sizeBytes": 150000000,
              "zipFileName": "FolderMint-1.2.0-Full.zip",
              "zipURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0-Full.zip",
              "zipSHA256": "\(fullSHA)",
              "zipSizeBytes": 148000000
            }
          }
        }
        """
        let dualManifest = try JSONDecoder().decode(UpdateManifest.self, from: Data(dualJSON.utf8))

        let slimPayload = try XCTUnwrap(UpdateManager.resolveAvailableUpdate(from: dualManifest, currentVersion: "1.1.0", edition: .slim))
        XCTAssertTrue(slimPayload.supportsInAppUpdate)
        XCTAssertEqual(slimPayload.zipURL?.lastPathComponent, "FolderMint-1.2.0.zip")
        XCTAssertEqual(slimPayload.zipSHA256, slimSHA)
        XCTAssertEqual(slimPayload.zipSizeBytes, 27_000_000)

        let fullPayload = try XCTUnwrap(UpdateManager.resolveAvailableUpdate(from: dualManifest, currentVersion: "1.1.0", edition: .full))
        XCTAssertTrue(fullPayload.supportsInAppUpdate)
        XCTAssertEqual(fullPayload.zipURL?.lastPathComponent, "FolderMint-1.2.0-Full.zip")
        XCTAssertEqual(fullPayload.zipSHA256, fullSHA)
        XCTAssertEqual(fullPayload.zipSizeBytes, 148_000_000)

        // Same version returns nil (up to date).
        XCTAssertNil(UpdateManager.resolveAvailableUpdate(from: dualManifest, currentVersion: "1.2.0", edition: .slim))

        // Legacy manifest without zip fields still offers DMG fallback and disables in-app zip install.
        let legacyJSON = """
        {
          "version": "1.2.0",
          "notes": "Legacy manifest.",
          "downloadURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.dmg",
          "sha256": "\(slimSHA)"
        }
        """
        let legacyManifest = try JSONDecoder().decode(UpdateManifest.self, from: Data(legacyJSON.utf8))
        let legacyPayload = try XCTUnwrap(UpdateManager.resolveAvailableUpdate(from: legacyManifest, currentVersion: "1.1.0", edition: .slim))
        XCTAssertFalse(legacyPayload.supportsInAppUpdate)
        XCTAssertEqual(legacyPayload.fallbackDownloadURL?.lastPathComponent, "FolderMint-1.2.0.dmg")

        // Missing or invalid SHA-256 refuses in-app zip install.
        let badSHAJSON = """
        {
          "version": "1.2.0",
          "notes": "Missing checksum.",
          "downloadURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.dmg",
          "zipURL": "https://github.com/sahsisunny/foldermint/releases/download/v1.2.0/FolderMint-1.2.0.zip",
          "zipSHA256": "not-a-valid-sha"
        }
        """
        let badSHAManifest = try JSONDecoder().decode(UpdateManifest.self, from: Data(badSHAJSON.utf8))
        let badSHAPayload = try XCTUnwrap(UpdateManager.resolveAvailableUpdate(from: badSHAManifest, currentVersion: "1.1.0", edition: .slim))
        XCTAssertFalse(badSHAPayload.supportsInAppUpdate)
    }

    func testUpdateEditionDetectionAndZipBundleValidation() throws {
        let fm = FileManager.default

        // Detect full vs slim from catalog.json.
        let fullCatalogURL = tempRoot.appendingPathComponent("full-catalog.json")
        let fullCatalog = """
        { "version": 1, "packs": [{ "id": "p1", "name": "A", "description": "", "coverImagePath": "", "sortOrder": 1, "isBundled": true }], "icons": [] }
        """
        try Data(fullCatalog.utf8).write(to: fullCatalogURL)
        XCTAssertEqual(UpdateManager.detectCurrentEdition(catalogURL: fullCatalogURL), .full)

        let slimCatalogURL = tempRoot.appendingPathComponent("slim-catalog.json")
        let slimCatalog = """
        {
          "version": 1,
          "packs": [
            { "id": "p1", "name": "A", "description": "", "coverImagePath": "", "sortOrder": 1, "isBundled": true },
            { "id": "p2", "name": "B", "description": "", "coverImagePath": "", "sortOrder": 2, "isBundled": false }
          ],
          "icons": []
        }
        """
        try Data(slimCatalog.utf8).write(to: slimCatalogURL)
        XCTAssertEqual(UpdateManager.detectCurrentEdition(catalogURL: slimCatalogURL), .slim)

        // Build a minimal fake FolderMint.app, zip with ditto, extract, and validate.
        let srcRoot = tempRoot.appendingPathComponent("FakeRelease", isDirectory: true)
        let fakeApp = srcRoot.appendingPathComponent("FolderMint.app", isDirectory: true)
        let contentsDir = fakeApp.appendingPathComponent("Contents", isDirectory: true)
        try fm.createDirectory(at: contentsDir, withIntermediateDirectories: true)

        let plist: [String: Any] = [
            "CFBundleIdentifier": "com.foldermint.app",
            "CFBundleShortVersionString": "1.2.0",
            "CFBundleName": "FolderMint",
            "CFBundlePackageType": "APPL",
        ]
        let plistData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try plistData.write(to: contentsDir.appendingPathComponent("Info.plist"))

        let zipURL = tempRoot.appendingPathComponent("FolderMint-1.2.0.zip")
        let zipProc = Process()
        zipProc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        zipProc.arguments = ["-c", "-k", "--sequesterRsrc", "--keepParent", fakeApp.path, zipURL.path]
        try zipProc.run()
        zipProc.waitUntilExit()
        XCTAssertEqual(zipProc.terminationStatus, 0)

        let sha = try UpdateManager.computeFileSHA256(at: zipURL)
        XCTAssertEqual(sha.count, 64)

        let extractDir = tempRoot.appendingPathComponent("Extracted", isDirectory: true)
        let extractedApp = try UpdateManager.extractAndLocateApp(zipURL: zipURL, into: extractDir)
        XCTAssertEqual(extractedApp.lastPathComponent, "FolderMint.app")

        XCTAssertNoThrow(try UpdateManager.validateExtractedApp(
            at: extractedApp,
            expectedBundleID: "com.foldermint.app",
            expectedVersion: "1.2.0",
            verifyCodeSignature: false
        ))

        XCTAssertThrowsError(try UpdateManager.validateExtractedApp(
            at: extractedApp,
            expectedBundleID: "com.other.app",
            expectedVersion: "1.2.0",
            verifyCodeSignature: false
        ))

        XCTAssertThrowsError(try UpdateManager.validateExtractedApp(
            at: extractedApp,
            expectedBundleID: "com.foldermint.app",
            expectedVersion: "1.3.0",
            verifyCodeSignature: false
        ))
    }
}
