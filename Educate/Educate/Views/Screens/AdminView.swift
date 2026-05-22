import SwiftUI
import PhotosUI

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a AdminScreen.kt
//
// Android → iOS:
//   ScrollableTabRow        →  Picker con .segmented o TabView custom
//   Toast.makeText()        →  Alert temporal con @State showToast
//   verticalScroll          →  ScrollView
//   rememberCoroutineScope  →  Task { } / DispatchQueue
// ─────────────────────────────────────────────────────────────────────────────
struct AdminView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @Binding var navigationPath: NavigationPath
    
    @State private var selectedTab = 0
    @State private var toastMessage: String? = nil
    
    let tabs = ["Reg. Docente", "Reg. Estudiante", "Cursos", "Materias", "Notificar", "Gestionar"]
    
    var body: some View {
        VStack(spacing: 0) {
            
            EducateTopBar(title: "Panel de Administración", navigationPath: $navigationPath)
            
            // ScrollableTabRow equivalente con ScrollView horizontal
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(0..<tabs.count, id: \.self) { i in
                        Button {
                            withAnimation { selectedTab = i }
                        } label: {
                            VStack(spacing: 4) {
                                Text(tabs[i])
                                    .font(.system(size: 14, weight: selectedTab == i ? .semibold : .regular))
                                    .foregroundColor(selectedTab == i ? EducateColors.primary : .gray)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                
                                Rectangle()
                                    .fill(selectedTab == i ? EducateColors.primary : Color.clear)
                                    .frame(height: 2)
                            }
                        }
                    }
                }
            }
            .background(Color.white)
            .shadow(color: .black.opacity(0.08), radius: 2, y: 2)
            
            // Contenido de cada pestaña
            Group {
                switch selectedTab {
                case 0: DocenteFormView(viewModel: viewModel, onSave: { docente in
                    viewModel.insertUser(docente)
                    toastMessage = "Docente registrado"
                })
                case 1: EstudiantePadreFormView(guardarCallback: {
                    toastMessage = "Vínculo(s) Estudiante/Padre creado(s)"
                })
                case 2: CursoFormView(viewModel: viewModel, onSave: {
                    toastMessage = "Curso creado"
                })
                case 3: MateriasAdminView()
                case 4: NotificacionFormView(onSend: { notif in
                    viewModel.enviarNotificacion(notif)
                    toastMessage = "Notificación enviada"
                })
                case 5: GestionUsuariosView()
                default: EmptyView()
                }
            }
            
            Spacer()
        }
        .navigationBarHidden(true)
        .background(EducateColors.background.ignoresSafeArea())
        // Equivalente a Toast.makeText() — overlay temporal
        .overlay(alignment: .bottom) {
            if let msg = toastMessage {
                Text(msg)
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Color.black.opacity(0.75))
                    .cornerRadius(20)
                    .padding(.bottom, 40)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                            withAnimation { toastMessage = nil }
                        }
                    }
            }
        }
        .animation(.easeInOut, value: toastMessage)
    }
}

// MARK: - DocenteForm
struct DocenteFormView: View {
    var viewModel: EducateViewModel
    var onSave: (UserModel) -> Void
    
    @State private var username  = ""
    @State private var password  = ""
    @State private var fullName  = ""
    @State private var document  = ""
    @State private var telefono  = ""
    @State private var direccion = ""
    @State private var email     = ""
    @State private var contactoEmergencia = ""
    @State private var telefonoEmergencia = ""
    @State private var valorContrato = ""
    @State private var selectedCurso: CursoModel? = nil
    @State private var cursos: [CursoModel] = []
    @State private var selectedMaterias: Set<UUID> = []
    @State private var materiasDisponibles: [MateriaModel] = []
    
    var formValido: Bool {
        !username.isEmpty && !password.isEmpty && !fullName.isEmpty
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Registrar Docente")
                    .font(EducateTypography.headlineSmall)
                
                AdminTextField("Usuario", text: $username)
                AdminTextField("Contraseña", text: $password, isSecure: true)
                AdminTextField("Nombre Completo", text: $fullName)
                AdminTextField("Documento", text: $document)
                    .keyboardType(.numberPad)
                AdminTextField("Teléfono", text: $telefono)
                    .keyboardType(.phonePad)
                AdminTextField("Dirección", text: $direccion)
                AdminTextField("Correo electrónico", text: $email)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                AdminTextField("Contacto de emergencia", text: $contactoEmergencia)
                AdminTextField("Tel. emergencia", text: $telefonoEmergencia)
                    .keyboardType(.phonePad)
                AdminTextField("Valor del contrato", text: $valorContrato)
                    .keyboardType(.decimalPad)
                
                if !cursos.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Curso Asignado (lo convierte en Director)")
                            .font(EducateTypography.bodySmall)
                            .foregroundColor(.gray)
                        Picker("Curso", selection: $selectedCurso) {
                            Text("Ninguno (no es director)").tag(nil as CursoModel?)
                            ForEach(cursos) { c in
                                Text(c.nombre).tag(c as CursoModel?)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(10)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
                        .cornerRadius(8)
                    }
                }
                
                if !materiasDisponibles.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Materias asignadas")
                            .font(EducateTypography.bodySmall)
                            .foregroundColor(.gray)
                        ForEach(materiasDisponibles) { mat in
                            HStack {
                                Image(systemName: selectedMaterias.contains(mat.id) ? "checkmark.square.fill" : "square")
                                    .foregroundColor(EducateColors.primary)
                                Text(mat.nombre)
                                    .font(EducateTypography.bodyMedium)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if selectedMaterias.contains(mat.id) {
                                    selectedMaterias.remove(mat.id)
                                } else {
                                    selectedMaterias.insert(mat.id)
                                }
                            }
                        }
                    }
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(8)
                }
                
                Button {
                    let selectedMateriasList = materiasDisponibles.filter { selectedMaterias.contains($0.id) }
                    let materiaStr = selectedMateriasList.map { $0.nombre }.joined(separator: ", ")
                    let docente = UserModel(
                        username: username, clave: password,
                        nombreCompleto: fullName, rol: "docente",
                        documento: document, telefono: telefono,
                        materias: materiaStr,
                        curso: selectedCurso?.nombre,
                        esDirector: selectedCurso != nil,
                        direccion: direccion,
                        contactoEmergencia: contactoEmergencia,
                        telefonoEmergencia: telefonoEmergencia
                    )
                    onSave(docente)
                    username = ""; password = ""; fullName = ""
                    document = ""; telefono = ""; direccion = ""; email = ""
                    contactoEmergencia = ""; telefonoEmergencia = ""; valorContrato = ""
                    selectedCurso = nil; selectedMaterias = []
                } label: {
                    Text("Guardar Docente")
                        .font(EducateTypography.titleMedium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(formValido ? EducateColors.primary : Color.gray)
                        .cornerRadius(10)
                }
                .disabled(!formValido)
                .padding(.top, 8)
            }
            .padding(16)
        }
        .onAppear {
            cursos = viewModel.getAllCursos()
            materiasDisponibles = viewModel.getAllMaterias()
        }
    }
}

