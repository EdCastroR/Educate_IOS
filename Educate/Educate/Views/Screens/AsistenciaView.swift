import SwiftUI
import PhotosUI

struct AsistenciaView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        VStack(spacing: 0) {
            
            EducateTopBar(
                title: viewModel.currentUser?.rol == "docente" ? "Asistencia — \(viewModel.currentUser?.curso ?? "")" : "Asistencia",
                navigationPath: $navigationPath
            )
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    if viewModel.currentUser?.rol == "docente" {
                        DocenteAsistenciaView()
                    } else if viewModel.currentUser?.rol == "admin" {
                        AdminAsistenciaView()
                    } else {
                        PersonalAsistenciaView()
                    }
                }
                .padding(16)
            }
            .background(EducateColors.background)
            
            EducateTabBar(navigationPath: $navigationPath, selectedTab: .asistencia)
        }
        .navigationBarHidden(true)
        .onAppear {
            if let curso = viewModel.currentUser?.curso {
                viewModel.cargarEstudiantesPorCurso(curso)
            }
        }
    }
}

struct PersonalAsistenciaView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var totalAsistencias = 0
    @State private var totalFallas = 0
    @State private var excusasCount = 0
    @State private var selectedHijo: UserModel? = nil
    @State private var hijos: [UserModel] = []
    @State private var fallasPorMateria: [(String, Int)] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Resumen de Asistencia Personal")
                .font(EducateTypography.headlineSmall)

            // Selector de hijos para padres
            if viewModel.currentUser?.rol == "padre" {
                if hijos.isEmpty {
                    Text("No hay estudiantes vinculados.")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(EducateColors.textSecondary)
                } else {
                    Picker("Estudiante", selection: $selectedHijo) {
                        Text("Seleccionar hijo").tag(nil as UserModel?)
                        ForEach(hijos) { h in
                            Text(h.nombreCompleto).tag(h as UserModel?)
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: selectedHijo) { _, _ in loadData() }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                AsistenciaStatRow(label: "Asistencias Totales:", value: "\(totalAsistencias)",
                                  color: EducateColors.success)
                Divider()
                AsistenciaStatRow(label: "Fallas:", value: "\(totalFallas)",
                                  color: EducateColors.danger)
                Divider()
                AsistenciaStatRow(label: "Excusas:", value: "\(excusasCount)",
                                  color: Color.blue)
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 3, y: 1)

            if !fallasPorMateria.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fallas por materia (estimado)")
                        .font(EducateTypography.titleMedium)
                    ForEach(fallasPorMateria, id: \.0) { mat, count in
                        HStack {
                            Text(mat).font(EducateTypography.bodyMedium)
                            Spacer()
                            Text("\(count)").foregroundColor(EducateColors.danger)
                        }
                        .padding(.horizontal, 8)
                    }
                }
                .padding(12)
                .background(Color.white)
                .cornerRadius(10)
            }

            if viewModel.currentUser?.rol == "padre" {
                ParentExcusaView(selectedHijo: $selectedHijo, hijos: hijos)
            }

            // Mostrar excusas del estudiante seleccionado (para padres, permitir eliminar)
            if viewModel.currentUser?.rol == "padre" || viewModel.currentUser?.rol == "estudiante" {
                let eid = viewModel.currentUser?.rol == "padre" ? selectedHijo?.id : viewModel.currentUser?.id
                if let eid = eid {
                    MisExcusasView(estudianteId: eid, onDelete: { loadData() })
                }
            }
        }
        .onAppear {
            if viewModel.currentUser?.rol == "padre" {
                hijos = viewModel.getEstudiantesForParent()
            }
            loadData()
        }
    }

    func loadData() {
        let estudianteId: UUID?
        if viewModel.currentUser?.rol == "padre" {
            estudianteId = selectedHijo?.id ?? hijos.first?.id
            if selectedHijo == nil, let first = hijos.first {
                selectedHijo = first
            }
        } else {
            estudianteId = viewModel.currentUser?.id
        }
        guard let eid = estudianteId else { return }
        let allAsistencia = viewModel.getAllAsistencia()
        let studentAsistencia = allAsistencia.filter { $0.estudianteId == eid }
        totalAsistencias = studentAsistencia.filter { $0.estado == "presente" }.count
        totalFallas = studentAsistencia.filter { $0.estado == "ausente" }.count
        excusasCount = viewModel.getExcusasByEstudianteId(eid).count

        // Calcular fallas por materia basado en fechas de ausencia
        var materiasCount: [String: Int] = [:]
        let fechasAusente = Set(studentAsistencia.filter { $0.estado == "ausente" }.map { $0.fecha })
        let notas = viewModel.getAllNotas().filter { $0.estudianteId == eid }
        for fecha in fechasAusente {
            let materiasEseDia = Set(notas.filter { $0.fecha == fecha }.map { $0.materia })
            for mat in materiasEseDia {
                materiasCount[mat, default: 0] += 1
            }
        }
        fallasPorMateria = materiasCount.sorted { $0.value > $1.value }
    }
}

