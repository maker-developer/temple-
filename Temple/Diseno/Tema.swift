import SwiftUI

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }

    /// Un color con su valor en modo claro y en modo oscuro.
    init(claro: UInt32, oscuro: UInt32) {
        self.init(uiColor: UIColor { rasgos in
            UIColor(hex: rasgos.userInterfaceStyle == .dark ? oscuro : claro)
        })
    }
}

/// La identidad de Temple: acero, y los colores que toma al templarse.
enum Tema {
    // Superficies
    static let fondo = Color(claro: 0xECEEF1, oscuro: 0x0D0F12)
    static let placa = Color(claro: 0xFFFFFF, oscuro: 0x171A1F)
    static let relieve = Color(claro: 0xEFF1F4, oscuro: 0x23272E)
    static let linea = Color(claro: 0xDCE0E6, oscuro: 0x2C313A)

    // Texto
    static let texto = Color(claro: 0x14171B, oscuro: 0xF3F1EC)
    static let texto2 = Color(claro: 0x4E5561, oscuro: 0xA9AEB7)

    // Acción
    static let accion = Color(claro: 0xE5A534, oscuro: 0xEDB04A)
    static let sobreAccion = Color(hex: 0x1A1305)
    static let enlace = Color(claro: 0x8A5C00, oscuro: 0xEDB04A)

    // Datos. Validados para daltonismo y contraste en claro y oscuro.
    static let oro = Color(claro: 0xB07A0A, oscuro: 0xC88B1F)
    static let azul = Color(claro: 0x2B62D0, oscuro: 0x4F86EC)
    static let ciruela = Color(claro: 0xA03A80, oscuro: 0xBE5C9A)
    static let bronce = Color(claro: 0xC24A17, oscuro: 0xD9622F)
    static let verde = Color(claro: 0x12805A, oscuro: 0x2FA37A)

    // Acero frío
    static let aceroClaro = Color(claro: 0xD3D8DF, oscuro: 0x474E58)
    static let aceroOscuro = Color(claro: 0xAFB6C1, oscuro: 0x2B3038)

    /// De paja a celeste: el orden real en que se colorea el acero al calentarlo.
    static let temple = Gradient(stops: [
        .init(color: Color(hex: 0xF2D78F), location: 0),
        .init(color: Color(hex: 0xE6A93C), location: 0.20),
        .init(color: Color(hex: 0xC9602B), location: 0.42),
        .init(color: Color(hex: 0x93407C), location: 0.62),
        .init(color: Color(hex: 0x3B62C6), location: 0.82),
        .init(color: Color(hex: 0x84BAD9), location: 1)
    ])

    // Medidas
    static let margen: CGFloat = 20
    static let radio: CGFloat = 26
}

extension Pilar {
    var color: Color {
        switch self {
        case .comer: Tema.verde
        case .moverse: Tema.bronce
        case .dormir: Tema.azul
        case .mente: Tema.ciruela
        }
    }
}

extension TipoSesion {
    var color: Color {
        switch self {
        case .fuerza: Tema.oro
        case .cardio: Tema.bronce
        case .movilidad: Tema.verde
        case .descanso: Tema.linea
        }
    }

    var simbolo: String {
        switch self {
        case .fuerza: "dumbbell.fill"
        case .cardio: "figure.run"
        case .movilidad: "figure.cooldown"
        case .descanso: "moon.zzz.fill"
        }
    }
}

extension Font {
    /// SF Pro ancha: la voz de los títulos y las cifras.
    static func ancha(_ estilo: Font.TextStyle, _ peso: Font.Weight = .bold) -> Font {
        .system(estilo, weight: peso).width(.expanded)
    }
}