// MARK: - EstudiantePadreForm (multi-estudiante, tipo padre, foto perfil, acudiente)
struct EstudiantePadreFormView: View {
    var guardarCallback: () -> Void
    @EnvironmentObject var viewModel: EducateViewModel

    @State private var cursos: [CursoModel] = []

    // Padre / Acudiente
    @State private var pUsername = ""
    @State private var pPassword = ""
    @State private var pFullName = ""
    @State private var pPhone = ""
    @State private var pDocumento = ""
    @State private var tipoAcudiente = "Padre"

    let tiposAcudiente = ["Padre", "Madre", "Acudiente", "Otro"]

    // Segundo acudiente (opcional)
    @State private var crearSegundoAcudiente = false
    @State private var sUsername = ""
    @State private var sPassword = ""
    @State private var sFullName = ""
    @State private var sPhone = ""
    @State private var sTipoAcudiente = "Acudiente"

    // Contacto de emergencia
    @State private var emergenciaNombre = ""
    @State private var emergenciaTelefono = ""
    @State private var direccion = ""

    // Estudiantes
    @State private var estudiantes: [EstudianteFormData] = [EstudianteFormData()]
    @State private var showFotoPicker = false
    @State private var fotoPickerTarget: UUID? = nil
    @State private var fotoPickerItem: PhotosPickerItem? = nil

    struct EstudianteFormData: Identifiable {
        var id = UUID()
        var username = ""
        var password = ""
        var fullName = ""
        var documento = ""
        var cursoId: UUID? = nil
        var fechaMatricula = Date()
        var fotoData: Data? = nil
    }

