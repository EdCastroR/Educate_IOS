import Foundation

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a AppDatabase.kt + todos los DAOs (UserDao, PagoDao, NotaDao, etc.)
// En iOS usamos UserDefaults + JSON como persistencia local
// (Para producción se recomendaría SwiftData o CoreData, equivalente a Room)
// ─────────────────────────────────────────────────────────────────────────────
class LocalDatabase {
    
    static let shared = LocalDatabase()
    
    // MARK: - Keys (equivalente a tableName en @Entity)
    private let usersKey         = "educate_users"
    private let pagosKey         = "educate_pagos"
    private let notasKey         = "educate_notas"
    private let asistenciaKey    = "educate_asistencia"
    private let notificacionesKey = "educate_notificaciones"
    private let justificacionesKey = "educate_justificaciones"
    private let reunionesKey     = "educate_reuniones"
    private let cursosKey        = "educate_cursos"
    private let excusasKey       = "educate_excusas"
    private let observacionesKey = "educate_observaciones"
    private let reportesAsistenciaKey = "educate_reportes_asistencia"
    private let condicionalesKey  = "educate_condicionales"
    private let materiasKey      = "educate_materias"
    private let asignacionesKey  = "educate_asignaciones_materia"
    private let horariosKey      = "educate_horarios"
    
    private init() {
        seedAdminIfNeeded() // Equivalente al callback de Room que crea el admin inicial
    }
    
    // MARK: - Seed inicial (equivalente al .addCallback en AppDatabase.kt)
    private func seedAdminIfNeeded() {
        if getAllUsers().isEmpty {
            let admin = UserModel(
                username: "admin",
                clave: "admin123",
                nombreCompleto: "Administrador del Sistema",
                rol: "admin"
            )
            insertUser(admin)
            
            // Datos de ejemplo para pagos (equivalente a agregarPagoEjemplo())
            let meses = ["Enero","Febrero","Marzo","Abril","Mayo","Junio",
                         "Julio","Agosto","Septiembre","Octubre","Noviembre","Diciembre"]
            for (i, mes) in meses.enumerated() {
                let pago = PagoModel(
                    mes: mes,
                    año: 2026,
                    monto: 85000.0,
                    estado: i < 4 ? "Completo" : "Pendiente",
                    fechaPago: i < 4 ? "0\(i+1)/2026" : nil,
                    metodoPago: i < 4 ? "Efectivo" : nil
                )
                insertPago(pago)
            }
        }
    }
    
