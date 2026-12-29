import Foundation

/// Convierte lo que pides en la bienvenida en un plan y unas metas.
/// El resultado se guarda como archivo: a partir de ahí manda el archivo.
enum CreadorDePlan {
    static func plan(
        con plantillas: Plantillas, objetivo: Objetivo, dias: Int, lugar: Lugar, nivel: Nivel, cuidado: Bool
    ) -> Plan {
        let rango = lugar.diasPosibles
        let ajustados = min(max(dias, rango.lowerBound), rango.upperBound)
        let plantilla = plantillas.planes.first { $0.lugar == lugar && $0.dias == ajustados } ?? plantillas.planes[0]
        let suave = nivel == .principiante || cuidado

        let semana = semana(plantilla.semana, para: objetivo, suave: suave)
        let usadas = plantillas.sesiones
            .filter { semana.contains($0.id) }
            .map { adaptar($0, a: objetivo, lugar: lugar, suave: suave) }

        return Plan(
            version: 1, nombre: plantilla.nombre, resumen: plantilla.resumen,
            semana: semana, sesiones: usadas
        )
    }

    private static func semana(_ base: [String], para objetivo: Objetivo, suave: Bool) -> [String] {
        var semana = base
        if objetivo == .resistencia || objetivo == .grasa {
            semana = semana.map { $0 == "movilidad" ? "cardio-suave" : $0 }
        }
        // Los intervalos piden una base previa: no se ponen a quien empieza.
        if objetivo == .resistencia, !suave, let i = semana.firstIndex(of: "cardio-suave") {
            semana[i] = "intervalos"
        }
        return semana
    }

    private static func adaptar(_ sesion: Sesion, a objetivo: Objetivo, lugar: Lugar, suave: Bool) -> Sesion {
        guard sesion.tipo == .fuerza else { return sesion }
        var nueva = sesion
        var basicos = 0
        nueva.ejercicios = sesion.lista.map { original in
            var e = original
            if suave {
                e.series = min(3, e.series)
                e.reserva = e.reserva.map { max(3, $0) }
            }
            // Para fuerza, los dos primeros básicos van con más peso y más descanso.
            if objetivo == .fuerza, e.principal == true, basicos < 2 {
                basicos += 1
                e.reps = lugar == .casa ? "6-8" : (suave ? "5-8" : "3-6")
                e.descanso = max(180, e.descanso)
            }
            return e
        }
        return nueva
    }

    static func metas(dias: Int, pesoKg: Double?) -> Metas {
        Metas(
            sesiones: dias,
            cardioMinutos: 150,
            pasos: 7000,
            proteina: pesoKg.map(proteina),
            sueno: 7.5,
            calma: 5
        )
    }

    /// 1.6 g por kilo de peso, redondeado a 5 g.
    static func proteina(pesoKg: Double) -> Int {
        Int((pesoKg * 1.6 / 5).rounded()) * 5
    }
}

// MARK: - Volumen por músculo

extension Plan {
    /// Series por semana y músculo. Cuenta 1 si es el principal y ½ si solo ayuda.
    func volumen(_ catalogo: [String: Ejercicio]) -> [(musculo: Musculo, series: Double)] {
        var total: [Musculo: Double] = [:]
        for id in semana {
            for e in sesion(id).lista {
                guard let ficha = catalogo[e.id] else { continue }
                for m in ficha.principales { total[m, default: 0] += Double(e.series) }
                for m in ficha.secundarios { total[m, default: 0] += Double(e.series) / 2 }
            }
        }
        return Musculo.allCases.map { ($0, total[$0] ?? 0) }
    }

    var minutosDeCardio: Int {
        semana.map(sesion).filter { $0.tipo == .cardio }.reduce(0) { $0 + $1.duracion }
    }
}

// MARK: - Comprobar un plan que viene de fuera

struct ErrorDePlan: LocalizedError {
    let errorDescription: String?
    init(_ texto: String) { errorDescription = texto }
}

extension Plan {
    /// Lee y revisa un plan. Si algo no cuadra, dice qué y dónde, en claro.
    static func leer(_ datos: Data) throws -> Plan {
        let plan: Plan
        do {
            plan = try JSONDecoder().decode(Plan.self, from: datos)
        } catch let error as DecodingError {
            throw ErrorDePlan(explicar(error))
        }
        try plan.revisar()
        return plan
    }

    private func revisar() throws {
        guard semana.count == 7 else {
            throw ErrorDePlan("«semana» debe tener 7 días y tiene \(semana.count).")
        }
        let conocidas = Set(sesiones.map(\.id)).union(["descanso"])
        if let falta = semana.first(where: { !conocidas.contains($0) }) {
            throw ErrorDePlan("La semana usa «\(falta)», pero esa sesión no existe.")
        }
        guard Set(sesiones.map(\.id)).count == sesiones.count else {
            throw ErrorDePlan("Hay dos sesiones con el mismo «id».")
        }
        for sesion in sesiones {
            if sesion.tipo == .fuerza, sesion.lista.isEmpty {
                throw ErrorDePlan("«\(sesion.nombre)» no tiene ejercicios.")
            }
            for e in sesion.lista where !(1...20).contains(e.series) || !(0...900).contains(e.descanso) {
                throw ErrorDePlan("Revisa «\(e.nombre ?? e.id)» en «\(sesion.nombre)»: series de 1 a 20 y descanso de 0 a 900 segundos.")
            }
        }
    }

    private static func explicar(_ error: DecodingError) -> String {
        func lugar(_ camino: [any CodingKey]) -> String {
            let partes = camino.map { $0.intValue.map { "nº \($0 + 1)" } ?? "«\($0.stringValue)»" }
            return partes.isEmpty ? "el archivo" : partes.joined(separator: ", ")
        }
        switch error {
        case .keyNotFound(let clave, let contexto):
            return "Falta «\(clave.stringValue)» en \(lugar(contexto.codingPath))."
        case .typeMismatch(_, let contexto), .valueNotFound(_, let contexto):
            return "El valor de \(lugar(contexto.codingPath)) no es del tipo esperado."
        case .dataCorrupted(let contexto):
            return contexto.codingPath.isEmpty
                ? "El archivo no es un JSON válido. Suele ser una coma o unas comillas."
                : "El valor de \(lugar(contexto.codingPath)) no es válido."
        @unknown default:
            return "No se pudo leer el archivo."
        }
    }
}