struct MisExcusasView: View {
    var estudianteId: UUID
    var onDelete: () -> Void
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var excusas: [ExcusaModel] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Mis Excusas")
                .font(EducateTypography.titleMedium)
            if excusas.isEmpty {
                Text("Sin excusas registradas.")
                    .font(EducateTypography.bodySmall)
                    .foregroundColor(.gray)
            } else {
                ForEach(excusas) { exc in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(exc.fecha)
                                .font(EducateTypography.bodySmall)
                                .foregroundColor(.gray)
                            Spacer()
                            Text(exc.estado)
                                .font(EducateTypography.labelSmall)
                                .foregroundColor(exc.estado == "Aprobada" ? .green : .orange)
                        }
                        Text("Tipo: \(exc.tipoExcusa)")
                            .font(EducateTypography.bodySmall)
                        Text(exc.motivo)
                            .font(EducateTypography.bodyMedium)
                        if viewModel.currentUser?.rol == "padre" {
                            Button("Eliminar") {
                                viewModel.deleteExcusa(id: exc.id)
                                excusas = viewModel.getExcusasByEstudianteId(estudianteId)
                                onDelete()
                            }
                            .font(EducateTypography.bodySmall)
                            .foregroundColor(.red)
                        }
                    }
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(8)
                }
            }
        }
        .padding(12)
        .background(EducateColors.purpleLight.opacity(0.3))
        .cornerRadius(10)
        .onAppear {
            excusas = viewModel.getExcusasByEstudianteId(estudianteId)
        }
    }
}

struct ParentExcusaView: View {
    @Binding var selectedHijo: UserModel?
    var hijos: [UserModel] = []
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var showExcusaSheet = false

    var body: some View {
        Button {
            showExcusaSheet = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "square.and.arrow.up")
                Text("Subir Justificación / Excusa Médica")
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(EducateColors.primary)
            .cornerRadius(10)
        }
        .disabled(selectedHijo == nil && hijos.first == nil)
        .sheet(isPresented: $showExcusaSheet) {
            ExcusaFormView(selectedHijo: $selectedHijo, hijos: hijos)
        }
    }
}

struct ExcusaFormView: View {
    @Binding var selectedHijo: UserModel?
    var hijos: [UserModel] = []
    @EnvironmentObject var viewModel: EducateViewModel
    @Environment(\.dismiss) var dismiss

    @State private var motivo = ""
    @State private var selectedItem: PhotosPickerItem? = nil
    @State private var selectedImageData: Data? = nil
    @State private var tipoEvidencia = "texto"
    @State private var tipoExcusa = "general"
    @State private var fechaExcusa = Date()
    @State private var horaExcusa = Date()
    @State private var errorMsg: String? = nil

