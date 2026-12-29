import Foundation

// MARK: - Ejercicios

enum Musculo: String, Codable, CaseIterable, Identifiable {
    case pecho, espalda, hombros, biceps, triceps, cuadriceps, femorales, gluteos, pantorrillas, abdomen

    var id: Self { self }

    var nombre: String {
        switch self {
        case .pecho: "Pecho"
        case .espalda: "Espalda"
        case .hombros: "Hombros"
        case .biceps: "Bíceps"
        case .triceps: "Tríceps"
        case .cuadriceps: "Cuádriceps"
        case .femorales: "Femorales"
        case .gluteos: "Glúteos"
        case .pantorrillas: "Pantorrillas"
        case .abdomen: "Abdomen"
        }
    }
}

struct Ejercicio: Codable, Identifiable, Hashable {
    let id: String
    let nombre: String
    let equipo: String
    let principales: [Musculo]
    let secundarios: [Musculo]
    let claves: [String]
    let alternativas: [String]
    /// Se mide en segundos en vez de repeticiones.
    var porTiempo: Bool?

    var simbolo: String {
        switch equipo {
        case "Barra", "Barra o mancuernas": "figure.strengthtraining.traditional"
        case "Mancuernas": "dumbbell.fill"
        case "Polea": "figure.strengthtraining.functional"
        case "Máquina", "Máquina o peso corporal": "figure.hand.cycling"
        default: "figure.core.training"
        }
    }
}

// MARK: - Plan (vive en plan.json, fuera del código)

enum TipoSesion: String, Codable {
    case fuerza, cardio, movilidad, descanso
}

/// Un ejercicio tal como aparece en el plan.
struct EjercicioPlan: Codable, Hashable {
    /// Identificador del catálogo de ejercicios.
    var id: String
    /// Solo hace falta si el ejercicio no está en el catálogo.
    var nombre: String?
    var series: Int
    /// «6-10» repeticiones, o segundos si el ejercicio se mide por tiempo.
    var reps: String
    /// Repeticiones que dejas sin hacer en cada serie.
    var reserva: Int?
    /// Segundos entre series.
    var descanso: Int
    /// Los principales son los que se quedan en la versión corta.
    var principal: Bool?

    /// Primer número del rango: sirve de punto de partida al registrar.
    var repsIniciales: Int {
        Int(reps.prefix { $0.isNumber }) ?? 8
    }
}

struct Sesion: Codable, Hashable, Identifiable {
    var id: String
    var nombre: String
    var tipo: TipoSesion
    var minutos: Int?
    var guia: String?
    var ejercicios: [EjercicioPlan]?

    var lista: [EjercicioPlan] { ejercicios ?? [] }
    var totalSeries: Int { lista.reduce(0) { $0 + $1.series } }

    /// Minutos aproximados: los que diga el plan o, en fuerza, series y descansos.
    var duracion: Int {
        if let minutos { return minutos }
        guard !lista.isEmpty else { return 0 }
        let trabajo = lista.reduce(0) { $0 + $1.series * ($1.descanso + 40) }
        let total = 6 + Double(trabajo) / 60
        return Int((total / 5).rounded()) * 5
    }

    static let descanso = Sesion(
        id: "descanso", nombre: "Descanso", tipo: .descanso, minutos: nil,
        guia: "Hoy el cuerpo construye lo que entrenaste. Camina un poco y duerme bien.",
        ejercicios: nil
    )
}

struct Plan: Codable, Hashable {
    var version: Int
    var nombre: String
    var resumen: String
    /// Siete sesiones, de lunes a domingo. «descanso» es un día libre.
    var semana: [String]
    var sesiones: [Sesion]

    func sesion(_ id: String) -> Sesion {
        id == "descanso" ? .descanso : sesiones.first { $0.id == id } ?? .descanso
    }

    /// Sesión prevista para un día, donde 0 es lunes.
    func sesion(dia: Int) -> Sesion {
        semana.indices.contains(dia) ? sesion(semana[dia]) : .descanso
    }