    // MARK: - Helpers genéricos de persistencia
    private func load<T: Codable>(_ key: String) -> [T] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([T].self, from: data) else { return [] }
        return decoded
    }
    
    private func save<T: Codable>(_ items: [T], key: String) {
        guard let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
    
    // MARK: - UserDao equivalente
    // @Query SELECT * FROM usuarios
    func getAllUsers() -> [UserModel] { load(usersKey) }
    
    // @Insert
    func insertUser(_ user: UserModel) {
        var users = getAllUsers()
        users.append(user)
        save(users, key: usersKey)
    }

    func saveUsers(_ users: [UserModel]) {
        save(users, key: usersKey)
    }
    
    // @Delete
    func deleteUser(_ user: UserModel) {
        var users = getAllUsers()
        users.removeAll { $0.id == user.id }
        save(users, key: usersKey)
    }
    
    // @Query SELECT * FROM usuarios WHERE username = :username AND clave = :clave
    func login(username: String, clave: String) -> UserModel? {
        getAllUsers().first { $0.username == username && $0.clave == clave }
    }
    
    // @Query SELECT * FROM usuarios WHERE rol = :rol
    func getUsersByRol(_ rol: String) -> [UserModel] {
        getAllUsers().filter { $0.rol == rol }
    }

    func updateUser(_ user: UserModel) {
        var users = getAllUsers()
        if let index = users.firstIndex(where: { $0.id == user.id }) {
            users[index] = user
            save(users, key: usersKey)
        }
    }

    func getEstudianteByAcudienteId(_ acudienteId: UUID) -> UserModel? {
        getAllUsers().first { $0.idAcudiente == acudienteId }
    }
    
    // @Query SELECT * FROM usuarios WHERE rol = 'estudiante' AND curso = :curso
    func getEstudiantesPorCurso(_ curso: String) -> [UserModel] {
        getAllUsers().filter { $0.rol == "estudiante" && $0.curso == curso }
    }
    
    // Equivalente a registerStudentWithParent()
    func registerStudentWithParent(student: UserModel, parent: UserModel) {
        insertUser(parent)
        var studentCopy = student
        studentCopy.idAcudiente = parent.id
        insertUser(studentCopy)
    }
    
    // MARK: - PagoDao equivalente
    func getAllPagos() -> [PagoModel] { load(pagosKey) }
    
    func insertPago(_ pago: PagoModel) {
        var pagos = getAllPagos()
        pagos.append(pago)
        save(pagos, key: pagosKey)
    }
    
    // @Query SELECT * FROM pagos WHERE año = :año
    func getPagosByAño(_ año: Int) -> [PagoModel] {
        getAllPagos().filter { $0.año == año }.sorted { $0.mes < $1.mes }
    }
    
    // @Query UPDATE pagos SET estado = 'Completo', fechaPago = ..., metodoPago = ...
    func marcarComoPagado(pagoId: UUID, fechaPago: String, metodoPago: String) {
        var pagos = getAllPagos()
        if let index = pagos.firstIndex(where: { $0.id == pagoId }) {
            pagos[index].estado = "Completo"
            pagos[index].fechaPago = fechaPago
            pagos[index].metodoPago = metodoPago
        }
        save(pagos, key: pagosKey)
    }
    
    // MARK: - NotaDao equivalente
    func getAllNotas() -> [NotaModel] { load(notasKey) }
    
    func insertNota(_ nota: NotaModel) {
        var notas = getAllNotas()
        notas.append(nota)
        save(notas, key: notasKey)
    }
    
    func deleteNota(id: UUID) {
        var notas = getAllNotas()
        notas.removeAll { $0.id == id }
        save(notas, key: notasKey)
    }

    func updateNota(_ nota: NotaModel) {
        var notas = getAllNotas()
        if let index = notas.firstIndex(where: { $0.id == nota.id }) {
            notas[index] = nota
            save(notas, key: notasKey)
        }
    }

    func getNotasByEstudianteId(_ estudianteId: UUID) -> [NotaModel] {
        getAllNotas().filter { $0.estudianteId == estudianteId }
    }
    
    // MARK: - AsistenciaDao equivalente
    func getAllAsistencia() -> [AsistenciaModel] { load(asistenciaKey) }
    
    func insertAsistencia(_ asistencia: AsistenciaModel) {
        var lista = getAllAsistencia()
        // OnConflictStrategy.REPLACE: reemplaza si ya existe para ese estudiante y fecha
        lista.removeAll { $0.estudianteId == asistencia.estudianteId && $0.fecha == asistencia.fecha }
        lista.append(asistencia)
        save(lista, key: asistenciaKey)
    }
    
    func getAsistenciaPorCursoYFecha(curso: String, fecha: String) -> [AsistenciaModel] {
        getAllAsistencia().filter { $0.curso == curso && $0.fecha == fecha }
    }

    func updateAsistencia(_ a: AsistenciaModel) {
        var lista = getAllAsistencia()
        if let index = lista.firstIndex(where: { $0.id == a.id }) {
            lista[index] = a
            save(lista, key: asistenciaKey)
        }
    }
    
    // MARK: - NotificacionDao equivalente
    func getAllNotificaciones() -> [NotificacionModel] { load(notificacionesKey) }
    
    func insertNotificacion(_ notif: NotificacionModel) {
        var lista = getAllNotificaciones()
        lista.insert(notif, at: 0) // ORDER BY id DESC
        save(lista, key: notificacionesKey)
    }
    
    // @Query WHERE receptorId = :userId OR receptorRol = :rol OR receptorRol = 'todos'
    func getNotificacionesForUser(userId: UUID, rol: String) -> [NotificacionModel] {
        getAllNotificaciones().filter {
            $0.receptorId == userId || $0.receptorRol == rol || $0.receptorRol == "todos"
        }
    }

    // MARK: - CursoDao
    func getAllCursos() -> [CursoModel] { load(cursosKey) }

    func insertCurso(_ curso: CursoModel) {
        var cursos = getAllCursos()
        cursos.append(curso)
        save(cursos, key: cursosKey)
    }

    func deleteCurso(id: UUID) {
        var cursos = getAllCursos()
        cursos.removeAll { $0.id == id }
        save(cursos, key: cursosKey)
    }

    // MARK: - ExcusaDao
    func getAllExcusas() -> [ExcusaModel] { load(excusasKey) }

    func insertExcusa(_ excusa: ExcusaModel) {
        var excusas = getAllExcusas()
        excusas.insert(excusa, at: 0)
        save(excusas, key: excusasKey)
    }

    func getExcusasByEstudianteId(_ estudianteId: UUID) -> [ExcusaModel] {
        getAllExcusas().filter { $0.estudianteId == estudianteId }
    }

    func updateExcusa(_ e: ExcusaModel) {
        var lista = getAllExcusas()
        if let index = lista.firstIndex(where: { $0.id == e.id }) {
            lista[index] = e
            save(lista, key: excusasKey)
        }
    }

    func deleteExcusa(id: UUID) {
        var lista = getAllExcusas()
        lista.removeAll { $0.id == id }
        save(lista, key: excusasKey)
    }

    // MARK: - ObservacionDao
    func getAllObservaciones() -> [ObservacionModel] { load(observacionesKey) }

    func insertObservacion(_ obs: ObservacionModel) {
        var lista = getAllObservaciones()
        lista.insert(obs, at: 0)
        save(lista, key: observacionesKey)
    }

    func getObservacionesByEstudianteId(_ estudianteId: UUID) -> [ObservacionModel] {
        getAllObservaciones().filter { $0.estudianteId == estudianteId }
    }

    // MARK: - ReporteAsistenciaDao
    func getAllReportesAsistencia() -> [ReporteAsistenciaModel] { load(reportesAsistenciaKey) }

    func insertReporteAsistencia(_ reporte: ReporteAsistenciaModel) {
        var lista = getAllReportesAsistencia()
        lista.insert(reporte, at: 0)
        save(lista, key: reportesAsistenciaKey)
    }

    func getReportesByDocenteId(_ docenteId: UUID) -> [ReporteAsistenciaModel] {
        getAllReportesAsistencia().filter { $0.docenteId == docenteId }
    }

    func getDirectorDeCurso(_ curso: String) -> UserModel? {
        getAllUsers().first { $0.rol == "docente" && $0.esDirector && $0.curso == curso }
    }

    func getPadresByEstudianteCurso(_ curso: String) -> [UserModel] {
        let estudiantes = getEstudiantesPorCurso(curso)
        let padreIds = estudiantes.compactMap { $0.idAcudiente }
        return getAllUsers().filter { padreIds.contains($0.id) }
    }

    func getEstudiantesByAcudienteId(_ acudienteId: UUID) -> [UserModel] {
        getAllUsers().filter { $0.idAcudiente == acudienteId }
    }

    func getCursosHijos(cursoPadreId: UUID) -> [CursoModel] {
        getAllCursos().filter { $0.cursoPadreId == cursoPadreId }
    }

    func getCursoPadre(cursoId: UUID) -> CursoModel? {
        guard let curso = getAllCursos().first(where: { $0.id == cursoId }),
              let padreId = curso.cursoPadreId else { return nil }
        return getAllCursos().first { $0.id == padreId }
    }

    func deleteNotificacion(id: UUID) {
        var lista = getAllNotificaciones()
        lista.removeAll { $0.id == id }
        save(lista, key: notificacionesKey)
    }

    func updateNotificacion(_ notif: NotificacionModel) {
        var lista = getAllNotificaciones()
        if let index = lista.firstIndex(where: { $0.id == notif.id }) {
            lista[index] = notif
            save(lista, key: notificacionesKey)
        }
    }

    // MARK: - CondicionalDao
    func getAllCondicionales() -> [CondicionalModel] { load(condicionalesKey) }

    func insertCondicional(_ c: CondicionalModel) {
        var lista = getAllCondicionales()
        lista.append(c)
        save(lista, key: condicionalesKey)
    }

    func updateCondicional(_ c: CondicionalModel) {
        var lista = getAllCondicionales()
        if let index = lista.firstIndex(where: { $0.id == c.id }) {
            lista[index] = c
            save(lista, key: condicionalesKey)
        }
    }

    func getCondicionalesByEstudianteId(_ estudianteId: UUID) -> [CondicionalModel] {
        getAllCondicionales().filter { $0.estudianteId == estudianteId }
    }

    // MARK: - MateriaDao
    func getAllMaterias() -> [MateriaModel] { load(materiasKey) }

    func insertMateria(_ m: MateriaModel) {
        var lista = getAllMaterias()
        lista.append(m)
        save(lista, key: materiasKey)
    }

    func deleteMateria(id: UUID) {
        var lista = getAllMaterias()
        lista.removeAll { $0.id == id }
        save(lista, key: materiasKey)
    }

    // MARK: - AsignacionMateriaDao
    func getAllAsignaciones() -> [AsignacionMateriaModel] { load(asignacionesKey) }

    func insertAsignacion(_ a: AsignacionMateriaModel) {
        var lista = getAllAsignaciones()
        lista.append(a)
        save(lista, key: asignacionesKey)
    }

    func deleteAsignacion(id: UUID) {
        var lista = getAllAsignaciones()
        lista.removeAll { $0.id == id }
        save(lista, key: asignacionesKey)
    }

    func getAsignacionesByDocente(_ docenteId: UUID) -> [AsignacionMateriaModel] {
        getAllAsignaciones().filter { $0.docenteId == docenteId }
    }

    func getAsignacionesByCurso(_ cursoNombre: String) -> [AsignacionMateriaModel] {
        getAllAsignaciones().filter { $0.cursoNombre == cursoNombre }
    }

    // MARK: - HorarioDao
    func getAllHorarios() -> [HorarioModel] { load(horariosKey) }

    func insertHorario(_ h: HorarioModel) {
        var lista = getAllHorarios()
        lista.append(h)
        save(lista, key: horariosKey)
    }

    func getHorariosByDocente(_ docenteId: UUID) -> [HorarioModel] {
        getAllHorarios().filter { $0.docenteId == docenteId }
    }

    func deleteHorario(id: UUID) {
        var lista = getAllHorarios()
        lista.removeAll { $0.id == id }
        save(lista, key: horariosKey)
    }
}
