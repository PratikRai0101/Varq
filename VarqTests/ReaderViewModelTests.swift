import AppKit
import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import Varq

@MainActor
struct ReaderViewModelTests {
    @Test func readerCloseReportsPrivateCopyCleanupFailures() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let managed = directory.appendingPathComponent("book.epub")
        let key = SymmetricKey(size: .bits256)
        try PrivateBookCryptoService().encrypt(Data("private text".utf8), using: key).write(to: managed)
        let book = book()
        book.isPrivate = true
        let manager = FailingSessionCleanupFileManager()
        let storage = ReaderSessionStorageService(rootDirectory: directory.appendingPathComponent("ReaderSessions"), fileManager: manager)
        let session = PrivateBookSessionService(keyStore: FakeSessionKeyStore(key: key, bookID: book.id), storage: storage)
        let copy = try session.readerURL(for: book, managedFileURL: managed)
        let renderer = FakeBookRenderer(locator: try epubLocator(progression: 0))
        let viewModel = ReaderViewModel(book: book, bookURL: managed, renderer: renderer, initialReadingAppearance: ReadingAppearance(pageTone: .light), privateBookSessionService: session)
        await viewModel.open()
        manager.failingPath = copy.deletingLastPathComponent().path

        await viewModel.close()

        #expect(renderer.didClose)
        #expect(viewModel.errorMessage == SessionCleanupTestError.denied.localizedDescription)
        #expect(FileManager.default.fileExists(atPath: copy.path))
        manager.failingPath = nil
        try session.closeSession()
    }

    @Test func cancellingTouchIDReportsACancelledReaderInsteadOfAnError() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let book = book()
        book.isPrivate = true
        let keyStore = FakeSessionKeyStore(key: SymmetricKey(size: .bits256), bookID: book.id)
        keyStore.retrievalError = PrivateBookKeyStoreError.authenticationCancelled
        let session = PrivateBookSessionService(
            keyStore: keyStore,
            storage: ReaderSessionStorageService(rootDirectory: directory.appendingPathComponent("ReaderSessions"))
        )
        let viewModel = ReaderViewModel(
            book: book,
            bookURL: directory.appendingPathComponent("book.epub"),
            renderer: FakeBookRenderer(locator: try epubLocator(progression: 0)),
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: session
        )

        await viewModel.open()

        #expect(viewModel.openState == .cancelled)
        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.currentLocator == nil)
    }

    @Test func theShelfStaysAsItWasUntilTheCoverHasLanded() async throws {
        let container = try ModelContainer(
            for: Book.self, BookCollection.self, ReadingProgress.self, Highlight.self, ReadingNote.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let book = book()
        context.insert(book)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: FakeBookRenderer(locator: try epubLocator(progression: 0)))
        viewModel.configurePersistence(using: context)
        viewModel.isSavingHeld = true
        await viewModel.open()
        #expect(viewModel.openState == .open)
        #expect(book.readingProgress == nil)
        viewModel.isSavingHeld = false
        #expect(book.readingProgress != nil)
    }

    @Test func aPageUnderTheFingerIsSavedOnlyOnceItStays() async throws {
        let first = try epubLocator(progression: 0), second = try epubLocator(progression: 0.5)
        let renderer = FakeBookRenderer(locator: first, advancedLocator: second)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)
        await viewModel.open()

        #expect(await viewModel.holdTurn(.forward))
        #expect(renderer.currentLocator == second)
        #expect(viewModel.currentLocator == first && viewModel.progress == 0)
        // What stands around the page belongs to the one that shows.
        #expect(viewModel.furniture.progress == 0.5)
        await viewModel.endTurn(isKept: false)
        #expect(viewModel.furniture.progress == 0)
        #expect(renderer.currentLocator == first)
        #expect(viewModel.pagesTurned == 0 && viewModel.progress == 0)

        #expect(await viewModel.holdTurn(.forward))
        await viewModel.endTurn(isKept: true)
        #expect(viewModel.currentLocator == second)
        #expect(viewModel.pagesTurned == 1 && viewModel.progress == 0.5)
    }

    @Test func thereIsNoPageToHoldAtTheStartOfTheBook() async throws {
        let first = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: first)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)
        await viewModel.open()
        #expect(await !viewModel.holdTurn(.backward))
        await viewModel.endTurn(isKept: true)
        #expect(viewModel.currentLocator == first && viewModel.pagesTurned == 0)
    }

    @Test func opensAndPublishesTheRendererLocator() async throws {
        let initialLocator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: initialLocator)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)

        await viewModel.open()

        #expect(viewModel.currentLocator == initialLocator)
        #expect(viewModel.errorMessage == nil)
    }

    @Test func appliesTheInjectedReadingDefaultsWhenOpening() async throws {
        let locator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: locator)
        let expectedAppearance = ReadingAppearance(
            pageTone: .dark,
            fontFamily: .newYork,
            fontSize: 20,
            lineHeight: 1.7,
            horizontalMargin: 40
        )
        let settingsStore = ReaderTestSettingsStore(
            settings: AppSettings(defaultReadingAppearance: expectedAppearance)
        )
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: renderer,
            settingsStore: settingsStore,
            privateBookSessionService: PrivateBookSessionService()
        )

        await viewModel.open()

        #expect(viewModel.readingAppearance == expectedAppearance)
        #expect(renderer.updatedAppearance == expectedAppearance)
    }

    @Test func recordsTheInitialLocatorWhenOpening() async throws {
        let initialLocator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: initialLocator)
        let context = try modelContext()
        let book = book()
        context.insert(book)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.open()

        let locatorData = try #require(book.readingProgress?.locatorData)
        #expect(try JSONDecoder().decode(BookLocator.self, from: locatorData) == initialLocator)
        #expect(book.readingProgress?.percentComplete == 0)
    }

    @Test func persistsTheRendererOverallProgress() async throws {
        let initialLocator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: initialLocator, reportedProgressFraction: 0.4)
        let context = try modelContext()
        let book = book()
        context.insert(book)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.open()

        #expect(book.readingProgress?.percentComplete == 0.4)
    }

    @Test func remembersThePageAndChapterForTheLibrary() async throws {
        let container = try ModelContainer(for: Book.self, ReadingProgress.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let book = Book(title: "Book", author: "A", libraryRelativePath: "book.epub", contentHash: "h", format: .epub)
        context.insert(book)
        let renderer = FakeBookRenderer(
            locator: try BookLocator(format: .epub, spineIndex: 0, resourceHref: "chapter.xhtml", progression: 0.25)
        )
        let viewModel = ReaderViewModel(book: book, bookURL: URL(fileURLWithPath: "/tmp/book.epub"), renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.open()

        #expect(viewModel.currentChapterTitle == "Chapter 1")
        #expect(viewModel.timeLeftLabel == nil)
        let progress = try #require(book.readingProgress)
        #expect(progress.currentPage == 5)
        #expect(progress.pageCount == 20)
        #expect(progress.chapterTitle == "Chapter 1")
    }

    @Test func persistsTheLocatorAfterNavigation() async throws {
        let initialLocator = try epubLocator(progression: 0)
        let advancedLocator = try epubLocator(progression: 0.5)
        let renderer = FakeBookRenderer(locator: initialLocator, advancedLocator: advancedLocator)
        let context = try modelContext()
        let book = book()
        context.insert(book)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.open()
        await viewModel.goForward()

        let persistedData = try #require(book.readingProgress?.locatorData)
        #expect(try JSONDecoder().decode(BookLocator.self, from: persistedData) == advancedLocator)
    }

    @Test func updatesTheRendererWithReadingAppearanceChanges() async throws {
        let locator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)

        await viewModel.setPageTone(.dark)
        await viewModel.setComicReadingDirection(.rightToLeft)
        await viewModel.setComicPageLayout(.dualPage)
        await viewModel.setComicPageFit(.fitHeight)
        await viewModel.setFontSize(ReadingAppearance.maximumFontSize)
        await viewModel.setLineSpacing(.airy)
        await viewModel.setHorizontalMargin(ReadingAppearance.maximumHorizontalMargin)
        await viewModel.setFontFamily(.newYork)

        #expect(viewModel.readingAppearance.pageTone == .dark)
        #expect(viewModel.readingAppearance.comicReadingDirection == .rightToLeft)
        #expect(viewModel.readingAppearance.comicPageLayout == .dualPage)
        #expect(viewModel.readingAppearance.comicPageFit == .fitHeight)
        #expect(viewModel.readingAppearance.fontSize == ReadingAppearance.maximumFontSize)
        #expect(viewModel.readingAppearance.lineHeight == ReadingLineSpacing.airy.lineHeight)
        #expect(viewModel.readingAppearance.horizontalMargin == ReadingAppearance.maximumHorizontalMargin)
        #expect(viewModel.readingAppearance.fontFamily == .newYork)
        #expect(renderer.updatedAppearance == viewModel.readingAppearance)
    }

    @Test func remembersTheAppearanceChosenForOneBook() async throws {
        let locator = try epubLocator(progression: 0)
        let first = book()
        let viewModel = ReaderViewModel(book: first, bookURL: bookURL, renderer: FakeBookRenderer(locator: locator))
        await viewModel.open()
        #expect(first.readingAppearanceData == nil)

        await viewModel.followAppearance(isDark: true, nightStyle: .black)
        #expect(viewModel.readingAppearance.nightStyle == .black)
        #expect(first.readingAppearanceData == nil)

        await viewModel.setPageTone(.dark)
        await viewModel.setFontSize(24)

        let reopened = ReaderViewModel(book: first, bookURL: bookURL, renderer: FakeBookRenderer(locator: locator))
        #expect(reopened.readingAppearance.pageTone == .dark)
        #expect(reopened.readingAppearance.fontSize == 24)
        let other = ReaderViewModel(book: book(), bookURL: bookURL, renderer: FakeBookRenderer(locator: locator))
        #expect(other.readingAppearance.fontSize == ReadingAppearance.defaultFontSize)
    }

    @Test func theAppsEinkLookCoversEveryBookWithoutChangingIt() async throws {
        let locator = try epubLocator(progression: 0)
        let first = book()
        let viewModel = ReaderViewModel(book: first, bookURL: bookURL, renderer: FakeBookRenderer(locator: locator))
        await viewModel.open()
        await viewModel.setPageTone(.sepia)
        let saved = first.readingAppearanceData

        await viewModel.followAppearance(isDark: false, nightStyle: .indigo, isEink: true)
        #expect(viewModel.isEink)
        #expect(viewModel.readingAppearance.palette == .palette(for: .eink, nightStyle: .indigo))
        #expect(first.readingAppearanceData == saved)

        await viewModel.followAppearance(isDark: false, nightStyle: .indigo)
        #expect(!viewModel.isEink)
        #expect(viewModel.readingAppearance.pageTone == .sepia)

        await viewModel.setPageTone(.eink)
        #expect(viewModel.isEink)
        #expect(ReaderViewModel(book: first, bookURL: bookURL, renderer: FakeBookRenderer(locator: locator)).isEink)
    }

    @Test func reflowsTheRendererWhenTheReaderViewportChanges() async throws {
        let locator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)

        await viewModel.open()
        await viewModel.updateReaderViewport()

        #expect(renderer.viewportUpdateCount == 1)
        #expect(viewModel.currentLocator == locator)
    }

    @Test func publishesWhyReadingAidsAreUnavailable() async throws {
        let locator = try epubLocator(progression: 0)
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.unavailable(.appleIntelligenceDisabled)),
            responder: ReaderTestAIAssistantResponder(response: "Unused")
        )
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: FakeBookRenderer(locator: locator),
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant
        )

        await viewModel.requestReadingAid(.chapterRecap)

        #expect(viewModel.intelligenceUnavailableReason == .appleIntelligenceDisabled)
    }

    @Test func createsAPersistedHighlightFromTheRendererSelection() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let renderer = FakeBookRenderer(locator: locator, selectedAnchor: anchor)
        let context = try modelContext()
        let book = book()
        context.insert(book)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        let createdHighlight = await viewModel.createHighlight(color: .saffron)

        let highlight = try #require(createdHighlight)
        #expect(book.highlights.first === highlight)
        #expect(highlight.selectedText == "selected")
        #expect(highlight.colorTag == HighlightColorTag.saffron.rawValue)
        #expect(try JSONDecoder().decode(TextHighlightAnchor.self, from: highlight.locatorData) == anchor)
        #expect(renderer.renderedHighlightIDs == [[highlight.id]])
    }

    @Test func generatesAReadingAidFromTheCurrentSelection() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 0,
            endOffset: 8,
            quote: TextQuoteSelector(exact: "A passage")
        )
        let renderer = FakeBookRenderer(locator: locator, selectedAnchor: anchor)
        let responder = ReaderTestAIAssistantResponder(response: "An explanation")
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: responder
        )
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant
        )

        await viewModel.requestReadingAid(.explain)

        #expect(viewModel.generatedReadingAid?.kind == .explain)
        #expect(viewModel.generatedReadingAid?.text == "An explanation")
        #expect(await responder.prompts.count == 1)
    }

    @Test func loadsTheEpubTableOfContents() async throws {
        let locator = try epubLocator(progression: 0)
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: FakeBookRenderer(locator: locator),
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService()
        )

        await viewModel.loadTableOfContents()

        #expect(viewModel.tableOfContents.map(\.title) == ["Chapter 1"])
    }

    @Test func generatesAChapterRecapFromTheCurrentEpubChapter() async throws {
        let locator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: locator, chapterText: "Chapter text")
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: ReaderTestAIAssistantResponder(response: "Chapter recap")
        )
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant
        )
        await viewModel.open()

        await viewModel.requestReadingAid(.chapterRecap)

        #expect(viewModel.generatedReadingAid?.kind == .chapterRecap)
        #expect(viewModel.generatedReadingAid?.text == "Chapter recap")
    }

    @Test func opensANoteEditorWithTheGeneratedReadingAid() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 0,
            endOffset: 8,
            quote: TextQuoteSelector(exact: "A passage")
        )
        let renderer = FakeBookRenderer(locator: locator, selectedAnchor: anchor)
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: ReaderTestAIAssistantResponder(response: "Saved response")
        )
        let viewModel = ReaderViewModel(
            book: book(),
            bookURL: bookURL,
            renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant
        )
        await viewModel.requestReadingAid(.summarize)

        viewModel.saveGeneratedReadingAidAsNote()

        #expect(viewModel.generatedReadingAid == nil)
        #expect(viewModel.noteEditorState?.selectedText == "A passage")
        #expect(viewModel.noteEditorState?.initialBody == "Saved response")
    }

    @Test func approvingPrivateChapterRecapConsentResumesThatRecap() async throws {
        let locator = try epubLocator(progression: 0)
        let privateBook = book()
        privateBook.isPrivate = true
        let renderer = FakeBookRenderer(locator: locator, chapterText: "Private chapter text")
        try await renderer.go(to: locator)
        let responder = ReaderTestAIAssistantResponder(response: "Private recap")
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: responder
        )
        let viewModel = ReaderViewModel(
            book: privateBook, bookURL: bookURL, renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(), aiAssistantService: assistant,
            intelligenceConsentService: ReadingIntelligenceConsentService(store: ReaderTestConsentStore())
        )

        await viewModel.requestReadingAid(.chapterRecap)
        #expect(viewModel.isPrivateBookIntelligenceConsentPresented)
        #expect(await responder.prompts.isEmpty)
        await viewModel.grantPrivateBookIntelligenceConsent()

        #expect(!viewModel.isPrivateBookIntelligenceConsentPresented)
        #expect(viewModel.generatedReadingAid?.kind == .chapterRecap)
        #expect(viewModel.generatedReadingAid?.text == "Private recap")
        let generatedPrompts = await responder.prompts
        #expect(!generatedPrompts.isEmpty)
        await viewModel.grantPrivateBookIntelligenceConsent()
        #expect(await responder.prompts == generatedPrompts)
    }

    @Test(arguments: [ReadingAidKind.chapterRecap, .summarize])
    func cancellingPrivateAidDiscardsTheRequestWithoutGrantingConsent(kind: ReadingAidKind) async throws {
        let (viewModel, responder, store, privateBook) = try await privateConsentReader()
        await viewModel.requestReadingAid(kind)
        #expect(viewModel.isPrivateBookIntelligenceConsentPresented)

        viewModel.cancelPrivateBookIntelligenceConsent()
        await viewModel.grantPrivateBookIntelligenceConsent()

        #expect(!viewModel.isPrivateBookIntelligenceConsentPresented)
        #expect(!store.hasConsent(for: privateBook.id))
        #expect(viewModel.generatedReadingAid == nil)
        #expect(await responder.prompts.isEmpty)
        await viewModel.requestReadingAid(.explain)
        #expect(viewModel.isPrivateBookIntelligenceConsentPresented)
        await viewModel.grantPrivateBookIntelligenceConsent()
        #expect(viewModel.generatedReadingAid?.kind == .explain)
    }

    @Test(arguments: [ReadingAidKind.chapterRecap, .summarize])
    func approvalResumesTheLatestPrivateAidWithoutAStaleRecap(kind: ReadingAidKind) async throws {
        let (viewModel, responder, _, _) = try await privateConsentReader()
        await viewModel.requestReadingAid(kind == .chapterRecap ? .summarize : .chapterRecap)
        await viewModel.requestReadingAid(kind)
        #expect(await responder.prompts.isEmpty)

        await viewModel.grantPrivateBookIntelligenceConsent()

        #expect(viewModel.generatedReadingAid?.kind == kind)
        await viewModel.requestReadingAid(.explain)
        #expect(!viewModel.isPrivateBookIntelligenceConsentPresented)
        #expect(viewModel.generatedReadingAid?.kind == .explain)
    }

    @Test func requestsConsentBeforeGeneratingForAPrivateBook() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 0,
            endOffset: 8,
            quote: TextQuoteSelector(exact: "A passage")
        )
        let privateBook = book()
        privateBook.isPrivate = true
        let renderer = FakeBookRenderer(locator: locator, selectedAnchor: anchor)
        let responder = ReaderTestAIAssistantResponder(response: "An explanation")
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: responder
        )
        let viewModel = ReaderViewModel(
            book: privateBook,
            bookURL: bookURL,
            renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant,
            intelligenceConsentService: ReadingIntelligenceConsentService(store: ReaderTestConsentStore())
        )

        await viewModel.requestReadingAid(.summarize)

        #expect(viewModel.isPrivateBookIntelligenceConsentPresented)
        #expect(viewModel.generatedReadingAid == nil)
        #expect(await responder.prompts.isEmpty)
    }

    @Test func createsAndRendersAPageNote() async throws {
        let locator = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: locator)
        let context = try modelContext()
        let book = book()
        context.insert(book)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)
        await viewModel.open()

        viewModel.beginPageNote()
        let state = try #require(viewModel.noteEditorState)
        #expect(state.anchor.kind == .pageLocation)
        await viewModel.saveNote(body: "A personal page note", color: .highlightGreen)

        let note = try #require(book.notes.first)
        #expect(note.body == "A personal page note")
        #expect(note.colorTag == HighlightColorTag.highlightGreen.rawValue)
        #expect(try JSONDecoder().decode(ReadingNoteAnchor.self, from: note.anchorData) == state.anchor)
        #expect(renderer.renderedNoteIDs.last == [note.id])
        #expect(viewModel.noteEditorState == nil)
    }

    @Test func opensANoteEditorFromASelectedTextContextAction() async throws {
        let locator = try epubLocator(progression: 0)
        let selectionAnchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book(), bookURL: bookURL, renderer: renderer)

        renderer.sendAnnotationAction(.createNote(anchor: selectionAnchor))

        let state = try #require(viewModel.noteEditorState)
        #expect(state.anchor.kind == .textSelection)
        #expect(state.selectedText == "selected")
    }

    @Test func opensAnExistingNoteFromAMarkerActivation() throws {
        let locator = try epubLocator(progression: 0)
        let anchor = ReadingNoteAnchor(pageLocator: locator)
        let note = ReadingNote(
            anchorData: try JSONEncoder().encode(anchor),
            body: "A saved note",
            colorTag: HighlightColorTag.terracotta.rawValue
        )
        let book = book()
        book.notes = [note]
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)

        renderer.sendNoteActivation(note.id)

        let state = try #require(viewModel.noteEditorState)
        #expect(state.existingNote === note)
        #expect(state.initialBody == "A saved note")
        #expect(state.initialColor == .terracotta)
    }

    @Test func deletesANoteAndRemovesItsMarker() async throws {
        let locator = try epubLocator(progression: 0)
        let context = try modelContext()
        let book = book()
        let note = ReadingNote(
            anchorData: try JSONEncoder().encode(ReadingNoteAnchor(pageLocator: locator)),
            body: "A note to remove",
            colorTag: HighlightColorTag.maroon.rawValue,
            book: book
        )
        context.insert(book)
        context.insert(note)
        try context.save()
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.deleteNote(note)

        #expect(book.notes.isEmpty)
        #expect(renderer.renderedNoteIDs.last == [])
    }

    @Test func deletesAHighlightAndRemovesItsRendering() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let context = try modelContext()
        let book = book()
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(anchor),
            selectedText: anchor.quote.exact,
            colorTag: HighlightColorTag.highlightYellow.rawValue,
            book: book
        )
        context.insert(book)
        context.insert(highlight)
        try context.save()
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        #expect(await viewModel.deleteHighlight(highlight))

        #expect(book.highlights.isEmpty)
        #expect(renderer.renderedHighlightIDs.last == [])
    }

    @Test func removesAnOverlappingHighlightFromTheContextAction() async throws {
        let savedLocator = try epubLocator(progression: 0.1)
        let selectedLocator = try epubLocator(progression: 0.8)
        let savedAnchor = try TextHighlightAnchor(
            locator: savedLocator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let selectedAnchor = try TextHighlightAnchor(
            locator: selectedLocator,
            startOffset: 5,
            endOffset: 9,
            quote: TextQuoteSelector(exact: "lect")
        )
        let context = try modelContext()
        let book = book()
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(savedAnchor),
            selectedText: savedAnchor.quote.exact,
            colorTag: HighlightColorTag.highlightGreen.rawValue,
            book: book
        )
        context.insert(book)
        context.insert(highlight)
        try context.save()
        let renderer = FakeBookRenderer(locator: selectedLocator)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        renderer.sendAnnotationAction(.removeHighlight(anchor: selectedAnchor))
        for _ in 0..<10 where !book.highlights.isEmpty {
            await Task.yield()
        }

        #expect(book.highlights.isEmpty)
        #expect(renderer.renderedHighlightIDs.last == [])
    }

    @Test func theSelectionFollowsItsTextWhenThePageIsLaidOutAgain() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, _) = try await openReader(at: locator)
        let anchor = try passage(at: locator)
        renderer.selectionAfterLayout = ReaderSelection(anchor: anchor, bounds: CGRect(x: 0, y: 40, width: 10, height: 10))
        await viewModel.updateReaderViewport()
        #expect(viewModel.selection == nil)

        renderer.select(ReaderSelection(anchor: anchor, bounds: .zero))
        await viewModel.updateReaderViewport()

        #expect(viewModel.selection == renderer.selectionAfterLayout)
    }

    @Test func highlightingClearsTheSelection() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        #expect(viewModel.selection != nil)

        _ = await viewModel.createHighlight(color: .highlightPink)

        #expect(viewModel.selection == nil)
        #expect(renderer.clearedSelectionCount == 1)
        #expect(viewModel.annotations.highlights.map(\.color) == [.highlightPink])
        #expect(book.highlights.count == 1)
    }

    @Test func aTapPutsTheSelectionAwayBeforeItDoesAnythingElse() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, _) = try await openReader(at: locator)
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))

        #expect(await viewModel.handlesTap(at: .zero))
        #expect(viewModel.selection == nil)
        #expect(await !viewModel.handlesTap(at: .zero))

        renderer.tapTarget = CGPoint(x: 5, y: 5)
        #expect(await viewModel.handlesTap(at: CGPoint(x: 5, y: 5)))
    }

    @Test func thePencilHighlightsInTheLastColorOnceItIsLifted() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        _ = await viewModel.createHighlight(color: .highlightPink)
        renderer.strokeAnchor = try TextHighlightAnchor(locator: locator, startOffset: 20, endOffset: 25, quote: TextQuoteSelector(exact: "drawn"))
        let end = CGPoint(x: 90, y: 10)

        await viewModel.follow(PencilStroke(start: .zero, end: end, isFinished: false))
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        #expect(viewModel.selection == nil)
        #expect(book.highlights.count == 1)
        #expect(renderer.strokeColor == .highlightPink)

        await viewModel.follow(PencilStroke(start: .zero, end: end, isFinished: true))
        #expect(renderer.strokeColor == nil)
        #expect(renderer.strokes.count == 2)
        #expect(viewModel.annotations.highlights.map(\.color) == [.highlightPink, .highlightPink])
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        #expect(viewModel.selection != nil)
    }

    @Test func aDrawnHighlightKeepsItsChoicesOpen() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        renderer.strokeAnchor = try TextHighlightAnchor(locator: locator, startOffset: 20, endOffset: 25, quote: TextQuoteSelector(exact: "drawn"))
        let stroke = PencilStroke(start: CGPoint(x: 10, y: 10), end: CGPoint(x: 90, y: 10), isFinished: true)
        await viewModel.follow(stroke)
        #expect(viewModel.markedBounds == FakeBookRenderer.strokeBounds)

        await viewModel.mark(in: .highlightGreen)
        #expect(book.highlights.map(\.colorTag) == ["highlightGreen"])
        #expect(viewModel.lastHighlightColor == .highlightGreen)

        // Going over it again picks it, and doesn't add another.
        #expect(await viewModel.handlesTap(at: .zero))
        #expect(viewModel.markedBounds == nil)
        await viewModel.follow(stroke)
        #expect(viewModel.annotations.highlights.count == 1)

        await viewModel.noteOnMarkedText()
        #expect(viewModel.noteEditorState != nil)
        #expect(viewModel.pickedHighlight == nil)

        await viewModel.follow(stroke)
        await viewModel.deletePickedHighlight()
        #expect(viewModel.annotations.highlights.isEmpty)
        #expect(viewModel.markedBounds == nil)
    }

    @Test func theChoicesForADrawnHighlightLeaveUnlessTheReaderAsksForMore() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        let stroke = PencilStroke(start: CGPoint(x: 10, y: 10), end: CGPoint(x: 90, y: 10), isFinished: true)
        func draw(from offset: Int) async throws -> PickedHighlight {
            renderer.strokeAnchor = try TextHighlightAnchor(
                locator: locator, startOffset: offset, endOffset: offset + 5, quote: TextQuoteSelector(exact: "drawn")
            )
            await viewModel.follow(stroke)
            return try #require(viewModel.pickedHighlight)
        }

        let first = try await draw(from: 20)
        #expect(first.isJustDrawn)
        let second = try await draw(from: 40)
        // The first one's time running out doesn't take the second one's choices with it.
        viewModel.putAwayChoices(for: first)
        #expect(viewModel.pickedHighlight == second)

        viewModel.keepChoicesOpen()
        viewModel.putAwayChoices(for: second)
        #expect(viewModel.pickedHighlight?.id == second.id)

        viewModel.putAwayChoices(for: try await draw(from: 60))
        #expect(viewModel.markedBounds == nil)
        #expect(book.highlights.count == 3)
    }

    @Test func aStrokeThatTouchesNoWordsLeavesNothingBehind() async throws {
        let (viewModel, renderer, book) = try await openReader(at: epubLocator(progression: 0))
        await viewModel.follow(PencilStroke(start: .zero, end: CGPoint(x: 90, y: 10), isFinished: true))
        #expect(book.highlights.isEmpty)
        #expect(renderer.strokeColor == nil)
        #expect(viewModel.markedBounds == nil)
    }

    @Test func aNoteOnAPassageMarksIt() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        await viewModel.beginNote()
        await viewModel.saveNote(body: "Mine", color: .highlightGreen)
        #expect(book.highlights.map(\.colorTag) == ["highlightGreen"])

        // Changing the note's colour later recolours the same highlight instead of adding one.
        viewModel.editNote(of: try #require(viewModel.annotations.highlights.first))
        #expect(viewModel.noteEditorState?.existingNote?.body == "Mine")
        await viewModel.saveNote(body: "Mine", color: .highlightPink)
        #expect(book.highlights.map(\.colorTag) == ["highlightPink"])
        #expect(viewModel.annotations.highlights.first?.noteText == "Mine")

        viewModel.editNote(of: try #require(viewModel.annotations.highlights.first))
        await viewModel.deleteEditedNote()
        #expect(viewModel.annotations.notes.isEmpty)
        #expect(viewModel.annotations.highlights.count == 1)
    }

    @Test func editingANoteKeptOnTheHighlightMovesItToItsOwnRecord() async throws {
        let locator = try epubLocator(progression: 0)
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(passage(at: locator)), selectedText: "selected", note: "Old", colorTag: "saffron"
        )
        let (viewModel, _, book) = try await openReader(at: locator, highlights: [highlight])

        viewModel.editNote(of: try #require(viewModel.annotations.highlights.first))
        #expect(viewModel.noteEditorState?.initialBody == "Old")
        #expect(viewModel.noteEditorState?.isSaved == true)
        await viewModel.saveNote(body: "New", color: .saffron)

        #expect(book.highlights.first?.note == nil)
        #expect(book.notes.map(\.body) == ["New"])
        #expect(viewModel.annotations.notes.count == 1)
    }

    @Test func recoloringAHighlightRecolorsItsNote() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, renderer, book) = try await openReader(at: locator)
        renderer.select(try ReaderSelection(anchor: passage(at: locator), bounds: .zero))
        await viewModel.beginNote()
        await viewModel.saveNote(body: "Mine", color: .highlightYellow)

        await viewModel.setColor(.saffron, of: try #require(viewModel.annotations.highlights.first))

        #expect(book.highlights.first?.colorTag == "saffron")
        #expect(book.notes.first?.colorTag == "saffron")
    }

    @Test func askingForHelpWithoutASelectionExplainsWhatToDo() async throws {
        let assistant = AIAssistantService(
            availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available),
            responder: ReaderTestAIAssistantResponder(response: "Unused")
        )
        let viewModel = ReaderViewModel(
            book: book(), bookURL: bookURL, renderer: FakeBookRenderer(locator: try epubLocator(progression: 0)),
            initialReadingAppearance: ReadingAppearance(), privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: assistant
        )

        await viewModel.requestReadingAid(.explain)

        #expect(viewModel.assistantMessage == "Select some text on the page first.")
        #expect(viewModel.errorMessage == nil)
        #expect(!viewModel.isGeneratingReadingAid)
    }

    @Test func findsTheChapterAroundAPlace() async throws {
        let locator = try epubLocator(progression: 0)
        let (viewModel, _, _) = try await openReader(at: locator)
        #expect(viewModel.chapter(at: locator, page: 5)?.title == "Chapter 1")
        #expect(viewModel.chapter(at: locator, page: 0) == nil)
        #expect(viewModel.currentChapter?.title == "Chapter 1")
    }

    private func openReader(at locator: BookLocator, highlights: [Highlight] = []) async throws -> (ReaderViewModel, FakeBookRenderer, Book) {
        let context = try modelContext()
        let book = book()
        context.insert(book)
        book.highlights = highlights
        try context.save()
        let renderer = FakeBookRenderer(locator: locator)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)
        await viewModel.open()
        return (viewModel, renderer, book)
    }

    private func passage(at locator: BookLocator) throws -> TextHighlightAnchor {
        try TextHighlightAnchor(locator: locator, startOffset: 3, endOffset: 11, quote: TextQuoteSelector(exact: "selected"))
    }

    @Test func rendersPersistedHighlightsThroughTheRendererInterface() async throws {
        let locator = try epubLocator(progression: 0)
        let anchor = try TextHighlightAnchor(
            locator: locator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let renderer = FakeBookRenderer(locator: locator)
        let book = book()
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(anchor),
            selectedText: anchor.quote.exact,
            colorTag: HighlightColorTag.saffron.rawValue
        )
        book.highlights = [highlight]
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)

        await viewModel.open()

        #expect(renderer.renderedHighlightIDs == [[highlight.id]])
    }

    @Test func navigatesToAHighlightThroughTheRendererInterface() async throws {
        let initialLocator = try epubLocator(progression: 0)
        let highlightLocator = try epubLocator(progression: 0.75)
        let anchor = try TextHighlightAnchor(
            locator: highlightLocator,
            startOffset: 3,
            endOffset: 11,
            quote: TextQuoteSelector(exact: "selected")
        )
        let highlight = Highlight(
            locatorData: try JSONEncoder().encode(anchor),
            selectedText: anchor.quote.exact,
            colorTag: HighlightColorTag.saffron.rawValue
        )
        let renderer = FakeBookRenderer(locator: initialLocator)
        let book = book()
        book.highlights = [highlight]
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        await viewModel.open()

        await viewModel.navigate(to: try #require(viewModel.annotations.highlights.first))

        #expect(renderer.navigatedHighlightAnchor == anchor)
        #expect(viewModel.currentLocator == highlightLocator)
        #expect(viewModel.errorMessage == nil)
    }

    @Test func restoresAndClearsThePersistedLocatorWhenClosing() async throws {
        let storedLocator = try epubLocator(progression: 0.25)
        let renderer = FakeBookRenderer(locator: try epubLocator(progression: 0))
        let context = try modelContext()
        let book = book()
        let progress = ReadingProgress(locatorData: try JSONEncoder().encode(storedLocator), book: book)
        context.insert(book)
        context.insert(progress)
        try context.save()
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)
        viewModel.configurePersistence(using: context)

        await viewModel.open()
        await viewModel.close()

        #expect(renderer.openedLocator == storedLocator)
        #expect(renderer.didClose)
        #expect(viewModel.currentLocator == nil)
    }

    @Test func opensAtTheStartWhenTheSavedPlaceIsNotInTheFile() async throws {
        let storedLocator = try epubLocator(progression: 0.25)
        let start = try epubLocator(progression: 0)
        let renderer = FakeBookRenderer(locator: start)
        renderer.missingResource = storedLocator.resourceHref
        let book = book()
        book.readingProgress = ReadingProgress(locatorData: try JSONEncoder().encode(storedLocator), book: book)
        let viewModel = ReaderViewModel(book: book, bookURL: bookURL, renderer: renderer)

        await viewModel.open()

        #expect(viewModel.openState == .open)
        #expect(viewModel.currentLocator == start)
    }

    private func privateConsentReader() async throws -> (ReaderViewModel, ReaderTestAIAssistantResponder, ReaderTestConsentStore, Book) {
        let locator = try epubLocator(progression: 0)
        let privateBook = book()
        privateBook.isPrivate = true
        let anchor = try TextHighlightAnchor(
            locator: locator, startOffset: 0, endOffset: 8,
            quote: TextQuoteSelector(exact: "A passage")
        )
        let renderer = FakeBookRenderer(locator: locator, selectedAnchor: anchor, chapterText: "Private chapter text")
        try await renderer.go(to: locator)
        let responder = ReaderTestAIAssistantResponder(response: "Local reading aid")
        let store = ReaderTestConsentStore()
        let viewModel = ReaderViewModel(
            book: privateBook, bookURL: bookURL, renderer: renderer,
            initialReadingAppearance: ReadingAppearance(),
            privateBookSessionService: PrivateBookSessionService(),
            aiAssistantService: AIAssistantService(
                availabilityProvider: ReaderTestAIAssistantAvailabilityProvider(.available), responder: responder
            ),
            intelligenceConsentService: ReadingIntelligenceConsentService(store: store)
        )
        return (viewModel, responder, store, privateBook)
    }

    private var bookURL: URL {
        URL(fileURLWithPath: "/tmp/book.epub")
    }

    private func book() -> Book {
        Book(
            title: "Fixture Book",
            author: "Varq Tests",
            libraryRelativePath: "fixture.epub",
            contentHash: UUID().uuidString,
            format: .epub
        )
    }

    private func epubLocator(progression: Double) throws -> BookLocator {
        try BookLocator(
            format: .epub,
            spineIndex: 0,
            resourceHref: "chapter-1.xhtml",
            progression: progression
        )
    }

    private func modelContext() throws -> ModelContext {
        let container = try ModelContainer(
            for: Book.self,
            ReadingProgress.self,
            Highlight.self,
            ReadingNote.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return ModelContext(container)
    }
}