    var diasDeFuerza: Int {
        semana.filter { sesion($0).tipo == .fuerza }.count
    }
}

/// Plantillas que vienen con la app y de las que sale el primer plan.
struct Plantillas: Codable {
    struct Plantilla: Codable, Identifiable {
        let id: String
        let lugar: Lugar
        let dias: Int
        let nombre: String
        let resumen: String
        let semana: [String]
    }

    let planes: [Plantilla]
    let sesiones: [Sesion]
}

// MARK: - Versiones de una sesión

/// Un mal día no cancela la sesión: la encoge.
enum Variante: String, Codable, CaseIterable, Identifiable {
    case completa, ligera, corta

    var id: Self { self }

    var nombre: String {
        switch self {
        case .completa: "Completa"
        case .ligera: "Ligera"
        case .corta: "Corta"
        }
    }

    func aplicar(a sesion: Sesion) -> Sesion {
        var nueva = sesion
        switch (self, sesion.tipo) {
        case (.completa, _), (_, .descanso):
            break
        case (.ligera, .fuerza):
            nueva.ejercicios = sesion.lista.map {
                var e = $0
                e.series = max(1, $0.series - 1)
                e.reserva = $0.reserva.map { $0 + 1 }
                return e
            }
        case (.corta, .fuerza):
            let marcados = sesion.lista.filter { $0.principal == true }
            let base = marcados.isEmpty ? sesion.lista : marcados
            nueva.ejercicios = base.prefix(3).map {
                var e = $0
                e.series = min(2, $0.series)
                return e
            }
        case (.ligera, _):
            nueva.minutos = sesion.minutos.map { max(10, $0 * 3 / 4) }
        case (.corta, _):
            nueva.minutos = sesion.minutos.map { min($0, 15) }
        }
        return nueva
    }
}

// MARK: - Perfil, objetivos y metas (perfil.json)

enum Objetivo: String, Codable, CaseIterable, Identifiable {
    case musculo, grasa, fuerza, resistencia, salud

    var id: Self { self }

    var nombre: String {
        switch self {
        case .musculo: "Ganar músculo"
        case .grasa: "Perder grasa"
        case .fuerza: "Ganar fuerza"
        case .resistencia: "Tener más fondo"
        case .salud: "Salud y energía"
        }
    }

    var detalle: String {
        switch self {
        case .musculo: "Series suficientes por músculo, proteína y paciencia."
        case .grasa: "Conservar la fuerza mientras bajas despacio."
        case .fuerza: "Más peso en los básicos, con descansos largos."
        case .resistencia: "Más cardio y un día de intervalos, sin soltar las pesas."
        case .salud: "Lo que más rinde con menos: fuerza, caminar y dormir."
        }
    }

    var simbolo: String {
        switch self {
        case .musculo: "figure.strengthtraining.traditional"
        case .grasa: "flame.fill"
        case .fuerza: "dumbbell.fill"
        case .resistencia: "figure.run"
        case .salud: "heart.fill"
        }
    }
}

enum Lugar: String, Codable, CaseIterable, Identifiable {
    case gimnasio, casa

    var id: Self { self }
    var nombre: String { self == .gimnasio ? "Gimnasio" : "Casa" }
    /// Días de fuerza para los que hay plan en cada lugar.
    var diasPosibles: ClosedRange<Int> { self == .gimnasio ? 2...5 : 2...4 }
}

enum Nivel: String, Codable, CaseIterable, Identifiable {
    case principiante, intermedio, avanzado

    var id: Self { self }

    var nombre: String {
        switch self {
        case .principiante: "Empiezo"
        case .intermedio: "Llevo meses"
        case .avanzado: "Llevo años"
        }
    }
}

struct Metas: Codable, Hashable {
    var sesiones: Int
    var cardioMinutos: Int
    var pasos: Int
    /// Gramos al día. Vacío si no sabemos tu peso.
    var proteina: Int?
    var sueno: Double
    var calma: Int
}

