import SwiftUI

// Equivalente a Color.kt + Theme.kt
// En iOS los colores se definen como extensión de Color

struct EducateColors {
    static let primary      = Color(hex: "6A0DAD")   // PurplePrimary
    static let secondary    = Color(hex: "9C27B0")   // PurpleSecondary
    static let purpleLight  = Color(hex: "EDE7F6")   // PurpleLight
    static let background   = Color(hex: "F6F4FB")   // Background
    static let cardColor    = Color.white             // CardColor
    static let textPrimary  = Color(hex: "2D2D2D")   // TextPrimary
    static let textSecondary = Color(hex: "6E6E6E")  // TextSecondary
    static let success      = Color(hex: "4CAF50")   // Success
    static let warning      = Color(hex: "FF9800")   // Warning
    static let danger       = Color(hex: "F44336")   // Danger
}

// Extensión para crear Color desde hex string (equivalente a Color(0xFF...) en Compose)
extension Color {
    init(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if hexSanitized.hasPrefix("#") {
            hexSanitized = String(hexSanitized.dropFirst())
        }
        var int: UInt64 = 0
        guard Scanner(string: hexSanitized).scanHexInt64(&int), int > 0 else {
            self = EducateColors.primary
            return
        }
        let a, r, g, b: UInt64
        switch hexSanitized.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// Equivalente a Typography en Type.kt
struct EducateTypography {
    static let headlineLarge  = Font.system(size: 28, weight: .bold,   design: .default)
    static let headlineMedium = Font.system(size: 22, weight: .bold,   design: .default)
    static let headlineSmall  = Font.system(size: 18, weight: .bold,   design: .default)
    static let titleMedium    = Font.system(size: 16, weight: .semibold, design: .default)
    static let bodyLarge      = Font.system(size: 16, weight: .regular, design: .default)
    static let bodyMedium     = Font.system(size: 14, weight: .regular, design: .default)
    static let bodySmall      = Font.system(size: 12, weight: .regular, design: .default)
    static let labelSmall     = Font.system(size: 11, weight: .medium,  design: .default)
}
