import SwiftUI

/// Una sola pregunta al día: ¿qué toca hoy?
struct HoyView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion
    @State private var variante: Variante = .completa
    @State private var editandoPlanB = false

    private var hoy: Date { navegacion.hoy }

    private var fecha: String {
        let texto = hoy.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(.espanol))
        return texto.prefix(1).uppercased() + texto.dropFirst()
    }

    var body: some View {
        let sesion = almacen.sesionDeHoy(hoy)
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                VStack(alignment: .leading, spacing: 30) {
                    SemanaView(hoy: hoy)
                    Protagonista(sesion: sesion, hoy: hoy, variante: $variante)
                }
                if let pendiente = almacen.pendiente(hoy), pendiente.id != sesion.id {
                    AvisoPendiente(sesion: pendiente)
                }
                ChequeoView(hoy: hoy) { variante = $0 }
                bases
                planB
            }
            .padding(.horizontal, Tema.margen)
            .padding(.top, 10)
            .padding(.bottom, 40)
        }
        .fondoTemple()
        .navigationTitle("Hoy")
        .navigationSubtitle(fecha)
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { BotonPerfil() }
        .onChange(of: hoy, initial: true) { variante = almacen.chequeo(hoy).consejo }
        .sheet(isPresented: $editandoPlanB) { EditarPlanB() }
    }

    private var bases: some View {
        Seccion("Tus bases de hoy") {
            let metas = almacen.perfil?.metas
            let hechas = almacen.bases(hoy)
            Repartido {
                ForEach(Pilar.allCases) { pilar in
                    Moneda(pilar: pilar, meta: metas?.corta(pilar) ?? "", hecha: hechas.contains(pilar)) {
                        almacen.alternar(pilar, hoy)
                    }
                }
            }
        }
    }

    @ViewBuilder private var planB: some View {
        if let plan = almacen.perfil?.planB {
            Seccion(titulo: "Tu plan B") {
                Button("Cambiar") { editandoPlanB = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Tema.enlace)
            } contenido: {
                Text("Si **\(plan.si)**, entonces **\(plan.entonces)**.")
                    .font(.title3)
                    .foregroundStyle(Tema.texto)
                    .lineSpacing(3)
                    .placa()
            }
        }
    }
}

/// Cuatro en fila, o en columna si usas letra muy grande.
private struct Repartido<Contenido: View>: View {
    @Environment(\.dynamicTypeSize) private var letra
    @ViewBuilder let contenido: Contenido

    var body: some View {
        let diseno = letra.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 22))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 4))
        diseno { contenido }
    }
}

extension Metas {
    /// La meta en dos palabras, para caber bajo una moneda.
    func corta(_ pilar: Pilar) -> String {
        switch pilar {
        case .comer: proteina.map { "\($0) g proteína" } ?? "Proteína en cada comida"
        case .moverse: "\(pasos.texto) pasos"
        case .dormir: sueno.horas
        case .mente: "\(calma) min de calma"
        }
    }
}

// MARK: - Semana

/// Los siete días como una barra de acero que se templa sesión a sesión.
struct SemanaView: View {
    let hoy: Date
    @Environment(Almacen.self) private var almacen

    private static let letras: [String] = {
        let s = Calendario.actual.veryShortStandaloneWeekdaySymbols
        return Array(s[1...]) + [s[0]]
    }()

    var body: some View {
        let dias = almacen.semana(de: hoy)
        let hechas = almacen.fuerzaEstaSemana(hoy)
        let meta = almacen.plan.diasDeFuerza

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Semana \(almacen.semanaDelPrograma(hoy)) de \(almacen.perfil?.semanas ?? 12)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Tema.texto)
                Spacer()
                Text(hechas >= meta ? "Meta cumplida" : "\(hechas) de \(meta) sesiones de fuerza")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            BarraDeTemple(
                tramos: dias.map { $0.hecho ? 1 : 0 },
                grabados: Set(dias.indices.filter { dias[$0].sesion.tipo == .fuerza })
            )
            HStack(spacing: 0) {
                ForEach(dias.indices, id: \.self) { i in
                    Text(Self.letras[i])
                        .font(.footnote.weight(dias[i].esHoy ? .bold : .medium))
                        .foregroundStyle(dias[i].esHoy ? Tema.fondo : Tema.texto2)
                        .frame(width: 26, height: 26)
                        .background { if dias[i].esHoy { Circle().fill(Tema.texto) } }
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Esta semana")
        .accessibilityValue("\(hechas) de \(meta) sesiones de fuerza hechas")
    }
}

// MARK: - La sesión de hoy

struct Protagonista: View {
    let sesion: Sesion
    let hoy: Date
    @Binding var variante: Variante
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    private var ajustada: Sesion { variante.aplicar(a: sesion) }

