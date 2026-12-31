import SwiftUI

@main
struct LexiFlowApp: App {
    @StateObject private var store = StudySetStore()
    @StateObject private var languageManager = LanguageManager.shared
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some Scene {
        WindowGroup {
            Group {
                if store.isDataUnreadable {
                    DataRecoveryView()
                } else {
                    mainTabs
                }
            }
            .tint(Theme.primary)
            .environmentObject(store)
            .environmentObject(languageManager)
            .environment(\.locale, .init(identifier: languageManager.currentLanguage.rawValue))
            .onChange(of: scenePhase) { phase in
                // The file is encrypted while the device is locked, so try again once the app is active.
                if phase == .active {
                    store.retryLoading()
                    // The day may have changed while the app was in the background.
                    store.refreshPublishedSRSMetrics()
                }
            }
        }
    }
    
    private var mainTabs: some View {
        TabView {
            StudySetListView()
                .tabItem {
                    Label(L("Setlerim", "My Sets"), systemImage: "books.vertical.fill")
                }
            
            NavigationStack {
                YDSWordsView()
            }
            .tabItem {
                Label(L("YDS Kelimeleri", "YDS Words"), systemImage: "text.book.closed.fill")
            }
            
            NavigationStack {
                TestSetupView()
            }
            .tabItem {
                Label(L("Test", "Test"), systemImage: "checkmark.circle.fill")
            }
            
            NavigationStack {
                ProgressAnalyticsView()
            }
            .tabItem {
                Label(L("İlerleme", "Progress"), systemImage: "chart.bar.fill")
            }
        }
    }
}