    var body: some View {
        NavigationStack {
            Form {
                Section("Estudiante") {
                    if hijos.count > 1 {
                        Picker("Hijo", selection: $selectedHijo) {
                            Text("Seleccionar...").tag(nil as UserModel?)
                            ForEach(hijos) { h in
                                Text(h.nombreCompleto).tag(h as UserModel?)
                            }
                        }
                    } else if let h = hijos.first {
                        Text(h.nombreCompleto)
                    }
                }

                Section("Tipo de excusa") {
                    Picker("Tipo", selection: $tipoExcusa) {
                        Text("Médica").tag("medica")
                        Text("Familiar").tag("familiar")
                        Text("General").tag("general")
                        Text("Otra").tag("otra")
                    }
                    .pickerStyle(.menu)
                }

                Section("Fecha de la excusa") {
                    DatePicker("Fecha", selection: $fechaExcusa, displayedComponents: .date)
                    DatePicker("Hora", selection: $horaExcusa, displayedComponents: .hourAndMinute)
                }

                Section("Motivo de la excusa") {
                    TextEditor(text: $motivo)
                        .frame(minHeight: 80)
                }

                Section("Evidencia (opcional)") {
                    Picker("Tipo", selection: $tipoEvidencia) {
                        Text("Solo texto").tag("texto")
                        Text("Archivo (imagen/PDF)").tag("archivo")
                        Text("Firma digital").tag("firma")
                    }
                    .pickerStyle(.segmented)
                }

                if tipoEvidencia == "archivo" {
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        HStack {
                            Image(systemName: "doc.fill")
                            Text(selectedImageData == nil ? "Seleccionar archivo" : "Archivo seleccionado ✓")
                        }
                    }
                    .onChange(of: selectedItem) { _, item in
                        Task {
                            if let data = try? await item?.loadTransferable(type: Data.self) {
                                selectedImageData = data
                            }
                        }
                    }
                }

                if tipoEvidencia == "firma" {
                    FirmaPadView(firmaData: $selectedImageData)
                }

                if let error = errorMsg {
                    Text(error).foregroundColor(.red).font(EducateTypography.bodySmall)
                }
            }
            .navigationTitle("Nueva Excusa")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enviar") {
                        // Validar 3 días hábiles
                        let maxFecha = viewModel.getMaxFechaExcusa()
                        if fechaExcusa < maxFecha {
                            errorMsg = "La excusa no puede exceder los 3 días hábiles anteriores. Fecha mínima: \(formatear(maxFecha))"
                            return
                        }
                        guard let padre = viewModel.currentUser else { return }
                        let hijosParaExcusa = selectedHijo != nil ? [selectedHijo!] : hijos
                        let formatter = DateFormatter()
                        formatter.dateFormat = "dd/MM/yyyy"
                        let fechaStr = formatter.string(from: fechaExcusa)
                        let horaFormatter = DateFormatter()
                        horaFormatter.dateFormat = "HH:mm"
                        let horaStr = horaFormatter.string(from: horaExcusa)
                        var evidenciaData: String? = nil
                        if tipoEvidencia == "archivo", let data = selectedImageData {
                            evidenciaData = data.base64EncodedString()
                        } else if tipoEvidencia == "firma", let data = selectedImageData {
                            evidenciaData = data.base64EncodedString()
                        } else if tipoEvidencia == "texto" {
                            evidenciaData = motivo
                        }
                        for hijo in hijosParaExcusa {
                            let excusa = ExcusaModel(
                                estudianteId: hijo.id,
                                estudianteNombre: hijo.nombreCompleto,
                                padreId: padre.id,
                                padreNombre: padre.nombreCompleto,
                                motivo: motivo,
                                tipoExcusa: tipoExcusa,
                                tipoEvidencia: tipoEvidencia,
                                evidenciaData: evidenciaData,
                                fecha: fechaStr,
                                hora: horaStr
                            )
                            viewModel.insertExcusa(excusa)
                            // Auto-marcar en asistencia
                            viewModel.autoMarcarExcusaAsistencia(excusa)
                        }
                        dismiss()
                    }
                    .disabled(motivo.isEmpty || (hijos.count > 1 && selectedHijo == nil && hijos.first == nil))
                }
            }
        }
    }

    func formatear(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "dd/MM/yyyy"; return f.string(from: date)
    }
}