    private var hecha: SesionHecha? { almacen.hecha(dia: Calendario.diaDeSemana(hoy), hoy) }

    /// «Sentadilla con barra, press de banca, remo en polea y 3 más»
    private var ejercicios: String {
        let nombres = ajustada.lista.map(almacen.nombre)
        let primeros = nombres.prefix(3).enumerated().map { i, n in i == 0 ? n : n.prefix(1).lowercased() + n.dropFirst() }
        let resto = nombres.count - primeros.count
        guard resto > 0 else { return primeros.formatted(.list(type: .and).locale(.espanol)) }
        return primeros.joined(separator: ", ") + " y \(resto) más"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(sesion.nombre)
                    .font(.ancha(.largeTitle, .heavy))
                    .foregroundStyle(Tema.texto)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let hecha {
                    Text(textoHecha(hecha))
                        .font(.body.weight(.medium))
                        .foregroundStyle(Tema.texto)
                } else {
                    if sesion.tipo != .descanso {
                        Text(ajustada.resumen)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Tema.texto)
                            .contentTransition(.numericText())
                    }
                    Text(sesion.tipo == .fuerza ? ejercicios : (sesion.guia ?? ""))
                        .font(.body)
                        .foregroundStyle(Tema.texto2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if almacen.sesionActiva != nil {
                Button("Seguir con la sesión") { navegacion.entrenando = true }
                    .buttonStyle(BotonPrincipal())
            } else if hecha != nil || sesion.tipo == .descanso {
                manana
            } else {
                Picker("Versión de la sesión", selection: $variante.animation(.snappy)) {
                    ForEach(Variante.allCases) { Text($0.nombre).tag($0) }
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                Button("Empezar") { navegacion.empezar(sesion, variante, en: almacen) }
                    .buttonStyle(BotonPrincipal())
            }
        }
    }

    private func textoHecha(_ hecha: SesionHecha) -> String {
        let dia = Calendario.mismoDia(hecha.fecha, hoy)
            ? "Hecha hoy"
            : "Hecha el \(hecha.fecha.formatted(.dateTime.weekday(.wide).locale(.espanol)))"
        let esfuerzo = hecha.esfuerzo.map { ", esfuerzo \($0) de 10" } ?? ""
        return "\(dia): \(hecha.minutos) min\(esfuerzo)."
    }

    private var manana: some View {
        let siguiente = almacen.sesionDeHoy(Calendario.sumar(1, a: hoy))
        return NavigationLink {
            SesionView(sesion: siguiente)
        } label: {
            FilaEnlace(titulo: "Mañana: \(siguiente.nombre)", detalle: siguiente.resumen, simbolo: siguiente.tipo.simbolo)
                .padding(.horizontal, 18)
                .background(Tema.placa, in: .rect(cornerRadius: Tema.radio, style: .continuous))
        }
        .buttonStyle(Pulsable())
    }
}

/// Fallar un día no pasa nada. Lo que cuenta es volver al siguiente.
struct AvisoPendiente: View {
    let sesion: Sesion
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "arrow.uturn.forward")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Tema.enlace)
            VStack(alignment: .leading, spacing: 3) {
                Text("Quedó pendiente \(sesion.nombre)")
                    .font(.headline)
                    .foregroundStyle(Tema.texto)
                Text("Hazla hoy, aunque sea corta. Volver es lo que más cuenta.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Hacerla") { navegacion.empezar(sesion, .corta, en: almacen) }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Tema.enlace)
        }
        .placa(relleno: 18)
    }
}

// MARK: - Cómo llegas

struct ChequeoView: View {
    let hoy: Date
    let alDecidir: (Variante) -> Void
    @Environment(Almacen.self) private var almacen
    @State private var abierto = false

