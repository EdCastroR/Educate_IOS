import Foundation

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a AsistenciaApiService.kt (Retrofit)
//
// Android → iOS:
//   Retrofit + @GET/@POST interface   →  URLSession + async/await
//   suspend fun getAsistencia(...)    →  func getAsistencia(...) async throws
//   Call<ResponseBody>                →  URLRequest + JSONDecoder
//   Coroutine Dispatchers.IO          →  Task { } en background thread
// ─────────────────────────────────────────────────────────────────────────────

// Respuesta de la API
struct AsistenciaResponse: Codable {
    let id: String
    let estudianteNombre: String
    let curso: String
    let fecha: String
    let estado: String
}

// Errores de red
enum APIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError(String)
    case serverError(Int)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:         return "URL inválida"
        case .noData:             return "Sin datos del servidor"
        case .decodingError(let msg): return "Error al procesar respuesta: \(msg)"
        case .serverError(let code):  return "Error del servidor: \(code)"
        }
    }
}

// Equivalente a AsistenciaApiService.kt
// Usamos un actor para garantizar thread-safety (equivalente a Dispatchers.IO)
actor AsistenciaApiService {
    
    static let shared = AsistenciaApiService()
    
    // Equivalente a BASE_URL en Retrofit
    private let baseURL = "https://api.educate.example.com/v1"
    
    private init() {}
    
    // MARK: - GET Asistencia por curso y fecha
    // Equivalente a: @GET("asistencia/{curso}/{fecha}") suspend fun getAsistencia(...)
    func getAsistencia(curso: String, fecha: String) async throws -> [AsistenciaResponse] {
        guard let url = URL(string: "\(baseURL)/asistencia/\(curso)/\(fecha)") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else { throw APIError.noData }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError(httpResponse.statusCode)
        }
        
        do {
            return try JSONDecoder().decode([AsistenciaResponse].self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }
    
    // MARK: - POST Registrar Asistencia
    // Equivalente a: @POST("asistencia") suspend fun registrarAsistencia(@Body asistencia: ...)
    func registrarAsistencia(_ asistencia: AsistenciaModel) async throws {
        guard let url = URL(string: "\(baseURL)/asistencia") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(asistencia)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError(-1)
        }
    }
    
    // MARK: - GET Estudiantes por curso
    // Equivalente a: @GET("estudiantes/{curso}") suspend fun getEstudiantesByCurso(...)
    func getEstudiantesByCurso(_ curso: String) async throws -> [UserModel] {
        guard let url = URL(string: "\(baseURL)/estudiantes/\(curso)") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError(-1)
        }
        
        return try JSONDecoder().decode([UserModel].self, from: data)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a EducateRepository.kt
// Decide si los datos vienen de LocalDatabase (Room) o de la API (Retrofit)
// ─────────────────────────────────────────────────────────────────────────────
class EducateRepository {
    
    static let shared = EducateRepository()
    private let localDB = LocalDatabase.shared
    private let api = AsistenciaApiService.shared
    
    private init() {}
    
    // Offline-first: intenta API, fallback a local
    // Equivalente al patrón Repository con Room + Retrofit
    func getAsistenciaPorCurso(curso: String, fecha: String) async -> [AsistenciaModel] {
        do {
            // Intenta obtener de la API remota
            let remote = try await api.getAsistencia(curso: curso, fecha: fecha)
            // Convierte y guarda en local (cache)
            let modelos = remote.map { r in
                AsistenciaModel(
                    estudianteId: UUID(),
                    estudianteNombre: r.estudianteNombre,
                    curso: r.curso,
                    fecha: r.fecha,
                    estado: r.estado,
                    docenteId: UUID()
                )
            }
            return modelos
        } catch {
            // Fallback a base de datos local
            print("API no disponible, usando datos locales: \(error.localizedDescription)")
            return localDB.getAsistenciaPorCursoYFecha(curso: curso, fecha: fecha)
        }
    }
}