struct FirmaPadView: View {
    @Binding var firmaData: Data?
    @State private var drawnPoints: [CGPoint] = []

    var body: some View {
        VStack {
            Canvas { context, size in
                var path = Path()
                if let first = drawnPoints.first {
                    path.move(to: first)
                    for point in drawnPoints.dropFirst() {
                        path.addLine(to: point)
                    }
                    context.stroke(path, with: .color(.black), lineWidth: 2)
                }
            }
            .frame(height: 200)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    drawnPoints.append(value.location)
                }
                .onEnded { _ in
                    captureSignature()
                }
            )
            Button("Limpiar firma") {
                drawnPoints = []
                firmaData = nil
            }
            .font(EducateTypography.bodySmall)
            .foregroundColor(EducateColors.danger)
        }
    }

    func captureSignature() {
        let renderer = ImageRenderer(content: firmaCanvasView)
        firmaData = renderer.uiImage?.pngData()
    }

    var firmaCanvasView: some View {
        Canvas { context, size in
            var path = Path()
            if let first = drawnPoints.first {
                path.move(to: first)
                for point in drawnPoints.dropFirst() {
                    path.addLine(to: point)
                }
                context.stroke(path, with: .color(.black), lineWidth: 2)
            }
        }
        .frame(width: 300, height: 150)
    }
}