    private var chequeo: Chequeo { almacen.chequeo(hoy) }

    var body: some View {
        Seccion(titulo: "¿Cómo llegas hoy?") {
            if chequeo.completo, !abierto {
                Button("Cambiar") { withAnimation(.smooth) { abierto = true } }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Tema.enlace)
            } else {
                Text("De mal a bien")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
        } contenido: {
            VStack(alignment: .leading, spacing: 0) {
                if chequeo.completo, !abierto {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Image(systemName: icono)
                            .font(.headline)
                            .foregroundStyle(Tema.enlace)
                        Text(consejo)
                            .font(.body)
                            .foregroundStyle(Tema.texto)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Escala(titulo: "Sueño", extremos: ("fatal", "genial"), valor: valor(\.sueno))
                    Escala(titulo: "Energía", extremos: ("sin fuerzas", "a tope"), valor: valor(\.energia))
                    Escala(titulo: "Cuerpo", extremos: ("dolorido", "fresco"), valor: valor(\.cuerpo))
                    Escala(titulo: "Cabeza", extremos: ("tenso", "tranquilo"), valor: valor(\.cabeza))
                    Text("Con tus respuestas te propongo la versión de hoy. Es su media, sin fórmulas ocultas.")
                        .font(.footnote)
                        .foregroundStyle(Tema.texto2)
                        .padding(.top, 8)
                }
            }
            .placa()
        }
    }

    private var consejo: String {
        switch chequeo.consejo {
        case .completa: "Llegas bien. Haz la sesión completa."
        case .ligera: "Llegas justo. Mejor la ligera: una serie menos por ejercicio."
        case .corta: "Hoy pesa. Haz la corta o descansa: también cuenta."
        }
    }

    private var icono: String {
        switch chequeo.consejo {
        case .completa: "bolt.fill"
        case .ligera: "wind"
        case .corta: "leaf.fill"
        }
    }

    private func valor(_ campo: WritableKeyPath<Chequeo, Int?>) -> Binding<Int?> {
        Binding {
            chequeo[keyPath: campo]
        } set: { nuevo in
            var c = chequeo
            let faltaba = !c.completo
            c[keyPath: campo] = nuevo
            almacen.guardarChequeo(c, hoy)
            guard c.completo else { return }
            alDecidir(c.consejo)
            if faltaba { withAnimation(.smooth) { abierto = false } }
        }
    }
}

// MARK: - Plan B

struct EditarPlanB: View {
    @Environment(Almacen.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @State private var si = ""
    @State private var entonces = ""

    private let ideas = [
        PlanB(si: "salgo tarde del trabajo", entonces: "hago la versión corta en casa"),
        PlanB(si: "no tengo ganas", entonces: "hago solo el primer ejercicio y luego decido"),
        PlanB(si: "me salto un día", entonces: "entreno al día siguiente, sin falta")
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Si…") {
                    TextField("lo que suele torcer tu día", text: $si, axis: .vertical)
                }
                Section("Entonces…") {
                    TextField("lo que harás en su lugar", text: $entonces, axis: .vertical)
                }
                Section {
                    ForEach(ideas, id: \.self) { idea in
                        Button {
                            si = idea.si
                            entonces = idea.entonces
                        } label: {
                            Text("Si \(idea.si), entonces \(idea.entonces).")
                                .foregroundStyle(Tema.texto)
                        }
                    }
                } header: {
                    Text("Ideas")
                } footer: {
                    Text("Decidirlo antes funciona mejor que decidirlo cansado.")
                }
            }
            .navigationTitle("Tu plan B")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar", systemImage: "xmark") { cerrar() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", systemImage: "checkmark") {
                        almacen.perfil?.planB = PlanB(si: limpio(si), entonces: limpio(entonces))
                        cerrar()
                    }
                    .disabled(limpio(si).isEmpty || limpio(entonces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            si = almacen.perfil?.planB.si ?? ""
            entonces = almacen.perfil?.planB.entonces ?? ""
        }
    }

    /// Sin espacios ni punto final: la frase ya los pone.
    private func limpio(_ texto: String) -> String {
        texto.trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ".,")))
    }
}
