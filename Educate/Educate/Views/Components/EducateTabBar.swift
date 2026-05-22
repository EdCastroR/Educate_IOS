import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente al NavigationBar que se repite en todas las pantallas de Kotlin
// En iOS se usa TabView como bottom navigation bar nativa,
// o se puede crear un componente custom cuando la navegación es con NavigationStack
// ─────────────────────────────────────────────────────────────────────────────

enum TabItem: CaseIterable {
    case inicio, notas, asistencia, pagos, info
    
    var label: String {
        switch self {
        case .inicio:     return "Inicio"
        case .notas:      return "Notas"
        case .asistencia: return "Asistencia"
        case .pagos:      return "Pagos"
        case .info:       return "Info"
        }
    }
    
    var icon: String {
        switch self {
        case .inicio:     return "house.fill"
        case .notas:      return "note.text"
        case .asistencia: return "checkmark.circle.fill"
        case .pagos:      return "dollarsign.circle.fill"
        case .info:       return "info.circle.fill"
        }
    }
    
    var route: AppRoute {
        switch self {
        case .inicio:     return .dashboard
        case .notas:      return .notas
        case .asistencia: return .asistencia
        case .pagos:      return .pagos
        case .info:       return .creditos
        }
    }

    static func allCases(for rol: String?) -> [TabItem] {
        if rol == "docente" || rol == "estudiante" {
            return [.inicio, .notas, .asistencia, .info]
        }
        return [.inicio, .notas, .asistencia, .pagos, .info]
    }
}

// Barra de navegación inferior personalizada
// Equivalente al NavigationBar { NavigationBarItem(...) } de Material3
struct EducateTabBar: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    var selectedTab: TabItem
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(TabItem.allCases(for: viewModel.currentUser?.rol), id: \.self) { tab in
                Button {
                    if tab.route != selectedTab.route {
                        // Equivalente a navController.navigate(route)
                        // Para dashboard limpiamos el stack, para otros añadimos
                        if tab == .inicio {
                            navigationPath = NavigationPath()
                            navigationPath.append(AppRoute.dashboard)
                        } else {
                            navigationPath.append(tab.route)
                        }
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                        Text(tab.label)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        // Equivalente a selected = true → fondo ligeramente diferenciado
                        tab == selectedTab
                        ? Color.white.opacity(0.15)
                        : Color.clear
                    )
                }
            }
        }
        .background(EducateColors.primary)
        .shadow(color: .black.opacity(0.15), radius: 8, y: -2)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// Componente de TopAppBar reutilizable
// Equivalente a TopAppBar de Material3
// ─────────────────────────────────────────────────────────────────────────────
struct EducateTopBar: View {
    var title: String? = nil
    var showLogo: Bool = false
    var showBack: Bool = true
    var trailingContent: AnyView? = nil
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        HStack(spacing: 12) {
            
            // Botón atrás — equivalente a navigationIcon { IconButton(ArrowBack) }
            if showBack {
                Button {
                    if navigationPath.count > 0 {
                        navigationPath.removeLast()
                    }
                } label: {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                }
            }
            
            // Título o logo
            if showLogo {
                Image("logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 36)
                    .colorMultiply(.white)
                Text("Educate")
                    .font(EducateTypography.titleMedium)
                    .foregroundColor(.white)
            } else if let title = title {
                Text(title)
                    .font(EducateTypography.titleMedium)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            // Acciones — equivalente a actions { }
            if let trailing = trailingContent {
                trailing
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(EducateColors.primary)
    }
}