// MARK: - Vista de control de asistencia para Docente
struct DocenteAsistenciaView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var selectedDate = Date()
    @State private var estados: [UUID: String] = [:]
    @State private var excusasDelDia: [ExcusaModel] = []
    @State private var guardado = false

    let diasSemana = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Control de Asistencia del Curso")
                .font(EducateTypography.headlineSmall)

            DatePicker("Fecha", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .tint(EducateColors.primary)
                .padding(.horizontal, 16)

            // Mostrar excusas del día
            if !excusasDelDia.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Estudiantes con excusa este día:")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(.blue)
                    ForEach(excusasDelDia) { exc in
                        HStack {
                            Text(exc.estudianteNombre)
                                .font(EducateTypography.bodySmall)
                            Spacer()
                            Text(exc.tipoExcusa)
                                .font(EducateTypography.labelSmall)
                                .foregroundColor(.gray)
                        }
                        .padding(6)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
                .padding(10)
                .background(Color.white)
                .cornerRadius(8)
            }

            if viewModel.estudiantesCurso.isEmpty {
                Text("No hay estudiantes registrados en este curso.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                ForEach(viewModel.estudiantesCurso) { estudiante in
                    EstudianteAsistenciaItemView(
                        estudiante: estudiante,
                        estadoSeleccionado: Binding(
                            get: { estados[estudiante.id] ?? "presente" },
                            set: { estados[estudiante.id] = $0 }
                        )
                    )
                }
            }

            if Calendar.current.isDateInToday(selectedDate) || selectedDate < Date() {
                Button {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "dd/MM/yyyy"
                    let fechaStr = formatter.string(from: selectedDate)
                    for estudiante in viewModel.estudiantesCurso {
                        let estado = estados[estudiante.id] ?? "presente"
                        if !excusasDelDia.contains(where: { $0.estudianteId == estudiante.id }) {
                            viewModel.registrarAsistencia(estudiante: estudiante, estado: estado, fecha: selectedDate)
                            if estado == "ausente", let padreId = viewModel.getParentIdForStudent(estudiante.id) {
                                let notifFormatter = DateFormatter()
                                notifFormatter.dateFormat = "dd/MM/yyyy HH:mm"
                                viewModel.enviarNotificacion(NotificacionModel(
                                    titulo: "Ausencia registrada",
                                    mensaje: "\(estudiante.nombreCompleto) ha sido marcado como ausente.",
                                    fecha: notifFormatter.string(from: Date()),
                                    emisorId: viewModel.currentUser?.id ?? UUID(),
                                    emisorNombre: viewModel.currentUser?.nombreCompleto ?? "Docente",
                                    receptorId: padreId,
                                    receptorRol: "padre"
                                ))
                            }
                        }
                    }
                    guardado = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { guardado = false }
                } label: {
                    HStack {
                        Image(systemName: guardado ? "checkmark.circle.fill" : "arrow.up.circle.fill")
                        Text(guardado ? "Asistencia guardada ✓" : "Subir Asistencia")
                    }
                    .font(EducateTypography.titleMedium)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(guardado ? EducateColors.success : EducateColors.primary)
                    .cornerRadius(10)
                }
                .disabled(selectedDate > Date())
            } else {
                Text("No se puede registrar asistencia para fechas futuras.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.warning)
                    .padding(.vertical, 8)
            }

            // Reporte de ausencia/calamidad del docente
            Divider().padding(.vertical, 8)
            Text("Reportar Ausencia / Calamidad del Docente")
                .font(EducateTypography.titleMedium)
            HStack(spacing: 10) {
                Button {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "dd/MM/yyyy HH:mm"
                    let reporte = ReporteAsistenciaModel(
                        docenteId: viewModel.currentUser?.id ?? UUID(),
                        docenteNombre: viewModel.currentUser?.nombreCompleto ?? "",
                        tipo: "excusa",
                        motivo: "Ausencia por calamidad",
                        fecha: formatter.string(from: Date())
                    )
                    viewModel.insertReporteAsistencia(reporte)
                } label: {
                    Text("Ausencia").font(EducateTypography.bodyMedium)
                        .foregroundColor(.white).frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(EducateColors.danger).cornerRadius(8)
                }
                Button {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "dd/MM/yyyy HH:mm"
                    let reporte = ReporteAsistenciaModel(
                        docenteId: viewModel.currentUser?.id ?? UUID(),
                        docenteNombre: viewModel.currentUser?.nombreCompleto ?? "",
                        tipo: "permiso",
                        motivo: "Permiso solicitado",
                        fecha: formatter.string(from: Date())
                    )
                    viewModel.insertReporteAsistencia(reporte)
                } label: {
                    Text("Permiso").font(EducateTypography.bodyMedium)
                        .foregroundColor(.white).frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(EducateColors.warning).cornerRadius(8)
                }
            }
        }
        .onAppear {
            cargarExcusas()
        }
        .onChange(of: selectedDate) { _, _ in
            cargarExcusas()
        }
    }

    func cargarExcusas() {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        let fechaStr = formatter.string(from: selectedDate)
        excusasDelDia = viewModel.getAllExcusas().filter { $0.fecha == fechaStr }
    }
}

// MARK: - EstudianteAsistenciaItem
// Equivalente al composable EstudianteAsistenciaItem en AsistenciaScreen.kt
struct EstudianteAsistenciaItemView: View {
    var estudiante: UserModel
    @Binding var estadoSeleccionado: String

    var body: some View {
        HStack(spacing: 8) {
            Text(estudiante.nombreCompleto)
                .font(EducateTypography.bodyMedium)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 4) {
                EstadoButton(
                    icon: "checkmark.circle.fill",
                    estado: "presente",
                    selected: estadoSeleccionado,
                    activeColor: EducateColors.success
                ) { estadoSeleccionado = "presente" }

                EstadoButton(
                    icon: "xmark.circle.fill",
                    estado: "ausente",
                    selected: estadoSeleccionado,
                    activeColor: EducateColors.danger
                ) { estadoSeleccionado = "ausente" }

                EstadoButton(
                    icon: "clock.fill",
                    estado: "tarde",
                    selected: estadoSeleccionado,
                    activeColor: EducateColors.warning
                ) { estadoSeleccionado = "tarde" }
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }
}

// Botón de estado de asistencia
struct EstadoButton: View {
    var icon: String
    var estado: String
    var selected: String
    var activeColor: Color
    var action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 26))
                .foregroundColor(selected == estado ? activeColor : Color.gray.opacity(0.35))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Admin Asistencia View
