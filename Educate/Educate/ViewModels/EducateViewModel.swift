import Foundation
import Combine

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a EducateViewModel.kt
//
// Android → iOS:
//   StateFlow<T>            →  @Published var + ObservableObject
//   viewModelScope.launch   →  Task { } o DispatchQueue.main.async
//   collectAsState()        →  @StateObject / @EnvironmentObject en la View
//   MutableStateFlow        →  @Published var
// ─────────────────────────────────────────────────────────────────────────────
class EducateViewModel: ObservableObject {
    
    private let db = LocalDatabase.shared
    
    // MARK: - Estado (equivalente a StateFlow en Kotlin)
    
    // currentUser: StateFlow<UserEntity?>
    @Published var currentUser: UserModel? = nil
    
    // isLoading: StateFlow<Boolean>
    @Published var isLoading: Bool = false
    
    // loginError: StateFlow<String?>
    @Published var loginError: String? = nil
    
    // filteredPagos: StateFlow<List<PagoEntity>>
    @Published var filteredPagos: [PagoModel] = []
    
    // selectedYear: StateFlow<Int>
    @Published var selectedYear: Int = Calendar.current.component(.year, from: Date())
    
    // estudiantesCurso: StateFlow<List<UserEntity>>
    @Published var estudiantesCurso: [UserModel] = []
    
    // Años disponibles con pagos registrados
    var añosDisponibles: [Int] {
        let años = Set(db.getAllPagos().map { $0.año })
        return años.sorted(by: >)
    }
    
    // MARK: - Init
    init() {
        cargarPagosPorAño(selectedYear)
    }
    
    // MARK: - Autenticación
    
