import SwiftUI

// Equivalente a NavGraph.kt
// NavigationStack + navigationDestination reemplaza NavHost + composable()
enum AppRoute: Hashable {
    case login
    case dashboard
    case admin
    case notas
    case asistencia
    case pagos
    case info
    case creditos
    case notificaciones
    case directorDashboard
}

struct ContentView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var navigationPath = NavigationPath()
    @State private var showSplash = true
    
    var body: some View {
        Group {
            if showSplash {
                SplashView {
                    withAnimation {
                        showSplash = false
                    }
                }
            } else {
                NavigationStack(path: $navigationPath) {
                    LoginView(navigationPath: $navigationPath)
                        .navigationDestination(for: AppRoute.self) { route in
                            switch route {
                            case .login:
                                LoginView(navigationPath: $navigationPath)
                            case .dashboard:
                                DashboardView(navigationPath: $navigationPath)
                            case .admin:
                                AdminView(navigationPath: $navigationPath)
                            case .notas:
                                NotasView(navigationPath: $navigationPath)
                            case .asistencia:
                                AsistenciaView(navigationPath: $navigationPath)
                            case .pagos:
                                PagosView(navigationPath: $navigationPath)
                            case .info:
                                InfoAppView(navigationPath: $navigationPath)
                            case .creditos:
                                CreditosView(navigationPath: $navigationPath)
                            case .notificaciones:
                                NotificacionesView(navigationPath: $navigationPath)
                            case .directorDashboard:
                                DirectorDashboardView(navigationPath: $navigationPath)
                            }
                        }
                }
                .tint(EducateColors.primary)
            }
        }
    }
}
