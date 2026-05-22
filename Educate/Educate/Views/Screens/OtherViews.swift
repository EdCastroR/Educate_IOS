import SwiftUI

struct NotasView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath

    var body: some View {
        VStack(spacing: 0) {
            EducateTopBar(title: "Notas", navigationPath: $navigationPath)

            if viewModel.currentUser?.rol == "docente" {
                DocenteNotasView()
            } else if viewModel.currentUser?.rol == "padre" {
                PadreNotasView()
            } else {
                EstudianteNotasView()
            }

            EducateTabBar(navigationPath: $navigationPath, selectedTab: .notas)
        }
        .navigationBarHidden(true)
    }
}

struct PadreNotasView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var hijos: [UserModel] = []
    @State private var selectedHijo: UserModel? = nil
    @State private var notas: [NotaModel] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Notas de mis hijos")
                .font(EducateTypography.headlineMedium)
                .padding(.horizontal, 16)

            if hijos.isEmpty {
                Spacer()
                Text("No hay estudiantes vinculados a tu cuenta.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.textSecondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                Picker("Estudiante", selection: $selectedHijo) {
                    Text("Seleccionar hijo").tag(nil as UserModel?)
                    ForEach(hijos) { h in
                        Text(h.nombreCompleto).tag(h as UserModel?)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 16)
                .onChange(of: selectedHijo) { _, hijo in
                    if let h = hijo {
                        notas = viewModel.getNotasByEstudianteId(h.id)
                    } else { notas = [] }
                }

                if selectedHijo == nil {
                    Spacer()
                    Text("Selecciona un hijo para ver sus notas")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(EducateColors.textSecondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else if notas.isEmpty {
                    Spacer()
                    Text("Sin notas registradas.")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(EducateColors.textSecondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(notas) { nota in
                                NotaCardView(
                                    materia: nota.materia,
                                    nota: nota.nota,
                                    comentario: nota.comentario ?? "",
                                    docenteNombre: viewModel.getDocenteNameById(nota.docenteId)
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
        .background(EducateColors.background)
        .onAppear {
            hijos = viewModel.getEstudiantesForParent()
        }
    }
}

struct DocenteNotasView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var estudiantes: [UserModel] = []
    @State private var notas: [NotaModel] = []
    @State private var selectedEstudiante: UserModel? = nil
    @State private var showForm = false
    @State private var editNota: NotaModel? = nil
    @State private var selectedMateria: MateriaModel? = nil
    @State private var materias: [MateriaModel] = []
    @State private var notaStr = ""
    @State private var comentario = ""
    @State private var cursosDisponibles: [CursoModel] = []
    @State private var selectedCurso: CursoModel? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Gestión de Notas")
                .font(EducateTypography.headlineMedium)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

            // Selector de curso/grado
            if !cursosDisponibles.isEmpty {
                Picker("Grado", selection: $selectedCurso) {
                    Text("Seleccionar grado").tag(nil as CursoModel?)
                    ForEach(cursosDisponibles) { c in
                        Text(c.nombre).tag(c as CursoModel?)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 16)
                .onChange(of: selectedCurso) { _, curso in
                    if let c = curso {
                        estudiantes = viewModel.getEstudiantesPorCurso(c.nombre)
                        materias = viewModel.getMateriasByCursoYDocente(cursoNombre: c.nombre, docenteId: viewModel.currentUser?.id ?? UUID())
                        // Si es director, agregar "Comportamiento"
                        if viewModel.currentUser?.esDirector == true {
                            let comp = MateriaModel(nombre: "Comportamiento", descripcion: "Materia del director")
                            if !materias.contains(where: { $0.nombre == "Comportamiento" }) {
                                materias.append(comp)
                            }
                        }
                    } else {
                        estudiantes = []
                        materias = []
                    }
                    selectedEstudiante = nil
                    notas = []
                }
            }

            if !materias.isEmpty {
                let esSuCurso = viewModel.currentUser?.esDirector == true && selectedCurso?.nombre == viewModel.currentUser?.curso
                let opciones = esSuCurso ?
                    ([nil as MateriaModel?] + materias.map { $0 as MateriaModel? }) :
                    ([nil as MateriaModel?] + materias.map { $0 as MateriaModel? })
                Picker("Materia", selection: $selectedMateria) {
                    Text(esSuCurso ? "General (todas)" : "Seleccionar materia").tag(nil as MateriaModel?)
                    ForEach(materias) { m in
                        Text(m.nombre).tag(m as MateriaModel?)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 16)
                .onChange(of: selectedMateria) { _, _ in
                    if let est = selectedEstudiante {
                        notas = loadNotas(estudiante: est)
                    }
                }
            }

            if estudiantes.isEmpty {
                Spacer()
                Text("No hay estudiantes en este grado.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.textSecondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                Picker("Estudiante", selection: $selectedEstudiante) {
                    Text("Seleccionar estudiante").tag(nil as UserModel?)
                    ForEach(estudiantes) { est in
                        Text(est.nombreCompleto).tag(est as UserModel?)
                    }
                }
                .pickerStyle(.menu)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .onChange(of: selectedEstudiante) { _, est in
                    if let est = est {
                        notas = loadNotas(estudiante: est)
                    } else {
                        notas = []
                    }
                }

                if selectedEstudiante == nil {
                    Spacer()
                    Text("Selecciona un estudiante para ver sus notas")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(EducateColors.textSecondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                } else if let est = selectedEstudiante {
                    HStack {
                        Text("Notas de: \(est.nombreCompleto)")
                            .font(EducateTypography.titleMedium)
                        Spacer()
                        Button {
                            editNota = nil
                            selectedMateria = nil
                            notaStr = ""
                            comentario = ""
                            showForm = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 24))
                                .foregroundColor(EducateColors.primary)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                    if notas.isEmpty {
                        Spacer()
                        Text("Sin notas registradas para este estudiante.")
                            .font(EducateTypography.bodyMedium)
                            .foregroundColor(EducateColors.textSecondary)
                            .frame(maxWidth: .infinity)
                        Spacer()
                    } else {
                        ScrollView {
                            VStack(spacing: 10) {
                                ForEach(notas) { nota in
                                    if selectedMateria == nil || nota.materia == selectedMateria?.nombre {
                                        NotaDocenteCard(nota: nota) {
                                            editNota = nota
                                            selectedMateria = materias.first(where: { $0.nombre == nota.materia })
                                            notaStr = String(format: "%.1f", nota.nota)
                                            comentario = nota.comentario ?? ""
                                            showForm = true
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 16)
                        }
                    }
                }
            }
        }
        .background(EducateColors.background)
        .onAppear {
            let docenteCurso = viewModel.currentUser?.curso ?? ""
            let asignaciones = viewModel.getAsignacionesByDocente(viewModel.currentUser?.id ?? UUID())
            let cursoNombres = Set(asignaciones.compactMap { $0.cursoNombre })
            cursosDisponibles = viewModel.getAllCursos().filter { cursoNombres.contains($0.nombre) || $0.nombre == docenteCurso }
            if cursosDisponibles.isEmpty {
                estudiantes = viewModel.getEstudiantesPorCurso(docenteCurso)
            }
        }
        .sheet(isPresented: $showForm) {
            NotaFormView(
                isEditing: editNota != nil,
                materias: materias,
                selectedMateria: $selectedMateria,
                notaStr: $notaStr,
                comentario: $comentario
            ) {
                guard let est = selectedEstudiante, let notaVal = Double(notaStr), let mat = selectedMateria else { return }
                let formatter = DateFormatter()
                formatter.dateFormat = "dd/MM/yyyy"
                let fecha = formatter.string(from: Date())
                let docente = viewModel.currentUser
                if let existing = editNota {
                    var updated = existing
                    updated.materia = mat.nombre
                    updated.nota = notaVal
                    updated.comentario = comentario
                    updated.fecha = fecha
                    viewModel.updateNota(updated)
                } else {
                    let nueva = NotaModel(
                        estudianteId: est.id,
                        estudianteNombre: est.nombreCompleto,
                        materia: mat.nombre,
                        nota: notaVal,
                        comentario: comentario,
                        fecha: fecha,
                        docenteId: docente?.id ?? UUID()
                    )
                    viewModel.insertNota(nueva)
                }
                if let padreId = viewModel.getParentIdForStudent(est.id) {
                    viewModel.enviarNotificacion(NotificacionModel(
                        titulo: "Nueva nota registrada",
                        mensaje: "\(docente?.nombreCompleto ?? "Docente") ha registrado la nota de \(mat.nombre): \(notaStr)",
                        fecha: fecha,
                        emisorId: docente?.id ?? UUID(),
                        emisorNombre: docente?.nombreCompleto ?? "Docente",
                        receptorId: padreId,
                        receptorRol: "padre"
                    ))
                }
                viewModel.enviarNotificacion(NotificacionModel(
                    titulo: "Nota actualizada",
                    mensaje: "Tu nota de \(mat.nombre) ha sido registrada: \(notaStr)",
                    fecha: fecha,
                    emisorId: docente?.id ?? UUID(),
                    emisorNombre: docente?.nombreCompleto ?? "Docente",
                    receptorRol: "estudiante"
                ))
                    notas = loadNotas(estudiante: est)
                    showForm = false
            }
        }
    }

    func loadNotas(estudiante: UserModel) -> [NotaModel] {
        let todas = viewModel.getNotasByEstudianteId(estudiante.id)
        if let mat = selectedMateria {
            return todas.filter { $0.materia == mat.nombre }
        }
        return todas
    }
}

struct NotaDocenteCard: View {
    var nota: NotaModel
    var onEdit: () -> Void
    @EnvironmentObject var viewModel: EducateViewModel

    var colorNota: Color {
        if nota.nota >= 4.5 { return EducateColors.success }
        if nota.nota >= 3.5 { return EducateColors.warning }
        return EducateColors.danger
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(colorNota)
                .frame(width: 5)

            VStack(alignment: .leading, spacing: 2) {
                Text(nota.materia)
                    .font(EducateTypography.titleMedium)
                Text("Docente: \(viewModel.getDocenteNameById(nota.docenteId))")
                    .font(EducateTypography.labelSmall)
                    .foregroundColor(EducateColors.textSecondary)
                if let c = nota.comentario, !c.isEmpty {
                    Text(c)
                        .font(EducateTypography.bodySmall)
                        .foregroundColor(EducateColors.textSecondary)
                }
            }

            Spacer()

            Text(String(format: "%.1f", nota.nota))
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(colorNota)

            Button(action: onEdit) {
                Image(systemName: "pencil.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(EducateColors.primary)
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(10)
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }
}

struct NotaFormView: View {
    var isEditing: Bool
    var materias: [MateriaModel] = []
    @Binding var selectedMateria: MateriaModel?
    @Binding var notaStr: String
    @Binding var comentario: String
    var onSave: () -> Void

    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if !materias.isEmpty {
                    Picker("Materia", selection: $selectedMateria) {
                        Text("Seleccionar...").tag(nil as MateriaModel?)
                        ForEach(materias) { m in
                            Text(m.nombre).tag(m as MateriaModel?)
                        }
                    }
                }
                TextField("Nota (0.0 - 5.0)", text: $notaStr)
                    .keyboardType(.decimalPad)
                TextField("Comentario", text: $comentario)
            }
            .navigationTitle(isEditing ? "Editar Nota" : "Nueva Nota")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        onSave()
                    }
                    .disabled(selectedMateria == nil || notaStr.isEmpty || Double(notaStr) == nil)
                }
            }
        }
    }
}

struct EstudianteNotasView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var notas: [NotaModel] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Resumen Académico")
                .font(EducateTypography.headlineMedium)
                .padding(.horizontal, 16)
                .padding(.top, 8)

            if notas.isEmpty {
                Text("No hay notas registradas.")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
            } else {
                let promedio = notas.map { $0.nota }.reduce(0, +) / Double(notas.count)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Promedio General")
                            .font(EducateTypography.bodySmall)
                            .foregroundColor(EducateColors.textSecondary)
                        Text(String(format: "%.1f", promedio))
                            .font(.system(size: 36, weight: .bold))
                            .foregroundColor(colorParaNota(promedio))
                    }
                    Spacer()
                    Image(systemName: promedio >= 4.0 ? "star.fill" : "star.leadinghalf.filled")
                        .font(.system(size: 40))
                        .foregroundColor(colorParaNota(promedio))
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                .padding(.horizontal, 16)

                Text("Calificaciones por Materia")
                    .font(EducateTypography.headlineSmall)
                    .padding(.horizontal, 16)

                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(notas) { nota in
                            NotaCardView(
                                materia: nota.materia,
                                nota: nota.nota,
                                comentario: nota.comentario ?? "",
                                docenteNombre: viewModel.getDocenteNameById(nota.docenteId)
                            )
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }

            Spacer()
        }
        .background(EducateColors.background)
        .onAppear {
            if let estudianteId = viewModel.currentUser?.id {
                notas = viewModel.getNotasByEstudianteId(estudianteId)
            }
        }
    }

    func colorParaNota(_ nota: Double) -> Color {
        if nota >= 4.5 { return EducateColors.success }
        if nota >= 3.5 { return EducateColors.warning }
        return EducateColors.danger
    }
}

struct NotaCardView: View {
    var materia: String
    var nota: Double
    var comentario: String
    var docenteNombre: String = ""
    
    var colorNota: Color {
        if nota >= 4.5 { return EducateColors.success }
        if nota >= 3.5 { return EducateColors.warning }
        return EducateColors.danger
    }
    
    var body: some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 3)
                .fill(colorNota)
                .frame(width: 5)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(materia)
                    .font(EducateTypography.titleMedium)
                if !docenteNombre.isEmpty {
                    Text("Docente: \(docenteNombre)")
                        .font(EducateTypography.labelSmall)
                        .foregroundColor(EducateColors.textSecondary)
                }
                Text(comentario)
                    .font(EducateTypography.bodySmall)
                    .foregroundColor(EducateColors.textSecondary)
            }
            
            Spacer()
            
            Text(String(format: "%.1f", nota))
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(colorNota)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
    }
}


// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a InfoAppScreen.kt
// ─────────────────────────────────────────────────────────────────────────────
struct InfoAppView: View {
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        VStack(spacing: 0) {
            
            EducateTopBar(title: "Información", navigationPath: $navigationPath)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    Text("Información de la App")
                        .font(EducateTypography.headlineSmall)
                    
                    // Equivalente a Card { Text("Educate es una aplicación...") }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Educate es una aplicación para gestión académica estudiantil.")
                            .font(EducateTypography.bodyLarge)
                        Text("Permite visualizar notas, asistencia y pagos de manera rápida y sencilla.")
                            .font(EducateTypography.bodyMedium)
                            .foregroundColor(EducateColors.textSecondary)
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                    
                    // Características
                    VStack(alignment: .leading, spacing: 10) {
                        InfoFeatureRow(icon: "note.text",           text: "Consulta de notas en tiempo real")
                        InfoFeatureRow(icon: "checkmark.circle",    text: "Control de asistencia digital")
                        InfoFeatureRow(icon: "dollarsign.circle",   text: "Gestión de pagos y mensualidades")
                        InfoFeatureRow(icon: "bell.fill",           text: "Comunicados institucionales")
                        InfoFeatureRow(icon: "person.3.fill",       text: "Roles: Admin, Docente, Padre, Estudiante")
                    }
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                    
                    Text("Versión: 1.0.0")
                        .font(EducateTypography.labelSmall)
                        .foregroundColor(.gray)
                }
                .padding(16)
            }
            .background(EducateColors.background)
            
            EducateTabBar(navigationPath: $navigationPath, selectedTab: .info)
        }
        .navigationBarHidden(true)
    }
}