    var formValido: Bool {
        !pFullName.isEmpty &&
        !estudiantes.isEmpty &&
        estudiantes.allSatisfy { !$0.fullName.isEmpty && $0.cursoId != nil }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Datos del Acudiente Principal")
                    .font(EducateTypography.titleMedium)

                Picker("Tipo", selection: $tipoAcudiente) {
                    ForEach(tiposAcudiente, id: \.self) { t in
                        Text(t).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.bottom, 4)

                AdminTextField("Usuario (opcional)", text: $pUsername)
                    .autocapitalization(.none)
                AdminTextField("Contraseña (opcional)", text: $pPassword, isSecure: true)
                HStack {
                    AdminTextField("Nombre Completo", text: $pFullName)
                }
                AdminTextField("Documento", text: $pDocumento)
                AdminTextField("Teléfono", text: $pPhone).keyboardType(.phonePad)
                Text("Si deja usuario y contraseña en blanco, se creará automáticamente.")
                    .font(EducateTypography.bodySmall).foregroundColor(.gray)

                Divider()

                Toggle("¿Desea agregar otro acudiente?", isOn: $crearSegundoAcudiente)
                    .tint(EducateColors.primary)

                if crearSegundoAcudiente {
                    Text("Segundo Acudiente")
                        .font(EducateTypography.titleMedium)
                    Picker("Tipo", selection: $sTipoAcudiente) {
                        ForEach(tiposAcudiente, id: \.self) { t in
                            Text(t).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 4) {
                        Toggle("¿Crear usuario para el acudiente?", isOn: .constant(true))
                            .disabled(true)
                            .tint(EducateColors.primary)
                        Text("El segundo acudiente tendrá acceso al sistema.")
                            .font(EducateTypography.bodySmall).foregroundColor(.gray)
                    }

                    AdminTextField("Usuario", text: $sUsername)
                        .autocapitalization(.none)
                    AdminTextField("Contraseña", text: $sPassword, isSecure: true)
                    AdminTextField("Nombre Completo", text: $sFullName)
                    AdminTextField("Teléfono", text: $sPhone).keyboardType(.phonePad)
                }

                Divider()

                Text("Contacto de Emergencia")
                    .font(EducateTypography.titleMedium)
                AdminTextField("Nombre contacto emergencia", text: $emergenciaNombre)
                AdminTextField("Teléfono emergencia", text: $emergenciaTelefono).keyboardType(.phonePad)
                AdminTextField("Dirección de residencia", text: $direccion)

                Divider()

                Text("Registro de Estudiantes")
                    .font(EducateTypography.titleMedium)

                ForEach($estudiantes) { $est in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Estudiante #\(estudiantes.firstIndex(where: { $0.id == est.id })! + 1)")
                                .font(EducateTypography.bodyMedium)
                                .foregroundColor(EducateColors.primary)
                            Spacer()
                            if estudiantes.count > 1 {
                                Button {
                                    estudiantes.removeAll { $0.id == est.id }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        AdminTextField("Nombre Completo", text: $est.fullName)
                        AdminTextField("Documento", text: $est.documento)
                        AdminTextField("Usuario (opcional)", text: $est.username)
                            .autocapitalization(.none)
                        AdminTextField("Contraseña (opcional)", text: $est.password, isSecure: true)

                        if !cursos.isEmpty {
                            Picker("Curso", selection: $est.cursoId) {
                                Text("Seleccionar curso").tag(nil as UUID?)
                                ForEach(cursos) { c in
                                    Text(c.nombre).tag(c.id as UUID?)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding(10)
                            .background(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
                            .cornerRadius(8)
                        }

                        DatePicker("Fecha de matrícula", selection: $est.fechaMatricula, displayedComponents: .date)

                        // Foto de perfil
                        HStack {
                            if let data = est.fotoData, let uiImage = UIImage(data: data) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 60, height: 60)
                                    .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 60, height: 60)
                                    .overlay(Image(systemName: "person.fill").foregroundColor(.gray))
                            }
                            Button {
                                showFotoPicker = true
                                fotoPickerTarget = est.id
                            } label: {
                                Text("Subir foto de perfil")
                                    .font(EducateTypography.bodySmall)
                                    .foregroundColor(EducateColors.primary)
                            }
                        }
                    }
                    .padding(12)
                    .background(EducateColors.purpleLight.opacity(0.3))
                    .cornerRadius(10)
                }

                Button {
                    estudiantes.append(EstudianteFormData())
                } label: {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Agregar otro estudiante")
                    }
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(EducateColors.primary)
                }

                Button {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "dd/MM/yyyy"
                    let autoUsername = "acudiente_\(Int(Date().timeIntervalSince1970))"

                    // Crear acudiente principal
                    let parentUsername = pUsername.isEmpty ? autoUsername : pUsername
                    let parentPassword = pPassword.isEmpty ? "123456" : pPassword
                    let parentRol = tipoAcudiente == "Padre" || tipoAcudiente == "Madre" ? "padre" : "padre"
                    let parent = UserModel(
                        username: parentUsername, clave: parentPassword,
                        nombreCompleto: pFullName, rol: parentRol,
                        documento: pDocumento, telefono: pPhone,
                        direccion: direccion,
                        contactoEmergencia: emergenciaNombre,
                        telefonoEmergencia: emergenciaTelefono
                    )
                    viewModel.insertUser(parent)

                    // Segundo acudiente
                    if crearSegundoAcudiente && !sFullName.isEmpty {
                        let sUser = sUsername.isEmpty ? "acudiente2_\(Int(Date().timeIntervalSince1970))" : sUsername
                        let sPass = sPassword.isEmpty ? "123456" : sPassword
                        let secondParent = UserModel(
                            username: sUser, clave: sPass,
                            nombreCompleto: sFullName, rol: "padre",
                            telefono: sPhone,
                            direccion: direccion,
                            contactoEmergencia: emergenciaNombre,
                            telefonoEmergencia: emergenciaTelefono
                        )
                        viewModel.insertUser(secondParent)
                    }

                    // Crear cada estudiante con el mismo acudiente
                    for est in estudiantes {
                        let fechaStr = formatter.string(from: est.fechaMatricula)
                        let student = UserModel(
                            username: est.username.isEmpty ? "est_\(Int(Date().timeIntervalSince1970))_\(estudiantes.firstIndex(where: { $0.id == est.id })!)" : est.username,
                            clave: est.password.isEmpty ? "123456" : est.password,
                            nombreCompleto: est.fullName, rol: "estudiante",
                            documento: est.documento,
                            curso: cursos.first(where: { $0.id == est.cursoId })?.nombre,
                            idAcudiente: parent.id,
                            direccion: direccion,
                            contactoEmergencia: emergenciaNombre,
                            telefonoEmergencia: emergenciaTelefono,
                            fechaMatricula: fechaStr
                        )
                        viewModel.insertUser(student)
                    }

                    // Limpiar formulario
                    pUsername = ""; pPassword = ""; pFullName = ""; pPhone = ""; pDocumento = ""
                    sUsername = ""; sPassword = ""; sFullName = ""; sPhone = ""
                    emergenciaNombre = ""; emergenciaTelefono = ""; direccion = ""
                    estudiantes = [EstudianteFormData()]
                    crearSegundoAcudiente = false
                    guardarCallback()
                } label: {
                    Text("Guardar \(estudiantes.count) Estudiante(s)")
                        .font(EducateTypography.titleMedium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(formValido ? EducateColors.primary : Color.gray)
                        .cornerRadius(10)
                }
                .disabled(!formValido)
                .padding(.top, 8)
            }
            .padding(16)
        }
        .onAppear {
            cursos = viewModel.getAllCursos()
        }
        .photosPicker(isPresented: $showFotoPicker, selection: $fotoPickerItem, matching: .images)
        .onChange(of: fotoPickerItem) { _, item in
            guard let item = item, let targetId = fotoPickerTarget else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    if let idx = estudiantes.firstIndex(where: { $0.id == targetId }) {
                        estudiantes[idx].fotoData = data
                    }
                }
            }
            fotoPickerItem = nil
            fotoPickerTarget = nil
        }
    }
}

