import SwiftUI

/// Cinco preguntas y un plan. Lo que respondes decide el plan y las metas.
struct BienvenidaView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(\.accessibilityReduceMotion) private var sinMovimiento
    @AppStorage("unidad") private var unidad = Unidad.delTelefono

    private enum Paso: Int, CaseIterable {
        case inicio, objetivo, porque, semana, salud, listo
    }

    @State private var paso = Paso.inicio
    @State private var encendida = false

    @State private var objetivo: Objetivo?
    @State private var porque = ""
    @State private var lugar = Lugar.gimnasio
    @State private var dias = 3
    @State private var nivel = Nivel.principiante
    @State private var peso: Double?
    @State private var cuidado: Bool?
    @FocusState private var escribiendo: Bool

    var body: some View {
        VStack(spacing: 0) {
            if paso != .inicio { cabecera }
            ScrollView {
                contenido
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .id(paso)
            .transition(sinMovimiento ? .opacity : .asymmetric(
                insertion: .opacity.combined(with: .offset(x: 28)),
                removal: .opacity
            ))
            pie
        }
        .fondoTemple(alto: 640)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Listo") { escribiendo = false }
            }
        }
    }

    // MARK: Marco

    private var cabecera: some View {
        HStack(spacing: 14) {
            Button("Atrás", systemImage: "chevron.left") { ir(-1) }
                .labelStyle(.iconOnly)
                .font(.headline)
                .foregroundStyle(Tema.texto)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
            BarraDeTemple(tramos: (1..<Paso.allCases.count).map { $0 <= paso.rawValue ? 1 : 0 }, alto: 16)
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 10)
        .padding(.top, 4)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Paso \(paso.rawValue) de \(Paso.allCases.count - 1)")
    }

    private var pie: some View {
        VStack(spacing: 10) {
            if paso == .salud {
                Button("No, nada de esto") { responderSalud(false) }.buttonStyle(BotonPrincipal())
                Button("Sí, algo me aplica") { responderSalud(true) }.buttonStyle(BotonSecundario())
            } else {
                Button(textoBoton) { paso == .listo ? terminar() : ir(1) }
                    .buttonStyle(BotonPrincipal())
                    .disabled(paso == .objetivo && objetivo == nil)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private var textoBoton: String {
        switch paso {
        case .inicio: "Empezar"
        case .porque where porque.isEmpty: "Saltar"
        case .listo: "Entrar"
        default: "Seguir"
        }
    }

    private func ir(_ salto: Int) {
        escribiendo = false
        guard let siguiente = Paso(rawValue: paso.rawValue + salto) else { return }
        withAnimation(.smooth(duration: 0.4)) { paso = siguiente }
    }

    private func responderSalud(_ valor: Bool) {
        cuidado = valor
        ir(1)
    }

    // MARK: Pasos

    @ViewBuilder private var contenido: some View {
        switch paso {
        case .inicio: inicio
        case .objetivo: pasoObjetivo
        case .porque: pasoPorque
        case .semana: pasoSemana
        case .salud: pasoSalud
        case .listo: pasoListo
        }
    }

    private func titulo(_ texto: String, _ detalle: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(texto)
                .font(.ancha(.title, .heavy))
                .foregroundStyle(Tema.texto)
                .accessibilityAddTraits(.isHeader)
            Text(detalle)
                .font(.body)
                .foregroundStyle(Tema.texto2)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var inicio: some View {
        VStack(alignment: .leading, spacing: 34) {
            Spacer(minLength: 110)
            BarraDeTemple(tramos: Array(repeating: encendida ? 1 : 0, count: 7), alto: 76)
            VStack(alignment: .leading, spacing: 16) {
                Text("Temple")
                    .font(.system(size: 60, weight: .black).width(.expanded))
                    .foregroundStyle(Tema.texto)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("El acero se hace fuerte con calor, una y otra vez. Tú, con semanas cumplidas.")
                    .font(.title3)
                    .foregroundStyle(Tema.texto)
                    .lineSpacing(3)
                Text("Entreno, comida, movimiento, sueño y cabeza en un solo sitio.")
                    .font(.body)
                    .foregroundStyle(Tema.texto2)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            encendida = true
        }
    }

    private var pasoObjetivo: some View {
        VStack(alignment: .leading, spacing: 24) {
            titulo("¿Qué quieres conseguir?", "Elige lo que más te importa ahora. Podrás cambiarlo.")
            VStack(spacing: 10) {
                ForEach(Objetivo.allCases) { o in
                    let elegido = objetivo == o
                    Button { objetivo = o } label: {
                        HStack(spacing: 16) {
                            Image(systemName: o.simbolo)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(elegido ? Tema.sobreAccion : Tema.texto2)
                                .frame(width: 34)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(o.nombre)
                                    .font(.headline)
                                    .foregroundStyle(elegido ? Tema.sobreAccion : Tema.texto)
                                Text(o.detalle)
                                    .font(.subheadline)
                                    .foregroundStyle(elegido ? Tema.sobreAccion.opacity(0.85) : Tema.texto2)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 15)
                        .background(
                            elegido ? AnyShapeStyle(Tema.accion.gradient) : AnyShapeStyle(Tema.placa),
                            in: .rect(cornerRadius: 20, style: .continuous)
                        )
                    }
                    .buttonStyle(Pulsable())
                    .accessibilityAddTraits(elegido ? .isSelected : [])
                }
            }
            .animation(.snappy(duration: 0.22), value: objetivo)
            .sensoryFeedback(.selection, trigger: objetivo)
        }
    }

    private var pasoPorque: some View {
        VStack(alignment: .leading, spacing: 24) {
            titulo("¿Por qué ahora?", "Con tus palabras. Te lo recordaré cuando cueste.")
            TextField("Quiero subir escaleras sin ahogarme y verme bien en verano…", text: $porque, axis: .vertical)
                .font(.title3)
                .lineLimit(4...8)
                .focused($escribiendo)
                .placa()
            Text("Quien entrena por razones propias aguanta más tiempo que quien lo hace por obligación.")
                .font(.footnote)
                .foregroundStyle(Tema.texto2)
        }
    }

    private var pasoSemana: some View {
        VStack(alignment: .leading, spacing: 28) {
            titulo("¿Cómo es tu semana?", "Mejor pocos días que cumplas que muchos que no.")
            VStack(alignment: .leading, spacing: 22) {
                grupo("Dónde entrenas") {
                    Picker("Dónde entrenas", selection: $lugar) {
                        ForEach(Lugar.allCases) { Text($0.nombre).tag($0) }
                    }
                }
                grupo("Días de fuerza por semana") {
                    Picker("Días de fuerza por semana", selection: $dias) {
                        ForEach(Array(lugar.diasPosibles), id: \.self) { Text("\($0)").tag($0) }
                    }
                }
                grupo("Tu experiencia con las pesas") {
                    Picker("Tu experiencia con las pesas", selection: $nivel) {
                        ForEach(Nivel.allCases) { Text($0.nombre).tag($0) }
                    }
                }
                Separador()
                VStack(alignment: .leading, spacing: 10) {
                    Text("Tu peso").font(.subheadline.weight(.semibold))
                    HStack(spacing: 12) {
                        TextField("Opcional", value: $peso, format: .number.precision(.fractionLength(0...1)))
                            .keyboardType(.decimalPad)
                            .focused($escribiendo)
                            .font(.ancha(.title3))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Tema.relieve, in: .rect(cornerRadius: 14, style: .continuous))
                            .accessibilityLabel("Tu peso, opcional")
                        Picker("Unidad", selection: $unidad) {
                            ForEach(Unidad.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 112)
                    }
                    Text("Solo sirve para calcular tu proteína.")
                        .font(.footnote)
                        .foregroundStyle(Tema.texto2)
                }
            }
            .foregroundStyle(Tema.texto)
            .placa()
        }
        .onChange(of: lugar) { dias = min(dias, lugar.diasPosibles.upperBound) }
        .onChange(of: unidad) { antes, ahora in
            peso = peso.map { ahora.desde(kg: antes.aKg($0)).rounded() }
        }
        .sensoryFeedback(.selection, trigger: dias)
    }

    private func grupo(_ nombre: String, @ViewBuilder selector: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(nombre).font(.subheadline.weight(.semibold))
            selector().pickerStyle(.segmented).controlSize(.large)
        }
    }

    private var pasoSalud: some View {
        VStack(alignment: .leading, spacing: 24) {
            titulo("Antes de apretar", "¿Te aplica algo de esto?")
            VStack(alignment: .leading, spacing: 18) {
                punto("heart.text.clipboard", "Enfermedad del corazón, dolor en el pecho o mareos al hacer esfuerzo")
                punto("bandage", "Una lesión, una operación reciente o un embarazo")
                punto("pills", "Medicación para el corazón o la tensión")
            }
            .placa()
            Text("Si es que sí, habla con tu médico antes de subir la intensidad. Tu plan empezará más suave. Temple no sustituye a un profesional.")
                .font(.footnote)
                .foregroundStyle(Tema.texto2)
        }
    }

    private func punto(_ simbolo: String, _ texto: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: simbolo)
                .foregroundStyle(Tema.enlace)
                .frame(width: 26)
            Text(texto)
                .foregroundStyle(Tema.texto)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var pasoListo: some View {
        let perfil = perfilNuevo()
        let plan = CreadorDePlan.plan(
            con: almacen.plantillas, objetivo: perfil.objetivo, dias: perfil.dias,
            lugar: perfil.lugar, nivel: perfil.nivel, cuidado: perfil.cuidado
        )
        return VStack(alignment: .leading, spacing: 24) {
            titulo("Tu punto de partida", "Doce semanas, revisadas cada domingo. Todo se puede cambiar.")
            VStack(alignment: .leading, spacing: 6) {
                Text(plan.nombre).font(.headline).foregroundStyle(Tema.texto)
                Text(plan.resumen).font(.subheadline).foregroundStyle(Tema.texto2)
            }
            .placa()
            VStack(spacing: 0) {
                meta("dumbbell.fill", "Fuerza", plural(perfil.metas.sesiones, "día por semana", "días por semana"))
                meta("figure.run", "Cardio", "\(perfil.metas.cardioMinutos) min por semana")
                meta("figure.walk", "Moverse", "\(perfil.metas.pasos.texto) pasos al día")
                meta("fork.knife", "Proteína", perfil.metas.proteina.map { "\($0) g al día" } ?? "En cada comida")
                meta("moon.fill", "Dormir", perfil.metas.sueno.horas)
                meta("brain.head.profile", "Mente", "\(perfil.metas.calma) min de calma", ultima: true)
            }
            .placa(relleno: 18)
        }
    }

    private func meta(_ simbolo: String, _ nombre: String, _ valor: String, ultima: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: simbolo).foregroundStyle(Tema.enlace).frame(width: 26)
                Text(nombre).foregroundStyle(Tema.texto2)
                Spacer(minLength: 12)
                Text(valor).fontWeight(.semibold).foregroundStyle(Tema.texto).multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 13)
            if !ultima { Separador() }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Resultado

    private func perfilNuevo() -> Perfil {
        let kilos = peso.map(unidad.aKg).flatMap { (25...350).contains($0) ? $0 : nil }
        return Perfil(
            objetivo: objetivo ?? .salud,
            porque: porque.trimmingCharacters(in: .whitespacesAndNewlines),
            dias: dias, lugar: lugar, nivel: nivel, pesoKg: kilos,
            cuidado: cuidado ?? false, inicio: .now, semanas: 12,
            metas: CreadorDePlan.metas(dias: dias, pesoKg: kilos),
            planB: PlanB(si: "el día se complica", entonces: "hago la versión corta")
        )
    }

    private func terminar() {
        almacen.empezar(con: perfilNuevo())
    }
}
