import SwiftUI

/// Shown instead of the app when the saved file exists but cannot be read.
struct DataRecoveryView: View {
    @EnvironmentObject var store: StudySetStore
    @State private var showingStartFreshAlert = false
    @State private var showingFailureAlert = false
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "externaldrive.badge.exclamationmark")
                .font(.largeTitle)
                .foregroundColor(Theme.highlight)
            
            Text(L("Setlerin okunamadı", "Your sets could not be read"))
                .font(.title2.bold())
            
            Text(L(
                "Kayıtlı dosyan duruyor ve üzerine hiçbir şey yazılmadı.",
                "Your saved file is still there and nothing was written over it."
            ))
            .foregroundColor(.secondary)
            
            Button(L("Tekrar Dene", "Try Again")) {
                store.retryLoading()
            }
            .buttonStyle(.borderedProminent)
            
            Button(L("Yeni Başla", "Start Fresh")) {
                showingStartFreshAlert = true
            }
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .themedBackground()
        .alert(L("Yeni başlansın mı?", "Start fresh?"), isPresented: $showingStartFreshAlert) {
            Button(L("İptal", "Cancel"), role: .cancel) {}
            Button(L("Yeni Başla", "Start Fresh")) {
                showingFailureAlert = !store.startFreshKeepingBackup()
            }
        } message: {
            Text(L(
                "Örnek setlerle başlarsın. Okunamayan dosya silinmez, başka bir adla cihazda saklanır.",
                "You will start with the sample sets. The unreadable file is not deleted, it is kept on the device under another name."
            ))
        }
        .alert(L("Eski dosya saklanamadı", "The old file could not be kept"), isPresented: $showingFailureAlert) {
            Button(L("Tamam", "OK"), role: .cancel) {}
        } message: {
            Text(L("Hiçbir şey değiştirilmedi.", "Nothing was changed."))
        }
    }
}