// MARK: - CursoForm
struct CursoFormView: View {
    var viewModel: EducateViewModel
    var onSave: () -> Void

    @State private var nombre = ""
    @State private var descripcion = ""
    @State private var cursos: [CursoModel] = []
    @State private var padreSeleccionado: CursoModel? = nil
    @State private var esSubCurso = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Crear Curso")
                    .font(EducateTypography.headlineSmall)

                AdminTextField("Nombre del curso (Ej: 9-A)", text: $nombre)
                AdminTextField("Descripción (opcional)", text: $descripcion)

                Toggle("¿Es sub-curso de otro grado?", isOn: $esSubCurso)
                    .tint(EducateColors.primary)

                if esSubCurso {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Curso padre").font(EducateTypography.bodySmall).foregroundColor(.gray)
                        Picker("Curso padre", selection: $padreSeleccionado) {
                            Text("Seleccionar...").tag(nil as CursoModel?)
                            ForEach(cursos.filter { $0.cursoPadreId == nil }) { c in
                                Text(c.nombre).tag(c as CursoModel?)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(10)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
                        .cornerRadius(8)
                    }
                }

                Button {
                    let curso = CursoModel(
                        nombre: nombre,
                        descripcion: descripcion,
                        cursoPadreId: esSubCurso ? padreSeleccionado?.id : nil
                    )
                    viewModel.insertCurso(curso)
                    cursos = viewModel.getAllCursos()
                    nombre = ""; descripcion = ""; padreSeleccionado = nil; esSubCurso = false
                    onSave()
                } label: {
                    Text("Crear Curso")
                        .font(EducateTypography.titleMedium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(EducateColors.primary)
                        .cornerRadius(10)
                }
                .disabled(nombre.isEmpty || (esSubCurso && padreSeleccionado == nil))

                if !cursos.isEmpty {
                    Divider().padding(.vertical, 8)
                    Text("Cursos existentes")
                        .font(EducateTypography.titleMedium)
                    ForEach(cursos) { curso in
                        HStack {
                            VStack(alignment: .leading) {
                                HStack {
                                    if curso.cursoPadreId != nil {
                                        Image(systemName: "arrow.right")
                                            .font(EducateTypography.labelSmall)
                                            .foregroundColor(.gray)
                                    }
                                    Text(curso.nombre)
                                        .font(EducateTypography.bodyMedium)
                                }
                                if let d = curso.descripcion {
                                    Text(d)
                                        .font(EducateTypography.bodySmall)
                                        .foregroundColor(EducateColors.textSecondary)
                                }
                            }
                            Spacer()
                            Button {
                                viewModel.deleteCurso(id: curso.id)
                                cursos = viewModel.getAllCursos()
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundColor(EducateColors.danger)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.white)
                        .cornerRadius(8)
                    }
                }
            }
            .padding(16)
        }
        .onAppear {
            cursos = viewModel.getAllCursos()
        }
    }
}

// MARK: - MateriasAdmin (crear materias, asignar a docentes+grados, horarios)
struct MateriasAdminView: View {
    @EnvironmentObject var viewModel: EducateViewModel

    @State private var materiaNombre = ""
    @State private var materiaDesc = ""
    @State private var materias: [MateriaModel] = []

    @State private var selectedMateria: MateriaModel? = nil
    @State private var selectedDocente: UserModel? = nil
    @State private var selectedCurso: CursoModel? = nil
    @State private var docentes: [UserModel] = []
    @State private var cursos: [CursoModel] = []
    @State private var asignaciones: [AsignacionMateriaModel] = []