struct AdminAsistenciaView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var selectedCurso: CursoModel? = nil
    @State private var selectedDate = Date()
    @State private var estudiantesAsistencia: [UserModel] = []
    @State private var asistencias: [AsistenciaModel] = []
    @State private var cursos: [CursoModel] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Asistencia por Curso")
                .font(EducateTypography.headlineSmall)

            Picker("Curso", selection: $selectedCurso) {
                Text("Seleccionar...").tag(nil as CursoModel?)
                ForEach(cursos) { c in
                    Text(c.nombre).tag(c as CursoModel?)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedCurso) { _, curso in
                if let c = curso {
                    estudiantesAsistencia = viewModel.getEstudiantesPorCurso(c.nombre)
                    cargarAsistencia()
                } else {
                    estudiantesAsistencia = []
                    asistencias = []
                }
            }

            DatePicker("Fecha", selection: $selectedDate, displayedComponents: .date)
                .datePickerStyle(.compact)
                .tint(EducateColors.primary)
                .onChange(of: selectedDate) { _, _ in cargarAsistencia() }

            if estudiantesAsistencia.isEmpty {
                Text("Seleccione un curso para ver asistencia.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.textSecondary)
                    .padding(.vertical, 20)
            } else {
                HStack {
                    Text("Estudiante").font(EducateTypography.bodyMedium).frame(maxWidth: .infinity, alignment: .leading)
                    Text("Estado").font(EducateTypography.bodyMedium).frame(width: 80)
                }
                .padding(.horizontal, 8)

                ForEach(estudiantesAsistencia) { est in
                    let asistencia = asistencias.first(where: { $0.estudianteId == est.id })
                    let estado = asistencia?.estado ?? "—"
                    HStack {
                        Text(est.nombreCompleto)
                            .font(EducateTypography.bodyMedium)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(estado)
                            .font(EducateTypography.bodyMedium)
                            .foregroundColor(estado == "presente" ? .green : estado == "ausente" ? .red : estado == "excusa" ? .blue : .gray)
                            .frame(width: 80)
                    }
                    .padding(8)
                    .background(Color.white)
                    .cornerRadius(6)
                }

                let presentes = asistencias.filter { $0.estado == "presente" }.count
                let ausentes = asistencias.filter { $0.estado == "ausente" }.count
                let excusados = asistencias.filter { $0.estado == "excusa" }.count
                Divider()
                HStack {
                    Text("Presentes: \(presentes)").foregroundColor(.green).font(EducateTypography.bodySmall)
                    Spacer()
                    Text("Ausentes: \(ausentes)").foregroundColor(.red).font(EducateTypography.bodySmall)
                    Spacer()
                    Text("Excusas: \(excusados)").foregroundColor(.blue).font(EducateTypography.bodySmall)
                }
            }
        }
        .onAppear {
            cursos = viewModel.getAllCursos()
        }
    }

    func cargarAsistencia() {
        guard let curso = selectedCurso else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        let fecha = formatter.string(from: selectedDate)
        asistencias = viewModel.getAllAsistencia().filter { $0.curso == curso.nombre && $0.fecha == fecha }
    }
}

// Fila de estadística de asistencia
struct AsistenciaStatRow: View {
    var label: String
    var value: String
    var color: Color
    
    var body: some View {
        HStack {
            Text(label)
                .font(EducateTypography.bodyMedium)
            Spacer()
            Text(value)
                .font(EducateTypography.titleMedium)
                .foregroundColor(color)
        }
    }
}