    // fun login(username: String, password: String, onSuccess: () -> Unit)
    func login(username: String, password: String, onSuccess: @escaping () -> Void) {
        isLoading = true
        loginError = nil
        
        // Simula delay de IO (equivalente a withContext(Dispatchers.IO))
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let user = self?.db.login(username: username, clave: password)
            
            DispatchQueue.main.async {
                self?.isLoading = false
                if let user = user {
                    self?.currentUser = user
                    self?.loginError = nil
                    onSuccess()
                } else {
                    self?.loginError = "Usuario o contraseña incorrectos"
                }
            }
        }
    }
    
    // fun logout()
    func logout() {
        currentUser = nil
        loginError = nil
        filteredPagos = []
    }
    
    // MARK: - Pagos
    
    // fun realizarPago(pagoId: Long, metodoPago: String)
    func realizarPago(pagoId: UUID, metodoPago: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        let fechaHoy = formatter.string(from: Date())
        
        db.marcarComoPagado(pagoId: pagoId, fechaPago: fechaHoy, metodoPago: metodoPago)
        cargarPagosPorAño(selectedYear)
    }
    
    // fun cambiarAño(año: Int)
    func cambiarAño(_ año: Int) {
        selectedYear = año
        cargarPagosPorAño(año)
    }
    
    private func cargarPagosPorAño(_ año: Int) {
        filteredPagos = db.getPagosByAño(año)
    }
    
    // MARK: - Asistencia
    
    // fun cargarEstudiantesPorCurso(curso: String)
    func cargarEstudiantesPorCurso(_ curso: String) {
        estudiantesCurso = db.getEstudiantesPorCurso(curso)
    }
    
    func registrarAsistencia(estudiante: UserModel, estado: String, fecha: Date = Date()) {
        guard let docente = currentUser else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy"
        let fechaStr = formatter.string(from: fecha)
        
        let asistencia = AsistenciaModel(
            estudianteId: estudiante.id,
            estudianteNombre: estudiante.nombreCompleto,
            curso: estudiante.curso ?? "",
            fecha: fechaStr,
            estado: estado,
            docenteId: docente.id
        )
        db.insertAsistencia(asistencia)
    }
    
    // MARK: - Admin: usuarios
    
    func insertUser(_ user: UserModel) {
        db.insertUser(user)
    }
    
    func deleteUser(_ user: UserModel) {
        db.deleteUser(user)
        objectWillChange.send()
    }
    
    func registerStudentWithParent(student: UserModel, parent: UserModel) {
        db.registerStudentWithParent(student: student, parent: parent)
    }
    
    func getAllUsers() -> [UserModel] {
        db.getAllUsers()
    }

    func updateUser(_ user: UserModel) {
        db.updateUser(user)
        objectWillChange.send()
    }

    func getEstudianteForParent() -> UserModel? {
        guard let parent = currentUser, parent.rol == "padre" else { return nil }
        return db.getEstudianteByAcudienteId(parent.id)
    }

    func getEstudiantesForParent() -> [UserModel] {
        guard let parent = currentUser, parent.rol == "padre" else { return [] }
        return db.getEstudiantesByAcudienteId(parent.id)
    }

    func unlinkStudentFromParent(_ studentId: UUID) {
        var users = db.getAllUsers()
        if let index = users.firstIndex(where: { $0.id == studentId }) {
            users[index].idAcudiente = nil
            db.saveUsers(users)
            objectWillChange.send()
        }
    }

    // MARK: - Notificaciones
    
    func enviarNotificacion(_ notif: NotificacionModel) {
        db.insertNotificacion(notif)
    }
    
    func getNotificaciones() -> [NotificacionModel] {
        guard let user = currentUser else { return [] }
        return db.getNotificacionesForUser(userId: user.id, rol: user.rol)
    }

    func deleteNotificacion(id: UUID) {
        db.deleteNotificacion(id: id)
        objectWillChange.send()
    }

    func updateNotificacion(_ notif: NotificacionModel) {
        db.updateNotificacion(notif)
        objectWillChange.send()
    }

    func getNotificacionesByEmisor(_ emisorId: UUID) -> [NotificacionModel] {
        db.getAllNotificaciones().filter { $0.emisorId == emisorId }
    }
    
    // MARK: - Notas

    func getAllNotas() -> [NotaModel] {
        db.getAllNotas()
    }

    func insertNota(_ nota: NotaModel) {
        db.insertNota(nota)
        objectWillChange.send()
    }

    func updateNota(_ nota: NotaModel) {
        db.updateNota(nota)
        objectWillChange.send()
    }

    func deleteNota(id: UUID) {
        db.deleteNota(id: id)
        objectWillChange.send()
    }

    func getNotasByEstudianteId(_ estudianteId: UUID) -> [NotaModel] {
        db.getNotasByEstudianteId(estudianteId)
    }

    func getEstudiantesPorCurso(_ curso: String) -> [UserModel] {
        db.getEstudiantesPorCurso(curso)
    }

    func getAllAsistencia() -> [AsistenciaModel] {
        db.getAllAsistencia()
    }

    // MARK: - Cursos

    func getAllCursos() -> [CursoModel] {
        db.getAllCursos()
    }

    func insertCurso(_ curso: CursoModel) {
        db.insertCurso(curso)
    }

    func deleteCurso(id: UUID) {
        db.deleteCurso(id: id)
    }

    // MARK: - Excusas

    func insertExcusa(_ excusa: ExcusaModel) {
        db.insertExcusa(excusa)
        let notif = NotificacionModel(
            titulo: "Nueva excusa presentada",
            mensaje: "El padre \(excusa.padreNombre) ha presentado una excusa para \(excusa.estudianteNombre): \(excusa.motivo)",
            fecha: excusa.fecha,
            emisorId: excusa.padreId,
            emisorNombre: excusa.padreNombre,
            receptorRol: "todos"
        )
        db.insertNotificacion(notif)
    }

    func getExcusasByEstudianteId(_ estudianteId: UUID) -> [ExcusaModel] {
        db.getExcusasByEstudianteId(estudianteId)
    }

    // MARK: - Observaciones

    func insertObservacion(_ obs: ObservacionModel) {
        db.insertObservacion(obs)
        if let padre = db.getEstudianteByAcudienteId(obs.estudianteId) {
            let estudiante = db.getAllUsers().first { $0.id == obs.estudianteId }
            let notif = NotificacionModel(
                titulo: obs.tipo == "positiva" ? "Observación positiva" :
                        obs.tipo == "negativa" ? "Observación negativa" : "Reporte de incidente",
                mensaje: "\(obs.docenteNombre) ha registrado una observación para \(obs.estudianteNombre): \(obs.descripcion)",
                fecha: obs.fecha,
                emisorId: obs.docenteId,
                emisorNombre: obs.docenteNombre,
                receptorRol: "padre"
            )
            db.insertNotificacion(notif)
        }
    }

    func getObservacionesByEstudianteId(_ estudianteId: UUID) -> [ObservacionModel] {
        db.getObservacionesByEstudianteId(estudianteId)
    }

    // MARK: - Reportes Asistencia Docente

    func insertReporteAsistencia(_ reporte: ReporteAsistenciaModel) {
        db.insertReporteAsistencia(reporte)
        let notif = NotificacionModel(
            titulo: reporte.tipo == "excusa" ? "Excusa de docente" : "Solicitud de permiso",
            mensaje: "\(reporte.docenteNombre) ha reportado: \(reporte.motivo)",
            fecha: reporte.fecha,
            emisorId: reporte.docenteId,
            emisorNombre: reporte.docenteNombre,
            receptorRol: "admin"
        )
        db.insertNotificacion(notif)
    }

    // MARK: - Utilidades

    func getPadresPorCurso(_ curso: String) -> [UserModel] {
        db.getPadresByEstudianteCurso(curso)
    }

    func getDirectorDeCurso(_ curso: String) -> UserModel? {
        db.getDirectorDeCurso(curso)
    }

    func getRankingEstudiantes(curso: String) -> [(UserModel, Double)] {
        let estudiantes = db.getEstudiantesPorCurso(curso)
        return estudiantes.compactMap { est in
            let notas = db.getNotasByEstudianteId(est.id)
            guard !notas.isEmpty else { return nil }
            let promedio = notas.map { $0.nota }.reduce(0, +) / Double(notas.count)
            return (est, promedio)
        }.sorted { $0.1 > $1.1 }
    }

    func getPromedioGeneral(curso: String) -> Double {
        let ranking = getRankingEstudiantes(curso: curso)
        guard !ranking.isEmpty else { return 0 }
        return ranking.map { $0.1 }.reduce(0, +) / Double(ranking.count)
    }

    func getFirstPlace(curso: String) -> (UserModel, Double)? {
        getRankingEstudiantes(curso: curso).first
    }

    // MARK: - Condicionales

    func insertCondicional(_ c: CondicionalModel) {
        db.insertCondicional(c)
    }

    func getCondicionalesByEstudianteId(_ estudianteId: UUID) -> [CondicionalModel] {
        db.getCondicionalesByEstudianteId(estudianteId)
    }

    // MARK: - Cursos jerarquía

    func getCursosHijos(cursoPadreId: UUID) -> [CursoModel] {
        db.getCursosHijos(cursoPadreId: cursoPadreId)
    }

    func getNombresDocentes() -> [String] {
        let docentes = db.getUsersByRol("docente")
        return docentes.map { $0.nombreCompleto }.sorted()
    }

    func getDocenteNameById(_ id: UUID) -> String {
        db.getAllUsers().first { $0.id == id }?.nombreCompleto ?? "Desconocido"
    }

    // MARK: - Materias
    func getAllMaterias() -> [MateriaModel] { db.getAllMaterias() }
    func insertMateria(_ m: MateriaModel) { db.insertMateria(m) }
    func deleteMateria(id: UUID) { db.deleteMateria(id: id) }

    // MARK: - Asignacion Materia
    func getAllAsignaciones() -> [AsignacionMateriaModel] { db.getAllAsignaciones() }
    func insertAsignacion(_ a: AsignacionMateriaModel) { db.insertAsignacion(a) }
    func deleteAsignacion(id: UUID) { db.deleteAsignacion(id: id) }
    func getAsignacionesByDocente(_ docenteId: UUID) -> [AsignacionMateriaModel] {
        db.getAsignacionesByDocente(docenteId)
    }
    func getAsignacionesByCurso(_ cursoNombre: String) -> [AsignacionMateriaModel] {
        db.getAsignacionesByCurso(cursoNombre)
    }

    // MARK: - Horarios
    func getAllHorarios() -> [HorarioModel] { db.getAllHorarios() }
    func insertHorario(_ h: HorarioModel) { db.insertHorario(h) }
    func getHorariosByDocente(_ docenteId: UUID) -> [HorarioModel] {
        db.getHorariosByDocente(docenteId)
    }

    func deleteHorario(id: UUID) {
        db.deleteHorario(id: id)
    }

    // MARK: - Excusas upgrade
    func getAllExcusas() -> [ExcusaModel] { db.getAllExcusas() }

    func deleteExcusa(id: UUID) {
        db.deleteExcusa(id: id)
        objectWillChange.send()
    }

    func updateExcusa(_ e: ExcusaModel) {
        db.updateExcusa(e)
        objectWillChange.send()
    }

    func getExcusasByPadreId(_ padreId: UUID) -> [ExcusaModel] {
        db.getAllExcusas().filter { $0.padreId == padreId }
    }

    func getExcusasByFecha(_ fecha: String) -> [ExcusaModel] {
        db.getAllExcusas().filter { $0.fecha == fecha }
    }

    // MARK: - Dashboard helpers

    func getAsistenciasByEstudianteId(_ estudianteId: UUID) -> [AsistenciaModel] {
        db.getAllAsistencia().filter { $0.estudianteId == estudianteId }
    }

    func getAsistenciasByCursoYFecha(curso: String, fecha: String) -> [AsistenciaModel] {
        db.getAllAsistencia().filter { $0.curso == curso && $0.fecha == fecha }
    }

    func getParentIdForStudent(_ estudianteId: UUID) -> UUID? {
        db.getAllUsers().first { $0.id == estudianteId }?.idAcudiente
    }

    func getUsersByRol(_ rol: String) -> [UserModel] {
        db.getUsersByRol(rol)
    }

    func getStudentById(_ id: UUID) -> UserModel? {
        db.getAllUsers().first { $0.id == id }
    }

    func getMateriasByCurso(_ cursoNombre: String) -> [MateriaModel] {
        let asignaciones = db.getAsignacionesByCurso(cursoNombre)
        let materiaIds = Set(asignaciones.map { $0.materiaId })
        return db.getAllMaterias().filter { materiaIds.contains($0.id) }
    }

    func getMateriasByCursoYDocente(cursoNombre: String, docenteId: UUID) -> [MateriaModel] {
        let asignaciones = db.getAsignacionesByDocente(docenteId).filter { $0.cursoNombre == cursoNombre }
        let materiaIds = Set(asignaciones.map { $0.materiaId })
        return db.getAllMaterias().filter { materiaIds.contains($0.id) }
    }
    
    func autoMarcarExcusaAsistencia(_ excusa: ExcusaModel) {
        let asistencias = db.getAllAsistencia().filter {
            $0.estudianteId == excusa.estudianteId && $0.fecha == excusa.fecha
        }
        if asistencias.isEmpty {
            let asistencia = AsistenciaModel(
                estudianteId: excusa.estudianteId,
                estudianteNombre: excusa.estudianteNombre,
                curso: "",
                fecha: excusa.fecha,
                estado: "excusa",
                docenteId: excusa.padreId
            )
            db.insertAsistencia(asistencia)
        } else {
            for a in asistencias {
                var updated = a
                updated.estado = "excusa"
                db.updateAsistencia(updated)
            }
        }
        var updatedExcusa = excusa
        updatedExcusa.autoMarcada = true
        db.updateExcusa(updatedExcusa)
    }

    func esDiaHabil(_ date: Date) -> Bool {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: date)
        return weekday >= 2 && weekday <= 6
    }

    func getMaxFechaExcusa() -> Date {
        var date = Date()
        let calendar = Calendar.current
        var habiles = 0
        while habiles < 3 {
            date = calendar.date(byAdding: .day, value: -1, to: date) ?? date
            if esDiaHabil(date) {
                habiles += 1
            }
        }
        return date
    }
}