@MainActor
private final class ReaderTestSettingsStore: AppSettingsStoring {
    private var settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    func load() -> AppSettings {
        settings
    }

    func save(_ settings: AppSettings) {
        self.settings = settings
    }

    func reset() {
        settings = AppSettings()
    }
}

private struct ReaderTestAIAssistantAvailabilityProvider: AIAssistantAvailabilityProviding {
    let availabilityValue: AIAssistantAvailability

    init(_ availabilityValue: AIAssistantAvailability) {
        self.availabilityValue = availabilityValue
    }

    func availability() -> AIAssistantAvailability {
        availabilityValue
    }
}

private actor ReaderTestAIAssistantResponder: AIAssistantResponding {
    private(set) var prompts: [String] = []
    let response: String

    init(response: String) {
        self.response = response
    }

    func respond(to prompt: String) async throws -> String {
        prompts.append(prompt)
        return response
    }
}

@MainActor
private final class ReaderTestConsentStore: LocalIntelligenceConsentStoring {
    private var approvedBookIDs: Set<UUID> = []

    func hasConsent(for bookID: UUID) -> Bool {
        approvedBookIDs.contains(bookID)
    }

    func grantConsent(for bookID: UUID) {
        approvedBookIDs.insert(bookID)
    }

    func revokeConsent(for bookID: UUID) {
        approvedBookIDs.remove(bookID)
    }
}

