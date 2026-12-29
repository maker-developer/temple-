import Foundation
import Observation

/// Todo lo que Temple sabe de ti. Se guarda en archivos dentro del iPhone,
/// visibles en la app Archivos: perfil.json, plan.json y registro.json.
@MainActor @Observable
final class Almacen {
    let ejercicios: [Ejercicio]
    let catalogo: [String: Ejercicio]
    let plantillas: Plantillas

    var perfil: Perfil? = nil { didSet { guardar(perfil, en: "perfil.json") } }
    var registro = Registro() { didSet { guardar(registro, en: "registro.json") } }
    var sesionActiva: SesionActiva? = nil { didSet { guardar(sesionActiva, en: "sesion-en-curso.json") } }

    private(set) var plan: Plan
    /// Cuándo se tocó el plan por última vez.
    private(set) var fechaPlan: Date? = nil
    /// Qué falla en plan.json, si falla algo. Mientras tanto sigue el plan anterior.
    private(set) var avisoPlan: String? = nil

    @ObservationIgnored let carpeta: URL
    @ObservationIgnored private var cargando = false

    init(carpeta: URL = .documentsDirectory) {
        self.carpeta = carpeta
        ejercicios = Self.recurso("ejercicios")
        plantillas = Self.recurso("planes")
        catalogo = Dictionary(ejercicios.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        plan = CreadorDePlan.plan(
            con: plantillas, objetivo: .salud, dias: 3, lugar: .gimnasio, nivel: .principiante, cuidado: false
        )
        cargar()
    }

    // MARK: Archivos

    var rutaDelPlan: URL { carpeta.appending(path: "plan.json") }

    private func cargar() {
        cargando = true
        perfil = leer("perfil.json")
        registro = leer("registro.json") ?? Registro()
        sesionActiva = leer("sesion-en-curso.json")
        cargando = false
        releerPlan()
    }

    /// Vuelve a leer plan.json. Se llama al abrir la app, por si lo cambiaste fuera.
    func releerPlan() {
        guard let datos = try? Data(contentsOf: rutaDelPlan) else { return }
        fechaPlan = (try? rutaDelPlan.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        do {
            plan = try Plan.leer(datos)
            avisoPlan = nil
        } catch {
            avisoPlan = error.localizedDescription
        }
    }

    /// Cambia el plan por el de un archivo que eliges tú. Solo lo acepta si está bien.
    func importarPlan(de url: URL) throws {
        let acceso = url.startAccessingSecurityScopedResource()
        defer { if acceso { url.stopAccessingSecurityScopedResource() } }
        let datos = try Data(contentsOf: url)
        _ = try Plan.leer(datos)
        try datos.write(to: rutaDelPlan, options: .atomic)
        releerPlan()
    }

    func guardarPlan(_ nuevo: Plan) {
        plan = nuevo
        avisoPlan = nil
        guardar(nuevo, en: "plan.json")
        fechaPlan = .now
    }

    private func leer<T: Decodable>(_ nombre: String) -> T? {
        let url = carpeta.appending(path: nombre)
        guard let datos = try? Data(contentsOf: url) else { return nil }
        let lector = JSONDecoder()
        lector.dateDecodingStrategy = .iso8601
        if let valor = try? lector.decode(T.self, from: datos) { return valor }
        // No se entiende: se aparta una copia para no pisar tus datos al guardar.
        let copia = carpeta.appending(path: "con-error-" + nombre)
        try? FileManager.default.removeItem(at: copia)
        try? FileManager.default.copyItem(at: url, to: copia)
        return nil
    }

    private func guardar<T: Encodable>(_ valor: T?, en nombre: String) {
        guard !cargando else { return }
        let url = carpeta.appending(path: nombre)
        guard let valor else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        let escritor = JSONEncoder()
        escritor.dateEncodingStrategy = .iso8601
        escritor.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try? escritor.encode(valor).write(to: url, options: .atomic)
    }

    private static func recurso<T: Decodable>(_ nombre: String) -> T {
        guard let url = Bundle.main.url(forResource: nombre, withExtension: "json"),
              let datos = try? Data(contentsOf: url),
              let valor = try? JSONDecoder().decode(T.self, from: datos)
        else { fatalError("Falta o está mal \(nombre).json dentro de la app") }
        return valor
    }

    // MARK: Perfil y plan

    /// Guarda la bienvenida: perfil, metas y el plan que sale de ella.
    func empezar(con nuevo: Perfil) {
        perfil = nuevo
        rehacerPlan()
    }

    func rehacerPlan() {
        guard let perfil else { return }
        guardarPlan(CreadorDePlan.plan(
            con: plantillas, objetivo: perfil.objetivo, dias: perfil.dias,
            lugar: perfil.lugar, nivel: perfil.nivel, cuidado: perfil.cuidado
        ))
    }

    func empezarDeCero() {
        sesionActiva = nil
        registro = Registro()
        perfil = nil
        try? FileManager.default.removeItem(at: rutaDelPlan)
        fechaPlan = nil
        avisoPlan = nil
    }

    // MARK: Semana

    struct Dia: Identifiable {
        let fecha: Date
        let sesion: Sesion
        let hechas: [SesionHecha]
        let esHoy: Bool
        var id: Date { fecha }
        var hecho: Bool { !hechas.isEmpty }
    }

    func semana(de hoy: Date = .now) -> [Dia] {
        let lunes = Calendario.lunes(de: hoy)
        return (0..<7).map { i in
            let fecha = Calendario.sumar(i, a: lunes)
            return Dia(
                fecha: fecha,
                sesion: plan.sesion(dia: i),
                hechas: registro.sesiones.filter { Calendario.mismoDia($0.fecha, fecha) },
                esHoy: Calendario.mismoDia(fecha, hoy)
            )
        }
    }

    func hechasEstaSemana(_ hoy: Date = .now) -> [SesionHecha] {
        let lunes = Calendario.lunes(de: hoy)
        let fin = Calendario.sumar(7, a: lunes)
        return registro.sesiones.filter { $0.fecha >= lunes && $0.fecha < fin }
    }

    func fuerzaEstaSemana(_ hoy: Date = .now) -> Int {
        hechasEstaSemana(hoy).filter { $0.tipo == .fuerza }.count
    }

    func sesionDeHoy(_ hoy: Date = .now) -> Sesion {
        plan.sesion(dia: Calendario.diaDeSemana(hoy))
    }

    /// Cuándo hiciste la sesión prevista para un día de esta semana (0 es lunes).
    /// Si una sesión se repite en la semana, cada vez cuenta aparte.
    func hecha(dia: Int, _ hoy: Date = .now) -> SesionHecha? {
        guard plan.semana.indices.contains(dia) else { return nil }
        let id = plan.semana[dia]
        let turno = plan.semana[...dia].filter { $0 == id }.count
        let hechas = hechasEstaSemana(hoy).filter { $0.sesion == id }
        return hechas.count >= turno ? hechas[turno - 1] : nil
    }

    /// La última sesión de fuerza de esta semana que se quedó sin hacer.
    func pendiente(_ hoy: Date = .now) -> Sesion? {
        guard let perfil else { return nil }
        let inicio = Calendario.inicioDelDia(perfil.inicio)
        let ayer = Calendario.inicioDelDia(hoy)
        return Array(semana(de: hoy).enumerated())
            .last { i, d in
                d.fecha >= inicio && d.fecha < ayer && d.sesion.tipo == .fuerza && hecha(dia: i, hoy) == nil
            }?
            .element.sesion
    }

    /// Semana del programa en la que estás, empezando en 1.
    func semanaDelPrograma(_ hoy: Date = .now) -> Int {
        guard let perfil else { return 1 }
        let dias = Calendario.dias(de: Calendario.lunes(de: perfil.inicio), a: Calendario.lunes(de: hoy))
        return max(1, dias / 7 + 1)
    }

    // MARK: Día a día

    func chequeo(_ fecha: Date = .now) -> Chequeo {
        registro.chequeos[Calendario.clave(fecha)] ?? Chequeo()
    }

    func guardarChequeo(_ chequeo: Chequeo, _ fecha: Date = .now) {
        registro.chequeos[Calendario.clave(fecha)] = chequeo
    }

    func bases(_ fecha: Date = .now) -> Set<Pilar> {
        registro.bases[Calendario.clave(fecha)] ?? []
    }

    func alternar(_ pilar: Pilar, _ fecha: Date = .now) {
        var hechas = bases(fecha)
        if hechas.remove(pilar) == nil { hechas.insert(pilar) }
        registro.bases[Calendario.clave(fecha)] = hechas
    }

    // MARK: Entrenar

    func nombre(_ e: EjercicioPlan) -> String {
        if let ficha = catalogo[e.id] { return ficha.nombre }
        if let propio = e.nombre { return propio }
        let texto = e.id.replacing("-", with: " ")
        return texto.prefix(1).uppercased() + texto.dropFirst()
    }

    func porTiempo(_ e: EjercicioPlan) -> Bool { catalogo[e.id]?.porTiempo == true }

    /// Lo último que hiciste en un ejercicio: punto de partida para hoy.
    func ultimaSerie(_ ejercicio: String) -> SerieHecha? {
        for sesion in registro.sesiones.sorted(by: { $0.fecha > $1.fecha }) {
            if let serie = sesion.series.last(where: { $0.ejercicio == ejercicio }) { return serie }
        }
        return nil
    }

    func terminarSesion(esfuerzo: Int?, ahora: Date = .now) {
        guard let activa = sesionActiva else { return }
        registro.sesiones.append(SesionHecha(
            fecha: ahora, sesion: activa.sesion.id, nombre: activa.sesion.nombre, tipo: activa.sesion.tipo,
            variante: activa.variante, minutos: max(1, Int(ahora.timeIntervalSince(activa.inicio) / 60)),
            esfuerzo: esfuerzo, series: activa.hechas.flatMap { $0 }
        ))
        sesionActiva = nil
    }
}

// MARK: - Calendario

/// La semana empieza en lunes, viva donde viva el teléfono.
enum Calendario {
    static let actual: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = .espanol
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()

    static func inicioDelDia(_ fecha: Date) -> Date { actual.startOfDay(for: fecha) }
    static func mismoDia(_ a: Date, _ b: Date) -> Bool { actual.isDate(a, inSameDayAs: b) }
    static func sumar(_ dias: Int, a fecha: Date) -> Date { actual.date(byAdding: .day, value: dias, to: fecha) ?? fecha }
    static func dias(de a: Date, a b: Date) -> Int { actual.dateComponents([.day], from: a, to: b).day ?? 0 }

    /// 0 es lunes y 6 es domingo.
    static func diaDeSemana(_ fecha: Date) -> Int { (actual.component(.weekday, from: fecha) + 5) % 7 }

    static func lunes(de fecha: Date) -> Date {
        sumar(-diaDeSemana(fecha), a: inicioDelDia(fecha))
    }

    static func clave(_ fecha: Date) -> String {
        let c = actual.dateComponents([.year, .month, .day], from: fecha)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

extension Locale {
    /// Español, con los números y las medidas de la región del teléfono.
    static let espanol = Locale(identifier: "es_" + (Locale.current.region?.identifier ?? "US"))
}

// MARK: - Peso en kilos o libras

enum Unidad: String, CaseIterable, Identifiable {
    case kg, lb

    var id: Self { self }
    static var delTelefono: Unidad { Locale.current.measurementSystem == .us ? .lb : .kg }

    /// Salto de cada toque al subir o bajar peso.
    var paso: Double { self == .kg ? 2.5 : 5 }

    func desde(kg: Double) -> Double { self == .kg ? kg : kg * 2.204_622_6 }
    func aKg(_ valor: Double) -> Double { self == .kg ? valor : valor / 2.204_622_6 }

    func texto(kg: Double, decimales: Int = 1) -> String {
        desde(kg: kg).formatted(.number.precision(.fractionLength(0...decimales)).locale(.espanol)) + " " + rawValue
    }
}