    // Horarios
    @State private var showHorarioSheet = false
    @State private var horarioDocente: UserModel? = nil
    @State private var horariosDocente: [HorarioModel] = []
    @State private var hDia = "Lunes"
    @State private var hHoraInicio = Date()
    @State private var hHoraFin = Date()
    @State private var hMateria: MateriaModel? = nil
    @State private var hCurso: CursoModel? = nil
    let dias = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Crear Materia")
                    .font(EducateTypography.headlineSmall)
                AdminTextField("Nombre de la materia", text: $materiaNombre)
                AdminTextField("Descripción (opcional)", text: $materiaDesc)
                Button {
                    let m = MateriaModel(nombre: materiaNombre, descripcion: materiaDesc)
                    viewModel.insertMateria(m)
                    materiaNombre = ""; materiaDesc = ""
                    materias = viewModel.getAllMaterias()
                } label: {
                    Text("Guardar Materia")
                        .font(EducateTypography.titleMedium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(materiaNombre.isEmpty ? Color.gray : EducateColors.primary)
                        .cornerRadius(10)
                }
                .disabled(materiaNombre.isEmpty)

                if !materias.isEmpty {
                    Divider()
                    Text("Materias existentes")
                        .font(EducateTypography.titleMedium)
                    ForEach(materias) { m in
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 6) {
                                let asigns = asignaciones.filter { $0.materiaId == m.id }
                                if asigns.isEmpty {
                                    Text("Sin docentes asignados")
                                        .font(EducateTypography.bodySmall).foregroundColor(.gray)
                                }
                                ForEach(asigns) { a in
                                    HStack {
                                        Text("\(a.docenteNombre) (\(a.cursoNombre ?? ""))")
                                            .font(EducateTypography.bodySmall)
                                        Spacer()
                                        Button {
                                            viewModel.deleteAsignacion(id: a.id)
                                            asignaciones = viewModel.getAllAsignaciones()
                                        } label: {
                                            Image(systemName: "xmark.circle.fill").font(.caption).foregroundColor(.red)
                                        }
                                    }
                                    let hors = viewModel.getHorariosByDocente(a.docenteId).filter { $0.materiaId == m.id }
                                    ForEach(hors) { h in
                                        Text("  🕐 \(h.diaSemana) \(h.horaInicio)-\(h.horaFin)")
                                            .font(EducateTypography.labelSmall).foregroundColor(.blue)
                                    }
                                }
                                Button {
                                    viewModel.deleteMateria(id: m.id)
                                    materias = viewModel.getAllMaterias()
                                } label: {
                                    Label("Eliminar materia", systemImage: "trash")
                                        .font(EducateTypography.bodySmall).foregroundColor(.red)
                                }
                            }
                            .padding(.leading, 8)
                        } label: {
                            HStack {
                                Text(m.nombre)
                                    .font(EducateTypography.bodyMedium)
                                Spacer()
                                Text("\(asignaciones.filter { $0.materiaId == m.id }.count) docente(s)")
                                    .font(EducateTypography.labelSmall).foregroundColor(.gray)
                            }
                        }
                        .padding(8)
                        .background(Color.white)
                        .cornerRadius(8)
                    }
                }

                Divider()
                Text("Asignar Materia a Docente + Horario")
                    .font(EducateTypography.titleMedium)

                Picker("Materia", selection: $selectedMateria) {
                    Text("Seleccionar...").tag(nil as MateriaModel?)
                    ForEach(materias) { m in
                        Text(m.nombre).tag(m as MateriaModel?)
                    }
                }
                .pickerStyle(.menu).padding(8).background(Color.white).cornerRadius(8)

                Picker("Docente", selection: $selectedDocente) {
                    Text("Seleccionar...").tag(nil as UserModel?)
                    ForEach(docentes) { d in
                        Text(d.nombreCompleto).tag(d as UserModel?)
                    }
                }
                .pickerStyle(.menu).padding(8).background(Color.white).cornerRadius(8)

                Picker("Curso / Grado", selection: $selectedCurso) {
                    Text("Seleccionar...").tag(nil as CursoModel?)
                    ForEach(cursos) { c in
                        Text(c.nombre).tag(c as CursoModel?)
                    }
                }
                .pickerStyle(.menu).padding(8).background(Color.white).cornerRadius(8)

                HStack(spacing: 10) {
                    Button {
                        guard let m = selectedMateria, let d = selectedDocente, let c = selectedCurso else { return }
                        let asign = AsignacionMateriaModel(
                            materiaId: m.id, materiaNombre: m.nombre,
                            docenteId: d.id, docenteNombre: d.nombreCompleto,
                            cursoId: c.id, cursoNombre: c.nombre
                        )
                        viewModel.insertAsignacion(asign)
                        asignaciones = viewModel.getAllAsignaciones()
                    } label: {
                        Text("Asignar").font(EducateTypography.bodyMedium)
                            .foregroundColor(.white).frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(EducateColors.primary).cornerRadius(8)
                    }
                    .disabled(selectedMateria == nil || selectedDocente == nil || selectedCurso == nil)

                    Button {
                        horarioDocente = selectedDocente
                        if let d = selectedDocente {
                            horariosDocente = viewModel.getHorariosByDocente(d.id)
                        }
                        showHorarioSheet = true
                    } label: {
                        Text("Horarios").font(EducateTypography.bodyMedium)
                            .foregroundColor(.white).frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(EducateColors.warning).cornerRadius(8)
                    }
                    .disabled(selectedDocente == nil)
                }

                if !asignaciones.isEmpty {
                    Divider()
                    Text("Asignaciones actuales")
                        .font(EducateTypography.titleMedium)
                    ForEach(asignaciones) { a in
                        HStack {
                            VStack(alignment: .leading) {
                                Text("\(a.materiaNombre) → \(a.docenteNombre)")
                                    .font(EducateTypography.bodyMedium)
                                Text("Curso: \(a.cursoNombre ?? "")")
                                    .font(EducateTypography.bodySmall).foregroundColor(.gray)
                                // Mostrar horarios de este docente para esta materia
                                let hors = viewModel.getHorariosByDocente(a.docenteId).filter { $0.materiaId == a.materiaId }
                                if !hors.isEmpty {
                                    ForEach(hors) { h in
                                        Text("  \(h.diaSemana) \(h.horaInicio)-\(h.horaFin)")
                                            .font(EducateTypography.labelSmall).foregroundColor(.blue)
                                    }
                                }
                            }
                            Spacer()
                            Button {
                                viewModel.deleteAsignacion(id: a.id)
                                asignaciones = viewModel.getAllAsignaciones()
                            } label: {
                                Image(systemName: "trash").foregroundColor(.red)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(8)
                    }
                }

                // Horarios del docente seleccionado
                if let doc = selectedDocente {
                    let hors = viewModel.getHorariosByDocente(doc.id)
                    if !hors.isEmpty {
                        Divider()
                        Text("Horario de \(doc.nombreCompleto)")
                            .font(EducateTypography.titleMedium)
                        ForEach(hors) { h in
                            HStack {
                                Text("\(h.diaSemana) \(h.horaInicio)-\(h.horaFin) | \(h.materiaNombre) (\(h.cursoNombre))")
                                    .font(EducateTypography.bodySmall)
                                Spacer()
                            }
                            .padding(6).background(Color.white).cornerRadius(6)
                        }
                    }
                }
            }
            .padding(16)
        }
        .onAppear {
            materias = viewModel.getAllMaterias()
            docentes = viewModel.getUsersByRol("docente")
            cursos = viewModel.getAllCursos()
            asignaciones = viewModel.getAllAsignaciones()
        }
        .sheet(isPresented: $showHorarioSheet) {
            NavigationStack {
                Form {
                    Section("Docente: \(horarioDocente?.nombreCompleto ?? "")") {
                        Picker("Día", selection: $hDia) {
                            ForEach(dias, id: \.self) { d in Text(d).tag(d) }
                        }
                        DatePicker("Hora inicio", selection: $hHoraInicio, displayedComponents: .hourAndMinute)
                        DatePicker("Hora fin", selection: $hHoraFin, displayedComponents: .hourAndMinute)
                        Picker("Materia", selection: $hMateria) {
                            Text("Seleccionar...").tag(nil as MateriaModel?)
                            ForEach(materias) { m in
                                Text(m.nombre).tag(m as MateriaModel?)
                            }
                        }
                        Picker("Curso", selection: $hCurso) {
                            Text("Seleccionar...").tag(nil as CursoModel?)
                            ForEach(cursos) { c in
                                Text(c.nombre).tag(c as CursoModel?)
                            }
                        }
                    }
                    Section {
                        Button("Agregar horario") {
                            guard let d = horarioDocente, let m = hMateria, let c = hCurso else { return }
                            let f = DateFormatter(); f.dateFormat = "HH:mm"
                            let horario = HorarioModel(
                                docenteId: d.id,
                                diaSemana: hDia,
                                horaInicio: f.string(from: hHoraInicio),
                                horaFin: f.string(from: hHoraFin),
                                materiaId: m.id,
                                materiaNombre: m.nombre,
                                cursoId: c.id,
                                cursoNombre: c.nombre
                            )
                            viewModel.insertHorario(horario)
                            horariosDocente = viewModel.getHorariosByDocente(d.id)
                            asignaciones = viewModel.getAllAsignaciones()
                        }
                        .disabled(hMateria == nil || hCurso == nil)
                    }
                    if !horariosDocente.isEmpty {
                        Section("Horarios actuales") {
                            ForEach(horariosDocente) { h in
                                Text("\(h.diaSemana) \(h.horaInicio)-\(h.horaFin): \(h.materiaNombre)")
                                    .font(EducateTypography.bodySmall)
                            }
                            .onDelete { indexSet in
                                for i in indexSet {
                                    viewModel.deleteHorario(id: horariosDocente[i].id)
                                    horariosDocente = viewModel.getHorariosByDocente(horarioDocente?.id ?? UUID())
                                }
                            }
                        }
                    }
                }
                .navigationTitle("Gestión de Horarios")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Cerrar") { showHorarioSheet = false }
                    }
                }
            }
        }
    }
}

