import SwiftUI

@main
struct EducateApp: App {
    
    // Equivalente a AppDatabase.getInstance(context) en Android
    // Se crea una única instancia del DatabaseManager y del ViewModel
    @StateObject private var viewModel = EducateViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
        }
    }
}
