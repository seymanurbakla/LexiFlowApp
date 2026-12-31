import SwiftUI

@main
struct LexiFlowApp: App {
    @StateObject private var store = StudySetStore()
    @StateObject private var languageManager = LanguageManager.shared
    
    var body: some Scene {
        WindowGroup {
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
            .environmentObject(store)
            .environmentObject(languageManager)
            .environment(\.locale, .init(identifier: languageManager.currentLanguage.rawValue))
        }
    }
}
