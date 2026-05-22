import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    @State private var notificaciones: [NotificacionModel] = []
    @State private var hijosNombres: [String] = []

    var body: some View {
        VStack(spacing: 0) {

            EducateTopBar(
                showLogo: true,
                showBack: false,
                trailingContent: AnyView(
                    HStack(spacing: 16) {
                        Button {
                            navigationPath.append(AppRoute.notificaciones)
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                                if !notificaciones.isEmpty {
                                    Circle()
                                        .fill(EducateColors.danger)
                                        .frame(width: 10, height: 10)
                                }
                            }
                        }
                        Button {
                            viewModel.logout()
                            navigationPath = NavigationPath()
                        } label: {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                                .font(.system(size: 20))
                                .foregroundColor(.white)
                        }
                    }
                ),
                navigationPath: $navigationPath
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Bienvenido, \(viewModel.currentUser?.nombreCompleto ?? "Usuario")")
                            .font(EducateTypography.headlineSmall)
                        if viewModel.currentUser?.rol == "padre" && !hijosNombres.isEmpty {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Hijos:")
                                    .font(EducateTypography.bodySmall)
                                    .foregroundColor(EducateColors.textSecondary)
                                ForEach(hijosNombres, id: \.self) { name in
                                    Text("- \(name)")
                                        .font(EducateTypography.bodyMedium)
                                        .foregroundColor(EducateColors.primary)
                                }
                            }
                        }
                        Text("Rol: \(viewModel.currentUser?.rol.capitalized ?? "")")
                            .font(EducateTypography.bodyMedium)
                            .foregroundColor(EducateColors.textSecondary)
                    }
                    .padding(.top, 4)

                    if viewModel.currentUser?.rol == "admin" {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Panel de Control")
                                .font(EducateTypography.titleMedium)

                            EducateButton(
                                title: "Gestionar Docentes y Estudiantes",
                                icon: "person.badge.shield.checkmark",
                                action: { navigationPath.append(AppRoute.admin) }
                            )
                        }
                        .padding(16)
                        .background(EducateColors.purpleLight)
                        .cornerRadius(12)
                    }

                    VStack(spacing: 10) {

                        EducateButton(
                            title: viewModel.currentUser?.rol == "docente"
                                ? "Subir / Gestionar Notas"
                                : "Ver Mis Notas",
                            icon: "note.text",
                            action: { navigationPath.append(AppRoute.notas) }
                        )

                        EducateButton(
                            title: {
                                switch viewModel.currentUser?.rol {
                                case "docente": return "Tomar Asistencia"
                                case "padre":   return "Ver Asistencia / Subir Excusa"
                                default:        return "Ver Mi Asistencia"
                                }
                            }(),
                            icon: "checkmark.circle",
                            action: { navigationPath.append(AppRoute.asistencia) }
                        )

                        if viewModel.currentUser?.rol == "padre" {
                            EducateButton(
                                title: "Realizar Pagos Pendientes",
                                icon: "dollarsign.circle",
                                action: { navigationPath.append(AppRoute.pagos) }
                            )
                        }

                        if viewModel.currentUser?.rol == "admin" {
                            EducateButton(
                                title: "Dashboard de Pagos",
                                icon: "chart.pie.fill",
                                color: EducateColors.success,
                                action: { navigationPath.append(AppRoute.pagos) }
                            )
                        }

                        if viewModel.currentUser?.rol == "docente" {
                            EducateButton(
                                title: "Enviar Notificación",
                                icon: "bell.fill",
                                color: EducateColors.secondary,
                                action: { navigationPath.append(AppRoute.notificaciones) }
                            )
                            EducateButton(
                                title: "Reportar Ausencia / Permiso",
                                icon: "exclamationmark.bubble.fill",
                                color: EducateColors.warning,
                                action: { navigationPath.append(AppRoute.asistencia) }
                            )
                        }

                        if viewModel.currentUser?.esDirector == true {
                            EducateButton(
                                title: "Panel de Director",
                                icon: "star.fill",
                                color: EducateColors.warning,
                                action: { navigationPath.append(AppRoute.directorDashboard) }
                            )
                        }
                    }
                    .padding(8)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.06), radius: 4, y: 2)

                    HStack(spacing: 12) {
                        OutlineButton(title: "Info App") {
                            navigationPath.append(AppRoute.info)
                        }
                        OutlineButton(title: "Créditos") {
                            navigationPath.append(AppRoute.creditos)
                        }
                    }
                }
                .padding(16)
            }
            .background(EducateColors.background)

            EducateTabBar(navigationPath: $navigationPath, selectedTab: .inicio)
        }
        .navigationBarHidden(true)
        .background(EducateColors.background.ignoresSafeArea())
        .onAppear {
            notificaciones = viewModel.getNotificaciones()
            if viewModel.currentUser?.rol == "padre" {
                hijosNombres = viewModel.getEstudiantesForParent().map { $0.nombreCompleto }
            }
        }
    }
}

// ─── Componentes auxiliares del Dashboard ────────────────────────────────────

struct EducateButton: View {
    var title: String
    var icon: String
    var color: Color = EducateColors.primary
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                Text(title)
                    .font(EducateTypography.bodyMedium)
                Spacer()
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(color)
            .cornerRadius(10)
        }
    }
}

struct OutlineButton: View {
    var title: String
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13))
                .foregroundColor(EducateColors.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(EducateColors.primary, lineWidth: 1.5)
                )
        }
    }
}