// MARK: - NotificacionForm
struct NotificacionFormView: View {
    var onSend: (NotificacionModel) -> Void
    @EnvironmentObject var viewModel: EducateViewModel
    
    @State private var titulo       = ""
    @State private var mensaje      = ""
    @State private var tipoReceptor = "todos"
    @State private var selectedPadre: UserModel? = nil
    @State private var padres: [UserModel] = []
    
    let opciones = [("todos", "Todos"), ("docente", "Docentes"), ("padre", "Padres"), ("personal", "Personalizado")]
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Enviar Comunicación")
                    .font(EducateTypography.headlineSmall)
                
                AdminTextField("Título", text: $titulo)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mensaje").font(EducateTypography.bodySmall).foregroundColor(.gray)
                    TextEditor(text: $mensaje)
                        .frame(minHeight: 80)
                        .padding(8)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
                }
                
                Text("Enviar a:").font(EducateTypography.bodyMedium)
                HStack(spacing: 12) {
                    ForEach(opciones, id: \.0) { opcion in
                        HStack(spacing: 6) {
                            Image(systemName: tipoReceptor == opcion.0
                                  ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(EducateColors.primary)
                            Text(opcion.1).font(EducateTypography.bodySmall)
                        }
                        .onTapGesture { tipoReceptor = opcion.0 }
                    }
                }
                
                if tipoReceptor == "personal" && !padres.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Seleccionar padre:").font(EducateTypography.bodySmall).foregroundColor(.gray)
                        Picker("Padre", selection: $selectedPadre) {
                            Text("Seleccionar...").tag(nil as UserModel?)
                            ForEach(padres) { p in
                                Text(p.nombreCompleto).tag(p as UserModel?)
                            }
                        }
                        .pickerStyle(.menu)
                        .padding(10)
                        .background(Color.white)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
                        .cornerRadius(8)
                    }
                }
                
                Button {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "dd/MM/yyyy HH:mm"
                    let notif: NotificacionModel
                    if tipoReceptor == "personal", let padre = selectedPadre {
                        notif = NotificacionModel(
                            titulo: titulo, mensaje: mensaje,
                            fecha: formatter.string(from: Date()),
                            emisorId: viewModel.currentUser?.id ?? UUID(),
                            emisorNombre: viewModel.currentUser?.nombreCompleto ?? "Admin",
                            receptorId: padre.id,
                            receptorRol: "padre"
                        )
                    } else {
                        notif = NotificacionModel(
                            titulo: titulo, mensaje: mensaje,
                            fecha: formatter.string(from: Date()),
                            emisorId: viewModel.currentUser?.id ?? UUID(),
                            emisorNombre: viewModel.currentUser?.nombreCompleto ?? "Admin",
                            receptorRol: tipoReceptor
                        )
                    }
                    onSend(notif)
                    titulo = ""; mensaje = ""; selectedPadre = nil
                } label: {
                    Text("Enviar Notificación")
                        .font(EducateTypography.titleMedium)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(EducateColors.primary)
                        .cornerRadius(10)
                }
                .disabled(titulo.isEmpty || mensaje.isEmpty)
            }
            .padding(16)
        }
        .onAppear {
            padres = viewModel.getAllUsers().filter { $0.rol == "padre" }
        }
    }
}