@MainActor
private final class FakeBookRenderer: BookRenderer, TextSelectionProviding, TapTargetProviding, TextStrokeDrawing, ChapterTextProviding, TableOfContentsProviding, ReaderAnnotationInteractionProviding {
    let view = NSView()
    let supportedFormat: BookFormat = .epub
    private let initialLocator: BookLocator
    private let reportedProgressFraction: Double?
    private let advancedLocator: BookLocator?
    private var selectedAnchor: TextHighlightAnchor?
    private let chapterText: String?
    private var annotationActionHandler: ((ReaderAnnotationAction) -> Void)?
    private var noteActivationHandler: ((UUID) -> Void)?

    private(set) var currentLocator: BookLocator?
    var readingProgressFraction: Double { reportedProgressFraction ?? currentLocator?.progression ?? 0 }
    var pagePosition: ReaderPagePosition? { currentLocator == nil ? nil : ReaderPagePosition(firstPage: 5, pageCount: 20) }
    /// Opening at a place in this file fails, as it does when the book was replaced by another edition.
    var missingResource: String?
    private(set) var openedLocator: BookLocator?
    private(set) var updatedAppearance: ReadingAppearance?
    private(set) var viewportUpdateCount = 0
    private(set) var renderedHighlightIDs: [[UUID]] = []
    private(set) var renderedNoteIDs: [[UUID]] = []
    private(set) var navigatedHighlightAnchor: TextHighlightAnchor?
    private(set) var didClose = false