struct InfoFeatureRow: View {
    var icon: String
    var text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(EducateColors.primary)
                .frame(width: 24)
            Text(text)
                .font(EducateTypography.bodyMedium)
        }
    }
}


// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a CreditosScreen.kt
// ─────────────────────────────────────────────────────────────────────────────
struct CreditosView: View {
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        VStack(spacing: 0) {
            
            EducateTopBar(title: "Créditos", navigationPath: $navigationPath)
            
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Logo
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .padding(.top, 20)
                    
                    Text("Créditos")
                        .font(EducateTypography.headlineSmall)
                    
                    // Equivalente a Card { Text("Aplicación desarrollada por:") Text("Camilo Castro") }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Aplicación desarrollada por:")
                            .font(EducateTypography.titleMedium)
                        
                        CreditoPersonaView(nombre: "Camilo Castro",
                                           rol: "Desarrollador Principal",
                                           icon: "person.fill")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                    
                    // Tecnologías usadas
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tecnologías")
                            .font(EducateTypography.titleMedium)
                        
                        TechRow(icon: "swift",     nombre: "Swift + SwiftUI",  desc: "UI Declarativa")
                        TechRow(icon: "cylinder",  nombre: "UserDefaults",     desc: "Persistencia Local")
                        TechRow(icon: "network",   nombre: "URLSession",       desc: "Servicios en línea")
                        TechRow(icon: "iphone",    nombre: "Xcode + iOS 16+",  desc: "Plataforma de desarrollo")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(color: .black.opacity(0.05), radius: 3, y: 1)
                    
                    Text("v1.1.0 (iOS Edition) — 2026")
                        .font(EducateTypography.labelSmall)
                        .foregroundColor(.gray)
                        .padding(.bottom, 20)
                }
                .padding(16)
            }
            .background(EducateColors.background)
            
            EducateTabBar(navigationPath: $navigationPath, selectedTab: .info)
        }
        .navigationBarHidden(true)
    }
}