// MARK: - GestionUsuariosList
struct GestionUsuariosView: View {
    @EnvironmentObject var viewModel: EducateViewModel
    @State private var users: [UserModel] = []
    @State private var searchText = ""
    @State private var selectedUser: UserModel? = nil
    @State private var showDetailSheet = false
    @State private var userToDelete: UserModel? = nil
    @State private var showDeleteAlert = false

    var filteredUsers: [UserModel] {
        let noAdmin = users.filter { $0.rol != "admin" }
        if searchText.isEmpty { return noAdmin }
        return noAdmin.filter {
            $0.nombreCompleto.localizedCaseInsensitiveContains(searchText) ||
            $0.username.localizedCaseInsensitiveContains(searchText) ||
            $0.rol.localizedCaseInsensitiveContains(searchText) ||
            ($0.documento?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                TextField("Buscar usuario...", text: $searchText)
                    .font(EducateTypography.bodyMedium)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
            }
            .padding(10)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
            .cornerRadius(8)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            List {
                ForEach(filteredUsers) { user in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.nombreCompleto)
                                .font(EducateTypography.titleMedium)
                            Text("Usuario: \(user.username)  |  Rol: \(user.rol)")
                                .font(EducateTypography.bodySmall)
                                .foregroundColor(EducateColors.textSecondary)
                            if user.rol == "estudiante", let curso = user.curso {
                                Text("Curso: \(curso)")
                                    .font(EducateTypography.labelSmall)
                                    .foregroundColor(EducateColors.primary)
                            }
                            if let dir = user.direccion, !dir.isEmpty {
                                Text("Dir: \(dir)")
                                    .font(EducateTypography.labelSmall)
                                    .foregroundColor(.gray)
                            }
                        }
                        Spacer()
                        Button {
                            selectedUser = user
                            showDetailSheet = true
                        } label: {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(EducateColors.primary)
                                .font(.system(size: 22))
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 4)
                        Button {
                            userToDelete = user
                            showDeleteAlert = true
                        } label: {
                            Image(systemName: "trash.circle.fill")
                                .foregroundColor(.red)
                                .font(.system(size: 22))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
        .onAppear {
            users = viewModel.getAllUsers()
        }
        .alert("Eliminar usuario", isPresented: $showDeleteAlert, presenting: userToDelete) { user in
            Button("Cancelar", role: .cancel) { }
            Button("Eliminar", role: .destructive) {
                viewModel.deleteUser(user)
                users = viewModel.getAllUsers()
            }
        } message: { user in
            Text("¿Eliminar a \"\(user.nombreCompleto)\" del sistema?")
        }
        .sheet(isPresented: $showDetailSheet) {
            if let user = selectedUser {
                UserDetailSheet(user: user, onUpdate: {
                    users = viewModel.getAllUsers()
                })
            }
        }
    }
}

struct UserDetailSheet: View {
    var user: UserModel
    var onUpdate: () -> Void
    @EnvironmentObject var viewModel: EducateViewModel
    @Environment(\.dismiss) var dismiss

    @State private var nuevoPassword: String = ""
    @State private var nuevoCurso: CursoModel? = nil
    @State private var nuevaDireccion: String = ""
    @State private var nuevoTelefono: String = ""
    @State private var nuevoDocumento: String = ""
    @State private var nuevoEmergenciaNombre: String = ""
    @State private var nuevoEmergenciaTelefono: String = ""
    @State private var nuevaFechaMatricula: Date = Date()
    @State private var nuevaFechaRetiro: Date = Date()
    @State private var cursos: [CursoModel] = []
    @State private var hermanos: [UserModel] = []
    @State private var showAddSibling = false
    @State private var sibUsername = ""
    @State private var sibPassword = ""
    @State private var sibNombre = ""
    @State private var sibCurso: CursoModel? = nil
    @State private var toastMsg: String? = nil

    var body: some View {
        NavigationStack {
            Form {
                Section("Información General") {
                    Text("Nombre: \(user.nombreCompleto)")
                    Text("Usuario: \(user.username)")
                    Text("Rol: \(user.rol.capitalized)")
                    if let doc = user.documento { Text("Documento: \(doc)") }
                    if let tel = user.telefono { Text("Teléfono: \(tel)") }
                }

                if user.rol == "estudiante" {
                    Section("Información del Estudiante") {
                        if let curso = user.curso { Text("Curso actual: \(curso)") }
                        if let mat = user.fechaMatricula { Text("Fecha matrícula: \(mat)") }
                        if let ret = user.fechaRetiro { Text("Fecha retiro: \(ret)") }

                        if let padreId = user.idAcudiente,
                           let padre = viewModel.getAllUsers().first(where: { $0.id == padreId }) {
                            Text("Padre: \(padre.nombreCompleto)")
                        }
                    }

                    Section("Contacto de Emergencia") {
                        if let eName = user.contactoEmergencia { Text("Nombre: \(eName)") }
                        if let eTel = user.telefonoEmergencia { Text("Teléfono: \(eTel)") }
                    }

                    Section("Dirección") {
                        if let dir = user.direccion { Text(dir) }
                    }

                    if !hermanos.isEmpty {
                        Section("Hermanos en el colegio") {
                            ForEach(hermanos) { h in
                                VStack(alignment: .leading) {
                                    Text(h.nombreCompleto)
                                        .font(EducateTypography.bodyMedium)
                                    Text("Curso: \(h.curso ?? "N/A")")
                                        .font(EducateTypography.bodySmall)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                    }
                }

                Section("Editar Campos") {
                    SecureField("Nueva contraseña", text: $nuevoPassword)
                    TextField("Dirección", text: $nuevaDireccion)
                    TextField("Teléfono", text: $nuevoTelefono).keyboardType(.phonePad)
                    TextField("Documento", text: $nuevoDocumento)
                    TextField("Contacto emergencia", text: $nuevoEmergenciaNombre)
                    TextField("Tel. emergencia", text: $nuevoEmergenciaTelefono).keyboardType(.phonePad)

                    if user.rol == "estudiante" {
                        Picker("Curso", selection: $nuevoCurso) {
                            Text("Mantener actual (\(user.curso ?? "Ninguno"))").tag(nil as CursoModel?)
                            ForEach(cursos) { c in
                                Text(c.nombre).tag(c as CursoModel?)
                            }
                        }
                        DatePicker("Fecha matrícula", selection: $nuevaFechaMatricula, displayedComponents: .date)
                        DatePicker("Fecha retiro", selection: $nuevaFechaRetiro, displayedComponents: .date)
                    }
                }

                if user.rol == "estudiante" {
                    Section("Agregar hermano bajo el mismo padre") {
                        TextField("Usuario", text: $sibUsername)
                        SecureField("Contraseña", text: $sibPassword)
                        TextField("Nombre completo", text: $sibNombre)
                        Picker("Curso", selection: $sibCurso) {
                            Text("Seleccionar...").tag(nil as CursoModel?)
                            ForEach(cursos) { c in
                                Text(c.nombre).tag(c as CursoModel?)
                            }
                        }
                        Button("Registrar hermano") {
                            guard let padreId = user.idAcudiente,
                                  let padre = viewModel.getAllUsers().first(where: { $0.id == padreId }),
                                  !sibUsername.isEmpty, !sibPassword.isEmpty, !sibNombre.isEmpty else { return }
                            let sibling = UserModel(
                                username: sibUsername, clave: sibPassword,
                                nombreCompleto: sibNombre, rol: "estudiante",
                                curso: sibCurso?.nombre,
                                idAcudiente: padreId,
                                direccion: padre.direccion,
                                contactoEmergencia: padre.contactoEmergencia,
                                telefonoEmergencia: padre.telefonoEmergencia
                            )
                            viewModel.insertUser(sibling)
                            hermanos = viewModel.getEstudiantesForParent().filter { $0.id != user.id }
                            sibUsername = ""; sibPassword = ""; sibNombre = ""; sibCurso = nil
                            toastMsg = "Hermano registrado"
                        }
                        .disabled(sibUsername.isEmpty || sibPassword.isEmpty || sibNombre.isEmpty)
                    }
                }
            }
            .navigationTitle("Detalle: \(user.nombreCompleto)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar cambios") {
                        var updated = user
                        if !nuevoPassword.isEmpty { updated.clave = nuevoPassword }
                        if !nuevaDireccion.isEmpty { updated.direccion = nuevaDireccion }
                        if !nuevoTelefono.isEmpty { updated.telefono = nuevoTelefono }
                        if !nuevoDocumento.isEmpty { updated.documento = nuevoDocumento }
                        if !nuevoEmergenciaNombre.isEmpty { updated.contactoEmergencia = nuevoEmergenciaNombre }
                        if !nuevoEmergenciaTelefono.isEmpty { updated.telefonoEmergencia = nuevoEmergenciaTelefono }
                        if let curso = nuevoCurso { updated.curso = curso.nombre }
                        if user.rol == "estudiante" {
                            let f = DateFormatter(); f.dateFormat = "dd/MM/yyyy"
                            updated.fechaMatricula = f.string(from: nuevaFechaMatricula)
                            updated.fechaRetiro = f.string(from: nuevaFechaRetiro)
                        }
                        viewModel.updateUser(updated)
                        onUpdate()
                        dismiss()
                    }
                }
            }
            .overlay(alignment: .bottom) {
                if let msg = toastMsg {
                    Text(msg)
                        .font(EducateTypography.bodyMedium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Color.black.opacity(0.75)).cornerRadius(20)
                        .padding(.bottom, 40)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withAnimation { toastMsg = nil }
                            }
                        }
                }
            }
        }
        .onAppear {
            nuevoPassword = user.clave
            nuevaDireccion = user.direccion ?? ""
            nuevoTelefono = user.telefono ?? ""
            nuevoDocumento = user.documento ?? ""
            nuevoEmergenciaNombre = user.contactoEmergencia ?? ""
            nuevoEmergenciaTelefono = user.telefonoEmergencia ?? ""
            cursos = viewModel.getAllCursos()
            if user.rol == "estudiante" {
                hermanos = viewModel.getAllUsers().filter { $0.idAcudiente == user.idAcudiente && $0.id != user.id }
            }
        }
    }
}

// MARK: - Componente campo de texto admin reutilizable
struct AdminTextField: View {
    var placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    
    init(_ placeholder: String, text: Binding<String>, isSecure: Bool = false) {
        self.placeholder = placeholder
        self._text = text
        self.isSecure = isSecure
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(placeholder)
                .font(EducateTypography.bodySmall)
                .foregroundColor(.gray)
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .padding(10)
            .background(Color.white)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35), lineWidth: 1))
            .cornerRadius(8)
        }
    }
}