    init(
        locator: BookLocator,
        advancedLocator: BookLocator? = nil,
        selectedAnchor: TextHighlightAnchor? = nil,
        chapterText: String? = nil,
        reportedProgressFraction: Double? = nil
    ) {
        initialLocator = locator
        self.advancedLocator = advancedLocator
        self.selectedAnchor = selectedAnchor
        self.chapterText = chapterText
        self.reportedProgressFraction = reportedProgressFraction
    }

    func open(bookURL: URL, at locator: BookLocator?) async throws {
        openedLocator = locator
        if let locator, locator.resourceHref == missingResource { throw BookRendererError.invalidLocator }
        currentLocator = locator ?? initialLocator
    }

    func updateReadingAppearance(_ appearance: ReadingAppearance) async throws {
        updatedAppearance = appearance
    }

    func updateViewport() async throws {
        viewportUpdateCount += 1
    }

    func selectedTextHighlightAnchor() async throws -> TextHighlightAnchor? {
        selectedAnchor
    }

    private var selectionHandler: ((ReaderSelection?) -> Void)?
    private(set) var clearedSelectionCount = 0

    func setSelectionHandler(_ handler: @escaping (ReaderSelection?) -> Void) { selectionHandler = handler }
    func select(_ selection: ReaderSelection?) { selectionHandler?(selection) }
    var selectionAfterLayout: ReaderSelection?
    func currentSelection() async throws -> ReaderSelection? { selectionAfterLayout }
    func clearSelection() async { clearedSelectionCount += 1 }