struct CreditoPersonaView: View {
    var nombre: String
    var rol: String
    var icon: String
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(EducateColors.purpleLight)
                    .frame(width: 48, height: 48)
                Image(systemName: icon)
                    .foregroundColor(EducateColors.primary)
                    .font(.system(size: 22))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(nombre)
                    .font(EducateTypography.titleMedium)
                Text(rol)
                    .font(EducateTypography.bodySmall)
                    .foregroundColor(EducateColors.textSecondary)
            }
        }
    }
}

struct TechRow: View {
    var icon: String
    var nombre: String
    var desc: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(EducateColors.primary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(nombre).font(EducateTypography.bodyMedium)
                Text(desc).font(EducateTypography.bodySmall)
                    .foregroundColor(EducateColors.textSecondary)
            }
        }
    }
}

struct DirectorDashboardView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    @State private var ranking: [(UserModel, Double)] = []
    @State private var promedioGeneral: Double = 0
    @State private var firstPlace: (UserModel, Double)? = nil
    @State private var showObsSheet = false
    @State private var selectedEstudiante: UserModel? = nil
    @State private var obsTipo = "positiva"
    @State private var obsDescripcion = ""

    var body: some View {
        VStack(spacing: 0) {
            EducateTopBar(title: "Panel de Director", navigationPath: $navigationPath)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Curso: \(viewModel.currentUser?.curso ?? "Sin asignar")")
                        .font(EducateTypography.headlineMedium)

                    if let first = firstPlace {
                        VStack(spacing: 8) {
                            Text("Primer Puesto")
                                .font(EducateTypography.titleMedium)
                            Text(first.0.nombreCompleto)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(EducateColors.success)
                            Text(String(format: "Promedio: %.1f", first.1))
                                .font(EducateTypography.bodyMedium)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(EducateColors.purpleLight)
                        .cornerRadius(12)
                    }

                    Text("Promedio General del Curso: \(String(format: "%.1f", promedioGeneral))")
                        .font(EducateTypography.titleMedium)

                    Text("Ranking de Estudiantes")
                        .font(EducateTypography.headlineSmall)

                    ForEach(Array(ranking.enumerated()), id: \.element.0.id) { index, item in
                        HStack {
                            Text("#\(index + 1)")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(index == 0 ? EducateColors.warning : .gray)
                                .frame(width: 40)
                            VStack(alignment: .leading) {
                                Text(item.0.nombreCompleto)
                                    .font(EducateTypography.bodyMedium)
                                Text(String(format: "Prom: %.1f", item.1))
                                    .font(EducateTypography.bodySmall)
                                    .foregroundColor(colorParaRanking(item.1))
                            }
                            Spacer()
                            Button {
                                selectedEstudiante = item.0
                                obsTipo = "positiva"
                                obsDescripcion = ""
                                showObsSheet = true
                            } label: {
                                Image(systemName: "note.text.badge.plus")
                                    .foregroundColor(EducateColors.primary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.white)
                        .cornerRadius(8)
                        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
                    }

                    Button {
                        selectedEstudiante = nil
                        obsTipo = "incidente"
                        obsDescripcion = ""
                        showObsSheet = true
                    } label: {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                            Text("Reportar Incidente del Curso")
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(EducateColors.danger)
                        .cornerRadius(10)
                    }
                }
                .padding(16)
            }
            .background(EducateColors.background)
        }
        .navigationBarHidden(true)
        .onAppear { loadData() }
        .sheet(isPresented: $showObsSheet) {
            NavigationStack {
                Form {
                    if let est = selectedEstudiante {
                        Section("Estudiante") {
                            Text(est.nombreCompleto)
                        }
                    }
                    Section("Tipo") {
                        Picker("Tipo", selection: $obsTipo) {
                            Text("Positiva").tag("positiva")
                            Text("Negativa").tag("negativa")
                            Text("Incidente").tag("incidente")
                        }
                    }
                    Section("Descripción") {
                        TextEditor(text: $obsDescripcion)
                            .frame(minHeight: 100)
                    }
                }
                .navigationTitle(selectedEstudiante != nil ? "Nueva Observación" : "Reportar Incidente")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showObsSheet = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Guardar") {
                            let formatter = DateFormatter()
                            formatter.dateFormat = "dd/MM/yyyy HH:mm"
                            let obs = ObservacionModel(
                                estudianteId: selectedEstudiante?.id ?? UUID(),
                                estudianteNombre: selectedEstudiante?.nombreCompleto ?? "Curso",
                                docenteId: viewModel.currentUser?.id ?? UUID(),
                                docenteNombre: viewModel.currentUser?.nombreCompleto ?? "",
                                tipo: obsTipo,
                                descripcion: obsDescripcion,
                                fecha: formatter.string(from: Date()),
                                notificadoPadre: true
                            )
                            viewModel.insertObservacion(obs)
                            showObsSheet = false
                        }
                        .disabled(obsDescripcion.isEmpty)
                    }
                }
            }
        }
    }

    func loadData() {
        guard let curso = viewModel.currentUser?.curso else { return }
        ranking = viewModel.getRankingEstudiantes(curso: curso)
        promedioGeneral = viewModel.getPromedioGeneral(curso: curso)
        firstPlace = viewModel.getFirstPlace(curso: curso)
    }

    func colorParaRanking(_ nota: Double) -> Color {
        if nota >= 4.5 { return EducateColors.success }
        if nota >= 3.5 { return EducateColors.warning }
        return EducateColors.danger
    }
}

