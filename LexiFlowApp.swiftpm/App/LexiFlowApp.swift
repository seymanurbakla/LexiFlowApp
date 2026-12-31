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
            .environmentObject(store)
            .environmentObject(languageManager)
            .environment(\.locale, .init(identifier: languageManager.currentLanguage.rawValue))
            .onChange(of: scenePhase) { phase in
                // The file is encrypted while the device is locked, so try again once the app is active.
                if phase == .active { store.retryLoading() }
            }
        }
    }
    
    private var mainTabs: some View {
        TabView {
            StudySetListView()
                .tabItem {
                    Label(L("Setler", "Sets"), systemImage: "books.vertical.fill")
                }
            
            NavigationStack {
                YDSQuizView(store: store)
            }
            .tabItem {
                Label(L("YDS Test", "YDS Test"), systemImage: "checkmark.seal.fill")
            }
            
            NavigationStack {
                ProgressAnalyticsView()
            }
            .tabItem {
                Label(L("Analiz", "Analytics"), systemImage: "chart.bar.xaxis")
            }
            
            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label(L("Ayarlar", "Settings"), systemImage: "gearshape.fill")
            }
        }
    }
}
