import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a LoginScreen.kt
//
// Android → iOS:
//   OutlinedTextField       →  TextField / SecureField con overlay de borde
//   var username by remember →  @State private var username
//   viewModel.loginError.collectAsState() → @EnvironmentObject + binding
//   CircularProgressIndicator → ProgressView()
//   navController.navigate("dashboard") → navigationPath.append(.dashboard)
//   popUpTo("login") { inclusive = true } → navigationPath.removeLast(navigationPath.count)
// ─────────────────────────────────────────────────────────────────────────────
struct LoginView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var mostrarClave = false
    
    var isButtonEnabled: Bool {
        !viewModel.isLoading && !username.trimmingCharacters(in: .whitespaces).isEmpty
        && !password.isEmpty
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Spacer().frame(height: 60)
                
                // Logo — equivalente a Image(painter = painterResource(R.drawable.logo))
                Image("logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 260, height: 160)
                    .padding(.bottom, 20)
                
                // Bienvenida
                Text("Bienvenido a Educate")
                    .font(EducateTypography.headlineMedium)
                    .foregroundColor(EducateColors.primary)
                    .padding(.bottom, 30)
                
                // ── Campo Usuario ──────────────────────────────────────────
                // Equivalente a OutlinedTextField con label = "Usuario"
                VStack(alignment: .leading, spacing: 4) {
                    Text("Usuario")
                        .font(EducateTypography.bodySmall)
                        .foregroundColor(viewModel.loginError != nil ? EducateColors.danger : .gray)
                    
                    TextField("Usuario", text: $username)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .padding(12)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(
                                    viewModel.loginError != nil ? EducateColors.danger : Color.gray.opacity(0.4),
                                    lineWidth: viewModel.loginError != nil ? 2 : 1
                                )
                        )
                        .cornerRadius(8)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                
                // ── Campo Contraseña ───────────────────────────────────────
                VStack(alignment: .leading, spacing: 4) {
                    Text("Contraseña")
                        .font(EducateTypography.bodySmall)
                        .foregroundColor(viewModel.loginError != nil ? EducateColors.danger : .gray)
                    
                    HStack {
                        if mostrarClave {
                            TextField("Contraseña", text: $password)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        } else {
                            SecureField("Contraseña", text: $password)
                        }
                        Button {
                            mostrarClave.toggle()
                        } label: {
                            Image(systemName: mostrarClave ? "eye.fill" : "eye.slash.fill")
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(12)
                    .background(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(
                                viewModel.loginError != nil ? EducateColors.danger : Color.gray.opacity(0.4),
                                lineWidth: viewModel.loginError != nil ? 2 : 1
                            )
                    )
                    .cornerRadius(8)
                }
                .padding(.horizontal, 24)
                
                // Mensaje de error — equivalente al Text con loginError
                if let error = viewModel.loginError {
                    Text(error)
                        .font(EducateTypography.bodySmall)
                        .foregroundColor(EducateColors.danger)
                        .padding(.top, 8)
                        .padding(.horizontal, 24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                Spacer().frame(height: 30)
                
                // ── Botón Iniciar sesión ───────────────────────────────────
                // Equivalente a Button con enabled = !isLoading && ...
                Button {
                    viewModel.login(username: username, password: password) {
                        // Equivalente a popUpTo("login") { inclusive = true }
                        navigationPath = NavigationPath()
                        navigationPath.append(AppRoute.dashboard)
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isButtonEnabled ? EducateColors.primary : Color.gray.opacity(0.4))
                            .frame(height: 50)
                        
                        if viewModel.isLoading {
                            // Equivalente a CircularProgressIndicator
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Iniciar sesión")
                                .font(EducateTypography.titleMedium)
                                .foregroundColor(.white)
                        }
                    }
                }
                .disabled(!isButtonEnabled)
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Versión — equivalente al Text "v1.1.0 (Database Mode)"
                Text("v1.1.0 (Database Mode)")
                    .font(EducateTypography.labelSmall)
                    .foregroundColor(.gray)
                    .padding(.top, 40)
                    .padding(.bottom, 20)
            }
        }
        .background(EducateColors.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }
}
