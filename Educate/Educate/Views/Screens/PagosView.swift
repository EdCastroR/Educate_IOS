import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a PagosScreen.kt
//
// Android → iOS:
//   AlertDialog               →  .sheet() o .confirmationDialog / custom overlay
//   LazyColumn                →  List o ScrollView + ForEach
//   viewModel.filteredPagos.collectAsState() → @EnvironmentObject + .filteredPagos
//   Button en TopAppBar       →  trailingContent en EducateTopBar
// ─────────────────────────────────────────────────────────────────────────────
struct PagosView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    
    @State private var showYearPicker   = false
    @State private var showPagoSheet    = false
    @State private var selectedPago: PagoModel? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            
            // ── TopAppBar con selector de año ──────────────────────────────
            EducateTopBar(
                title: "Pagos",
                trailingContent: AnyView(
                    Button {
                        showYearPicker = true
                    } label: {
                        HStack(spacing: 4) {
                            Text("\(viewModel.selectedYear)")
                                .font(.system(size: 14, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 12))
                        }
                        .foregroundColor(EducateColors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white)
                        .cornerRadius(8)
                    }
                ),
                navigationPath: $navigationPath
            )
            
            ScrollView {
                VStack(spacing: 16) {
                    
                    // ── Tarjeta de resumen ─────────────────────────────────
                    // Equivalente al Card de Resumen en PagosScreen
                    let completos  = viewModel.filteredPagos.filter { $0.estado == "Completo" }.count
                    let pendientes = viewModel.filteredPagos.filter { $0.estado == "Pendiente" }.count
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Resumen de pagos \(viewModel.selectedYear)")
                            .font(EducateTypography.titleMedium)
                        
                        HStack {
                            ResumenItemView(titulo: "Completos",
                                            valor: "\(completos)",
                                            color: EducateColors.success)
                            Spacer()
                            ResumenItemView(titulo: "Pendientes",
                                            valor: "\(pendientes)",
                                            color: EducateColors.warning)
                            Spacer()
                            ResumenItemView(titulo: "Total",
                                            valor: "\(completos + pendientes)",
                                            color: EducateColors.primary)
                        }
                    }
                    .padding(16)
                    .background(EducateColors.purpleLight)
                    .cornerRadius(16)
                    
                    // ── Lista de pagos ─────────────────────────────────────
                    Text("Historial de pagos")
                        .font(EducateTypography.headlineSmall)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Equivalente a LazyColumn { items(pagos) { PagoItem(...) } }
                    ForEach(viewModel.filteredPagos) { pago in
                        PagoItemView(pago: pago) {
                            selectedPago = pago
                            showPagoSheet = true
                        }
                    }
                }
                .padding(16)
            }
            .background(EducateColors.background)
            
            EducateTabBar(navigationPath: $navigationPath, selectedTab: .pagos)
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.cambiarAño(viewModel.selectedYear)
        }
        // ── Sheet de método de pago ────────────────────────────────────────
        // Equivalente al AlertDialog "Realizar pago" con métodos de pago
        .sheet(isPresented: $showPagoSheet) {
            if let pago = selectedPago {
                PagoMethodSheet(pago: pago) { metodo in
                    viewModel.realizarPago(pagoId: pago.id, metodoPago: metodo)
                    showPagoSheet = false
                }
                .presentationDetents([.medium])
            }
        }
        // ── Picker de año ──────────────────────────────────────────────────
        // Equivalente al AlertDialog de selección de año
        .confirmationDialog(
            "Seleccionar año",
            isPresented: $showYearPicker,
            titleVisibility: .visible
        ) {
            ForEach(viewModel.añosDisponibles, id: \.self) { año in
                Button("\(año)") {
                    viewModel.cambiarAño(año)
                }
            }
            Button("Cancelar", role: .cancel) {}
        }
    }
}

// MARK: - ResumenItem
// Equivalente a ResumenItem composable
struct ResumenItemView: View {
    var titulo: String
    var valor: String
    var color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(titulo)
                .font(EducateTypography.bodySmall)
                .foregroundColor(EducateColors.textSecondary)
            Text(valor)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(color)
        }
    }
}

// MARK: - PagoItem
// Equivalente a PagoItem composable
struct PagoItemView: View {
    var pago: PagoModel
    var onPagarClick: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            
            // Ícono de estado circular — equivalente al Box circular con icono
            ZStack {
                Circle()
                    .fill(pago.estado == "Completo"
                          ? EducateColors.success.opacity(0.15)
                          : EducateColors.warning.opacity(0.15))
                    .frame(width: 44, height: 44)
                
                Image(systemName: pago.estado == "Completo"
                      ? "checkmark.circle.fill"
                      : "clock.fill")
                    .foregroundColor(pago.estado == "Completo"
                                     ? EducateColors.success
                                     : EducateColors.warning)
                    .font(.system(size: 22))
            }
            
            // Info del pago
            VStack(alignment: .leading, spacing: 2) {
                Text(pago.mes)
                    .font(EducateTypography.titleMedium)
                Text(pago.estado == "Completo"
                     ? "Pagado el \(pago.fechaPago ?? "")"
                     : "Pendiente")
                    .font(EducateTypography.bodySmall)
                    .foregroundColor(EducateColors.textSecondary)
            }
            
            Spacer()
            
            // Monto y botón/método
            VStack(alignment: .trailing, spacing: 4) {
                Text("$\(Int(pago.monto))")
                    .font(EducateTypography.titleMedium)
                
                if pago.estado == "Pendiente" {
                    Button(action: onPagarClick) {
                        Text("Pagar")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                            .background(EducateColors.primary)
                            .cornerRadius(6)
                    }
                } else {
                    Text(pago.metodoPago ?? "")
                        .font(EducateTypography.bodySmall)
                        .foregroundColor(EducateColors.textSecondary)
                }
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
    }
}

// MARK: - Sheet de método de pago
// Equivalente al AlertDialog con las 3 opciones de pago
struct PagoMethodSheet: View {
    var pago: PagoModel
    var onSelect: (String) -> Void
    
    var methods: [(String, String)] = [
        ("Efectivo",        "banknote"),
        ("Tarjeta",         "creditcard"),
        ("Transferencia",   "building.columns")
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Realizar pago")
                .font(EducateTypography.headlineSmall)
            
            Text("Mes: \(pago.mes) \(pago.año)")
                .font(EducateTypography.bodyMedium)
            Text("Monto: $\(Int(pago.monto))")
                .font(EducateTypography.bodyMedium)
            
            Text("Selecciona método de pago:")
                .font(EducateTypography.bodyMedium)
                .padding(.top, 4)
            
            ForEach(methods, id: \.0) { method in
                Button {
                    onSelect(method.0)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: method.1)
                            .font(.system(size: 20))
                            .foregroundColor(EducateColors.primary)
                        Text(method.0)
                            .font(EducateTypography.bodyLarge)
                            .foregroundColor(EducateColors.textPrimary)
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.white)
                    .cornerRadius(10)
                    .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
                }
            }
            
            Spacer()
        }
        .padding(20)
        .background(EducateColors.background)
    }
}
