import XCTest
@testable import AppModule

final class StudySetStoreTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!
    private var suiteName: String!
    
    private var dataFile: URL { directory.appendingPathComponent("lexiflow_data.json") }
    
    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("StudySetStoreTests-\(UUID().uuidString)", isDirectory: true)
        suiteName = "StudySetStoreTests-\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }
    
    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: directory)
    }
    
    /// Each call behaves like a fresh app launch on the same device.
    private func launch() -> StudySetStore {
        StudySetStore(storage: StorageManager(directory: directory), defaults: defaults)
    }
    
    private func mySet() -> StudySet {
        StudySet(title: "My Set", cards: [Word(word: "keep", meaning: "saklamak", masteryLevel: 3)])
    }
    
    // MARK: - First launch
    
    func testFirstLaunchShowsSampleSets() {
        XCTAssertEqual(launch().studySets.count, 4)
    }
    
    func testSampleWordsStartWithNoProgress() {
        let words = launch().allWords
        XCTAssertEqual(words.count, 23)
        XCTAssertTrue(words.allSatisfy { $0.masteryLevel == 0 && $0.wrongCount == 0 && !$0.isKnown })
    }
    
    func testSavedProgressOnSampleSetIsNotReset() throws {
        var saved = StudySetStore.makeSampleStudySets()
        saved[0].cards[0].masteryLevel = 4
        saved[0].cards[0].wrongCount = 2
        saved[0].cards[0].isKnown = true
        StorageManager(directory: directory).save(saved, to: "lexiflow_data.json")
        
        let store = launch()
        XCTAssertEqual(store.studySets, saved)
        store.loadSampleTestData()
        XCTAssertEqual(store.studySets, saved)
    }
    
    func testUserSetSurvivesRelaunch() {
        let set = mySet()
        launch().studySets = [set]
        XCTAssertEqual(launch().studySets, [set])
    }
    
    func testLegacyJSONWithoutNewFieldsStillLoads() throws {
        _ = StorageManager(directory: directory)
        let json = """
        [{"id":"\(UUID().uuidString)","title":"Old","cards":[
        {"id":"\(UUID().uuidString)","word":"old","meaning":"eski","exampleSentence":"","isKnown":true}]}]
        """
        try Data(json.utf8).write(to: dataFile)
        let store = launch()
        XCTAssertEqual(store.studySets.map(\.title), ["Old"])
        XCTAssertEqual(store.studySets.first?.cards.first?.masteryLevel, 1)
    }
    
    // MARK: - Issue 1: unreadable data must not be replaced
    
    func testUnreadableFileIsNotReplacedBySamplesOrOverwritten() throws {
        _ = StorageManager(directory: directory)
        let damaged = Data("[{\"title\": \"My Set\", \"cards\": [".utf8)
        try damaged.write(to: dataFile)
        
        let store = launch()
        XCTAssertTrue(store.studySets.isEmpty, "Samples must not stand in for unreadable data")
        store.addStudySet(mySet())
        XCTAssertEqual(try Data(contentsOf: dataFile), damaged)
    }
    
    func testRetryLoadsDataOnceFileIsReadableAgain() throws {
        let set = mySet()
        launch().studySets = [set]
        let good = try Data(contentsOf: dataFile)
        try Data("damaged".utf8).write(to: dataFile)
        
        let store = launch()
        XCTAssertTrue(store.isDataUnreadable)
        store.retryLoading()
        XCTAssertTrue(store.isDataUnreadable)
        
        try good.write(to: dataFile)
        store.retryLoading()
        XCTAssertFalse(store.isDataUnreadable)
        XCTAssertEqual(store.studySets, [set])
    }
    
    func testStartFreshKeepsUnreadableFileAsBackup() throws {
        _ = StorageManager(directory: directory)
        let damaged = Data("damaged".utf8)
        try damaged.write(to: dataFile)
        
        let store = launch()
        XCTAssertTrue(store.startFreshKeepingBackup())
        XCTAssertEqual(store.studySets.count, 4)
        
        let backups = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("unreadable-") }
        XCTAssertEqual(backups.count, 1)
        XCTAssertEqual(try Data(contentsOf: XCTUnwrap(backups.first)), damaged)
        XCTAssertEqual(launch().studySets, store.studySets)
    }
    
    func testStartFreshDoesNothingWhenDataIsReadable() {
        let set = mySet()
        let store = launch()
        store.studySets = [set]
        XCTAssertFalse(store.startFreshKeepingBackup())
        XCTAssertEqual(launch().studySets, [set])
    }
    
    // MARK: - Issue 2: loading samples must keep the user's sets
    
    func testLoadingSamplesKeepsUserSets() {
        let store = launch()
        let set = mySet()
        store.studySets = [set]
        store.loadSampleTestData()
        XCTAssertEqual(store.studySets.first, set)
        XCTAssertEqual(store.studySets.count, 5)
    }
    
    func testLoadingSamplesTwiceDoesNotDuplicateThem() {
        let store = launch()
        store.loadSampleTestData()
        XCTAssertEqual(store.studySets.count, 4)
    }
    
    // MARK: - Issue 3: deleted sets must stay deleted
    
    func testDeletingAllSetsStaysEmptyAfterRelaunch() {
        let store = launch()
        store.studySets.forEach { store.deleteStudySet($0) }
        XCTAssertTrue(launch().studySets.isEmpty)
    }
    
    // MARK: - Today's review
    
    func testReviewWordsAreStudiedAndDue() {
        let past = Date(timeIntervalSinceNow: -3600)
        let future = Date(timeIntervalSinceNow: 86_400)
        let store = launch()
        store.studySets = [StudySet(title: "My Set", cards: [
            Word(word: "never studied", meaning: "a", nextReviewDate: past),
            Word(word: "known and due", meaning: "b", isKnown: true, masteryLevel: 1, nextReviewDate: past),
            Word(word: "missed and due", meaning: "c", nextReviewDate: past, wrongCount: 1),
            Word(word: "known, not due", meaning: "d", isKnown: true, masteryLevel: 1, nextReviewDate: future)
        ])]
        XCTAssertEqual(Set(store.reviewWords.map(\.word)), ["known and due", "missed and due"])
    }
    
    func testSamplesDoNotCountAsReviewOnFirstLaunch() {
        XCTAssertTrue(launch().reviewWords.isEmpty)
    }
}