    var tapTarget: CGPoint?
    func hasTapTarget(at point: CGPoint) async -> Bool { point == tapTarget }
    private(set) var strokes: [(start: CGPoint, end: CGPoint)] = []
    private(set) var strokeColor: HighlightColorTag?
    static let strokeBounds = CGRect(x: 12, y: 4, width: 70, height: 18)
    func drawStroke(from start: CGPoint, to end: CGPoint, in color: HighlightColorTag) async {
        strokes.append((start, end))
        strokeColor = color
    }
    func drawnPassage() async -> ReaderSelection? { strokeAnchor.map { ReaderSelection(anchor: $0, bounds: Self.strokeBounds) } }
    func removeStroke() async { strokeColor = nil }
    var strokeAnchor: TextHighlightAnchor?

    func currentChapterText() async throws -> String? {
        chapterText
    }

    func tableOfContents() async throws -> [ReaderTableOfContentsEntry] {
        let locator = currentLocator ?? initialLocator
        return [ReaderTableOfContentsEntry(id: 0, title: "Chapter 1", locator: locator, page: 1)]
    }

    func setAnnotationActionHandler(_ handler: @escaping (ReaderAnnotationAction) -> Void) {
        annotationActionHandler = handler
    }

    func setNoteActivationHandler(_ handler: @escaping (UUID) -> Void) {
        noteActivationHandler = handler
    }

    func sendAnnotationAction(_ action: ReaderAnnotationAction) {
        annotationActionHandler?(action)
    }

    func sendNoteActivation(_ noteID: UUID) {
        noteActivationHandler?(noteID)
    }

    func renderHighlights(_ highlights: [Highlight]) async {
        strokeColor = nil
        renderedHighlightIDs.append(highlights.map(\.id))
    }

    func renderNotes(_ notes: [ReadingNote]) async {
        renderedNoteIDs.append(notes.map(\.id))
    }

    func navigate(to highlightAnchor: TextHighlightAnchor) async throws {
        navigatedHighlightAnchor = highlightAnchor
        try await go(to: highlightAnchor.locator)
    }

    func close() async {
        didClose = true
        currentLocator = nil
    }

    func goForward() async throws -> Bool {
        guard let advancedLocator else {
            return false
        }
        currentLocator = advancedLocator
        return true
    }

    func goBackward() async throws -> Bool {
        guard currentLocator == advancedLocator, advancedLocator != nil else { return false }
        currentLocator = initialLocator
        return true
    }

    func go(to locator: BookLocator) async throws {
        currentLocator = locator
    }
}