struct NotificacionesView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    @State private var notificaciones: [NotificacionModel] = []
    @State private var showNewNotif = false
    @State private var showEditNotif = false
    @State private var editingNotif: NotificacionModel? = nil
    @State private var editNotifTitulo = ""
    @State private var editNotifMensaje = ""
    @State private var deleteNotif: NotificacionModel? = nil
    @State private var showDeleteAlert = false
    @State private var titulo = ""
    @State private var mensaje = ""
    @State private var tipoReceptor = "todos"
    @State private var selectedPadre: UserModel? = nil
    @State private var padres: [UserModel] = []
    @State private var filtroFecha = Date()

    var opciones: [(String, String)] {
        if viewModel.currentUser?.rol == "docente" {
            return [("padre", "Padres"), ("personal", "Personalizado")]
        }
        return [("todos", "Todos"), ("docente", "Docentes"), ("padre", "Padres"), ("personal", "Personalizado")]
    }

    var body: some View {
        VStack(spacing: 0) {
            EducateTopBar(title: "Notificaciones", navigationPath: $navigationPath)

            if viewModel.currentUser?.rol == "docente" || viewModel.currentUser?.rol == "admin" {
                Button {
                    padres = viewModel.getAllUsers().filter { $0.rol == "padre" }
                    showNewNotif = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                        Text("Nueva Notificación")
                    }
                    .font(EducateTypography.titleMedium)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(EducateColors.primary)
                    .cornerRadius(10)
                }
                .padding(16)
            }

            // Filtro por fecha
            DatePicker("Filtrar por fecha", selection: $filtroFecha, displayedComponents: .date)
                .datePickerStyle(.compact)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)

            if notificaciones.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "bell.slash")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    Text("No hay notificaciones")
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(EducateColors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            } else {
                List {
                    ForEach(notificaciones) { notif in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(notif.titulo)
                                        .font(EducateTypography.titleMedium)
                                    Spacer()
                                    Text(notif.fecha)
                                        .font(EducateTypography.labelSmall)
                                        .foregroundColor(.gray)
                                }
                                Text(notif.mensaje)
                                    .font(EducateTypography.bodyMedium)
                                    .foregroundColor(EducateColors.textSecondary)
                                Text("De: \(notif.emisorNombre)")
                                    .font(EducateTypography.bodySmall)
                                    .foregroundColor(EducateColors.primary)
                            }
                            if viewModel.currentUser?.rol == "admin" || viewModel.currentUser?.id == notif.emisorId {
                                VStack(spacing: 4) {
                                    Button {
                                        editNotifTitulo = notif.titulo
                                        editNotifMensaje = notif.mensaje
                                        editingNotif = notif
                                        showEditNotif = true
                                    } label: {
                                        Image(systemName: "pencil.circle.fill")
                                            .foregroundColor(EducateColors.primary)
                                            .font(.system(size: 20))
                                    }
                                    .buttonStyle(.plain)
                                    Button {
                                        deleteNotif = notif
                                        showDeleteAlert = true
                                    } label: {
                                        Image(systemName: "trash.circle.fill")
                                            .foregroundColor(.red)
                                            .font(.system(size: 20))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.leading, 8)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
                .listStyle(.plain)
            }

            Spacer()
        }
        .navigationBarHidden(true)
        .background(EducateColors.background)
        .onAppear {
            notificaciones = viewModel.getNotificaciones()
        }
        .onChange(of: filtroFecha) { _, _ in
            let allNotifs = viewModel.getNotificaciones()
            let f = DateFormatter(); f.dateFormat = "dd/MM/yyyy"
            let fechaStr = f.string(from: filtroFecha)
            notificaciones = allNotifs.filter { $0.fecha.hasPrefix(fechaStr) || $0.fecha.contains(fechaStr) }
        }
        .alert("Eliminar notificación", isPresented: $showDeleteAlert, presenting: deleteNotif) { notif in
            Button("Cancelar", role: .cancel) { }
            Button("Eliminar", role: .destructive) {
                viewModel.deleteNotificacion(id: notif.id)
                notificaciones = viewModel.getNotificaciones()
            }
        } message: { notif in
            Text("¿Eliminar \"\(notif.titulo)\"?")
        }
        .sheet(isPresented: $showNewNotif) {
            NavigationStack {
                Form {
                    TextField("Título", text: $titulo)
                    TextField("Mensaje", text: $mensaje)
                    Section("Enviar a:") {
                        ForEach(opciones, id: \.0) { opcion in
                            HStack {
                                Text(opcion.1)
                                Spacer()
                                if tipoReceptor == opcion.0 {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { tipoReceptor = opcion.0; selectedPadre = nil }
                        }
                    }
                    if tipoReceptor == "personal" && !padres.isEmpty {
                        Section("Seleccionar padre") {
                            Picker("Padre", selection: $selectedPadre) {
                                Text("Seleccionar...").tag(nil as UserModel?)
                                ForEach(padres) { p in
                                    Text(p.nombreCompleto).tag(p as UserModel?)
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Nueva Notificación")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancelar") { showNewNotif = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Enviar") {
                            let formatter = DateFormatter()
                            formatter.dateFormat = "dd/MM/yyyy HH:mm"
                            let notif: NotificacionModel
                            if tipoReceptor == "personal", let padre = selectedPadre {
                                notif = NotificacionModel(
                                    titulo: titulo, mensaje: mensaje,
                                    fecha: formatter.string(from: Date()),
                                    emisorId: viewModel.currentUser?.id ?? UUID(),
                                    emisorNombre: viewModel.currentUser?.nombreCompleto ?? "",
                                    receptorId: padre.id,
                                    receptorRol: "padre"
                                )
                            } else {
                                notif = NotificacionModel(
                                    titulo: titulo, mensaje: mensaje,
                                    fecha: formatter.string(from: Date()),
                                    emisorId: viewModel.currentUser?.id ?? UUID(),
                                    emisorNombre: viewModel.currentUser?.nombreCompleto ?? "",
                                    receptorRol: tipoReceptor
                                )
                            }
                            viewModel.enviarNotificacion(notif)
                            notificaciones = viewModel.getNotificaciones()
                            showNewNotif = false
                            titulo = ""
                            mensaje = ""
                            selectedPadre = nil
                        }
                        .disabled(titulo.isEmpty || mensaje.isEmpty || (tipoReceptor == "personal" && selectedPadre == nil))
                    }
                }
            }
        }
        .sheet(isPresented: $showEditNotif) {
            if let notif = editingNotif {
                NavigationStack {
                    Form {
                        Section("Editar notificación") {
                            TextField("Título", text: $editNotifTitulo)
                            TextField("Mensaje", text: $editNotifMensaje)
                        }
                    }
                    .navigationTitle("Editar Notificación")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancelar") { showEditNotif = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Guardar") {
                                var updated = notif
                                updated.titulo = editNotifTitulo
                                updated.mensaje = editNotifMensaje
                                viewModel.updateNotificacion(updated)
                                notificaciones = viewModel.getNotificaciones()
                                showEditNotif = false
                            }
                            .disabled(editNotifTitulo.isEmpty || editNotifMensaje.isEmpty)
                        }
                    }
                }
            }
        }
    }
}