/// «Si pasa esto, entonces hago esto otro.»
struct PlanB: Codable, Hashable {
    var si: String
    var entonces: String
}

struct Perfil: Codable, Hashable {
    var version = 1
    var objetivo: Objetivo
    var porque: String
    var dias: Int
    var lugar: Lugar
    var nivel: Nivel
    var pesoKg: Double?
    /// Hay algo que conviene consultar con un médico antes de apretar.
    var cuidado: Bool
    var inicio: Date
    var semanas: Int
    var metas: Metas
    var planB: PlanB
}

// MARK: - Bases: todo lo que no es entrenar

enum Pilar: String, Codable, CaseIterable, Identifiable {
    case comer, moverse, dormir, mente

    var id: Self { self }

    var nombre: String {
        switch self {
        case .comer: "Comer"
        case .moverse: "Moverse"
        case .dormir: "Dormir"
        case .mente: "Mente"
        }
    }

    var simbolo: String {
        switch self {
        case .comer: "fork.knife"
        case .moverse: "figure.walk"
        case .dormir: "moon.fill"
        case .mente: "brain.head.profile"
        }
    }
}

// MARK: - Registro (registro.json)

struct SerieHecha: Codable, Hashable {
    var ejercicio: String
    var pesoKg: Double?
    var reps: Int
}

struct SesionHecha: Codable, Hashable, Identifiable {
    var id = UUID()
    var fecha: Date
    var sesion: String
    var nombre: String
    var tipo: TipoSesion
    var variante: Variante
    var minutos: Int
    /// De 1 (muy suave) a 10 (máximo).
    var esfuerzo: Int?
    var series: [SerieHecha]
}

/// Cómo llegas hoy. Todo va de 1 (mal) a 5 (bien).
struct Chequeo: Codable, Hashable {
    var sueno: Int?
    var energia: Int?
    var cuerpo: Int?
    var cabeza: Int?

    var respuestas: [Int] { [sueno, energia, cuerpo, cabeza].compactMap { $0 } }
    var completo: Bool { respuestas.count == 4 }

    /// Regla a la vista: la media de tus cuatro respuestas.
    var consejo: Variante {
        guard completo else { return .completa }
        let media = Double(respuestas.reduce(0, +)) / 4
        if media < 2.5 { return .corta }
        if media < 3.25 { return .ligera }
        return .completa
    }
}

struct Revision: Codable, Hashable, Identifiable {
    var id = UUID()
    var fecha: Date
    var bien: String
    var obstaculo: String
    var cambio: String
}

struct Registro: Codable {
    var version = 1
    var sesiones: [SesionHecha] = []
    /// La clave es el día: «2026-12-29».
    var chequeos: [String: Chequeo] = [:]
    var bases: [String: Set<Pilar>] = [:]
    var revisiones: [Revision] = []
}

// MARK: - Sesión en curso

struct SesionActiva: Codable, Hashable {
    var sesion: Sesion
    var variante: Variante
    var inicio: Date
    /// Ejercicio en el que estás.
    var indice = 0
    /// Series hechas de cada ejercicio, en el mismo orden que el plan.
    var hechas: [[SerieHecha]]
    var finDescanso: Date?
    var descanso: TimeInterval = 0

    init(sesion: Sesion, variante: Variante, inicio: Date = .now) {
        self.sesion = sesion
        self.variante = variante
        self.inicio = inicio
        hechas = sesion.lista.map { _ in [] }
    }

    /// Avance de cada ejercicio, de 0 a 1.
    var avance: [Double] {
        zip(sesion.lista, hechas).map { min(1, Double($1.count) / Double(max(1, $0.series))) }
    }

    var seriesHechas: Int { hechas.reduce(0) { $0 + $1.count } }
    var terminada: Bool { !avance.isEmpty && avance.allSatisfy { $0 >= 1 } }
}
