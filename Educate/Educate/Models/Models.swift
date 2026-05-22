import Foundation

// ─────────────────────────────────────────────
// Equivalente a UserEntity.kt
// En iOS usamos structs con Codable + Identifiable
// CoreData o SwiftData reemplaza Room
// ─────────────────────────────────────────────
struct UserModel: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var username: String
    var clave: String
    var nombreCompleto: String
    var rol: String          // "admin", "estudiante", "padre", "docente"
    var documento: String?
    var telefono: String?
    var materias: String?    // Para docentes
    var curso: String?       // Para docentes y estudiantes
    var esDirector: Bool = false
    var idAcudiente: UUID?   // Para vincular estudiante con su padre/madre
    // Nuevos campos
    var direccion: String?
    var contactoEmergencia: String?
    var telefonoEmergencia: String?
    var fechaMatricula: String?
    var fechaRetiro: String?
}

// ─────────────────────────────────────────────
// Equivalente a NotaEntity.kt
// ─────────────────────────────────────────────
struct NotaModel: Identifiable, Codable {
    var id: UUID = UUID()
    var estudianteId: UUID
    var estudianteNombre: String
    var materia: String
    var nota: Double
    var comentario: String?
    var fecha: String
    var docenteId: UUID
}

// ─────────────────────────────────────────────
// Equivalente a PagoEntity.kt
// ─────────────────────────────────────────────
struct PagoModel: Identifiable, Codable {
    var id: UUID = UUID()
    var mes: String
    var año: Int
    var monto: Double
    var estado: String       // "Completo" | "Pendiente"
    var fechaPago: String?
    var metodoPago: String?  // "Efectivo" | "Tarjeta" | "Transferencia"
}

// ─────────────────────────────────────────────
// Equivalente a AsistenciaEntity.kt
// ─────────────────────────────────────────────
struct AsistenciaModel: Identifiable, Codable {
    var id: UUID = UUID()
    var estudianteId: UUID
    var estudianteNombre: String
    var curso: String
    var fecha: String
    var estado: String       // "presente" | "ausente" | "tarde"
    var docenteId: UUID
}

// ─────────────────────────────────────────────
// Equivalente a NotificacionEntity.kt
// ─────────────────────────────────────────────
struct NotificacionModel: Identifiable, Codable {
    var id: UUID = UUID()
    var titulo: String
    var mensaje: String
    var fecha: String
    var emisorId: UUID
    var emisorNombre: String
    var receptorId: UUID?
    var receptorRol: String? // "padre" | "estudiante" | "docente" | "todos"
    var curso: String?
}

// ─────────────────────────────────────────────
// Equivalente a JustificacionEntity.kt
// ─────────────────────────────────────────────
struct JustificacionModel: Identifiable, Codable {
    var id: UUID = UUID()
    var asistenciaId: UUID
    var estudianteId: UUID
    var motivo: String
    var fecha: String
    var estado: String = "Pendiente" // "Pendiente" | "Aprobada" | "Rechazada"
}

// ─────────────────────────────────────────────
// Equivalente a ReunionEntity.kt
// ─────────────────────────────────────────────
struct ReunionModel: Identifiable, Codable {
    var id: UUID = UUID()
    var emisorId: UUID
    var emisorNombre: String
    var receptorDocenteId: UUID
    var receptorDocenteNombre: String
    var motivo: String
    var fechaSolicitada: String
    var estado: String = "Pendiente" // "Pendiente" | "Aceptada" | "Rechazada"
}

struct CursoModel: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var nombre: String
    var descripcion: String?
    var cursoPadreId: UUID? // Para jerarquía: "Noveno" → "9A", "9B"
}

struct ExcusaModel: Identifiable, Codable {
    var id: UUID = UUID()
    var estudianteId: UUID
    var estudianteNombre: String
    var padreId: UUID
    var padreNombre: String
    var motivo: String
    var tipoExcusa: String = "general" // "medica" | "familiar" | "general" | "otra"
    var tipoEvidencia: String // "imagen" | "texto" | "firma" | "pdf"
    var evidenciaData: String? // base64 de imagen o firma, o texto
    var fecha: String
    var hora: String?
    var estado: String = "Pendiente" // "Pendiente" | "Aprobada" | "Rechazada"
    var autoMarcada: Bool = false // true si ya se marcó en asistencia
}

struct ObservacionModel: Identifiable, Codable {
    var id: UUID = UUID()
    var estudianteId: UUID
    var estudianteNombre: String
    var docenteId: UUID
    var docenteNombre: String
    var tipo: String // "positiva" | "negativa" | "incidente"
    var descripcion: String
    var fecha: String
    var notificadoPadre: Bool = false
}

struct ReporteAsistenciaModel: Identifiable, Codable {
    var id: UUID = UUID()
    var docenteId: UUID
    var docenteNombre: String
    var tipo: String // "excusa" | "permiso"
    var motivo: String
    var fecha: String
    var estado: String = "Pendiente" // "Pendiente" | "Aprobado" | "Rechazado"
}

struct CondicionalModel: Identifiable, Codable {
    var id: UUID = UUID()
    var estudianteId: UUID
    var estudianteNombre: String
    var tipo: String // "condicional" | "expulsion" | "acuerdo"
    var descripcion: String
    var fechaInicio: String
    var fechaFin: String?
    var activo: Bool = true
    var creadoPor: UUID
}

struct MateriaModel: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var nombre: String
    var descripcion: String?
}

struct AsignacionMateriaModel: Identifiable, Codable, Equatable, Hashable {
    var id: UUID = UUID()
    var materiaId: UUID
    var materiaNombre: String
    var docenteId: UUID
    var docenteNombre: String
    var cursoId: UUID?
    var cursoNombre: String?
}

struct HorarioModel: Identifiable, Codable {
    var id: UUID = UUID()
    var docenteId: UUID
    var diaSemana: String // "Lunes"..."Viernes"
    var horaInicio: String
    var horaFin: String
    var materiaId: UUID
    var materiaNombre: String
    var cursoId: UUID
    var cursoNombre: String
}
