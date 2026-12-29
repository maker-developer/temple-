import SwiftUI

/// Entrenar con el teléfono en el banco: letra grande, un botón y nada más.
struct SesionActivaView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion
    @State private var cerrando = false
    /// Última versión conocida, para que la pantalla no se vacíe al guardar.
    @State private var ultima: SesionActiva?

    var body: some View {
        NavigationStack {
            Group {
                if let activa = almacen.sesionActiva ?? ultima {
                    if activa.sesion.tipo == .fuerza {
                        FuerzaEnCurso(activa: activa) { cerrando = true }
                    } else {
                        CardioEnCurso(activa: activa) { cerrando = true }
                    }
                }
            }
            .background(Tema.fondo.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Minimizar", systemImage: "chevron.down") { navegacion.entrenando = false }
                }
                ToolbarItem(placement: .principal) {
                    if let activa = almacen.sesionActiva ?? ultima {
                        VStack(spacing: 0) {
                            Text(activa.sesion.nombre).font(.subheadline.weight(.semibold))
                            Text(activa.inicio, style: .timer)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(Tema.texto2)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Terminar") { cerrando = true }
                }
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $cerrando) {
            CierreView().presentationDetents([.medium, .large])
        }
        .onChange(of: almacen.sesionActiva, initial: true) { _, nueva in
            if let nueva { ultima = nueva }
        }
        // La pantalla no se apaga entre series.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

// MARK: - Fuerza

private struct FuerzaEnCurso: View {
    let activa: SesionActiva
    let alTerminar: () -> Void
    @Environment(Almacen.self) private var almacen

    var body: some View {
        let lista = activa.sesion.lista
        let i = min(activa.indice, max(0, lista.count - 1))
        VStack(spacing: 0) {
            BarraDeTemple(tramos: activa.avance, alto: 34)
                .padding(.horizontal, Tema.margen)
                .padding(.vertical, 14)
            if lista.indices.contains(i) {
                EjercicioEnCurso(activa: activa, i: i, alTerminar: alTerminar)
                    .id(i)
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.35), value: i)
    }
}

private struct EjercicioEnCurso: View {
    let activa: SesionActiva
    let i: Int
    let alTerminar: () -> Void

    @Environment(Almacen.self) private var almacen
    @AppStorage("unidad") private var unidad = Unidad.delTelefono
    /// En la unidad que ves, no en kilos.
    @State private var peso: Double = 0
    @State private var reps = 8

    private var e: EjercicioPlan { activa.sesion.lista[i] }
    private var hechas: [SerieHecha] { activa.hechas[i] }
    private var ficha: Ejercicio? { almacen.catalogo[e.id] }
    private var porTiempo: Bool { ficha?.porTiempo == true }
    private var conPeso: Bool { ficha?.equipo != "Peso corporal" }
    private var completo: Bool { hechas.count >= e.series }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                cabecera
                if completo {
                    Text("Listo. Puedes pasar al siguiente o añadir otra serie.")
                        .foregroundStyle(Tema.texto2)
                }
                HStack(spacing: 12) {
                    if conPeso {
                        Regulador(
                            titulo: "Peso", valor: peso.texto(), unidad: unidad.rawValue,
                            menos: { peso = max(0, peso - unidad.paso) }, mas: { peso += unidad.paso }
                        )
                    }
                    Regulador(
                        titulo: porTiempo ? "Tiempo" : "Repeticiones", valor: "\(reps)", unidad: porTiempo ? "s" : "",
                        menos: { reps = max(porTiempo ? 5 : 1, reps - (porTiempo ? 5 : 1)) },
                        mas: { reps += porTiempo ? 5 : 1 }
                    )
                }
                if !hechas.isEmpty { series }
                if let claves = ficha?.claves { tecnica(claves) }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .safeAreaBar(edge: .bottom) { panel }
        .onAppear(perform: preparar)
    }

    private var cabecera: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Ejercicio \(i + 1) de \(activa.sesion.lista.count)")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Tema.texto2)
                Spacer()
                salto("Ejercicio anterior", "chevron.left", a: i - 1)
                salto("Ejercicio siguiente", "chevron.right", a: i + 1)
            }
            Text(almacen.nombre(e))
                .font(.ancha(.title, .heavy))
                .foregroundStyle(Tema.texto)
                .fixedSize(horizontal: false, vertical: true)
            Text(objetivo)
                .font(.title3)
                .foregroundStyle(Tema.texto)
        }
    }

    private var objetivo: String {
        let serie = "Serie \(min(hechas.count + 1, max(e.series, hechas.count + 1))) de \(max(e.series, hechas.count))"
        let cuanto = porTiempo ? "\(e.reps) segundos" : "\(e.reps) repeticiones"
        let reserva = e.reserva.map { ", deja \($0)" } ?? ""
        return completo ? "\(plural(hechas.count, "serie hecha", "series hechas"))" : "\(serie) · \(cuanto)\(reserva)"
    }

    private func salto(_ nombre: String, _ simbolo: String, a destino: Int) -> some View {
        Button(nombre, systemImage: simbolo) { almacen.sesionActiva?.indice = destino }
            .labelStyle(.iconOnly)
            .font(.headline)
            .foregroundStyle(Tema.texto)
            .frame(width: 44, height: 40)
            .background(Tema.relieve, in: .capsule)
            .disabled(!activa.sesion.lista.indices.contains(destino))
            .opacity(activa.sesion.lista.indices.contains(destino) ? 1 : 0.35)
    }

    private var series: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(hechas.enumerated()), id: \.offset) { n, serie in
                HStack {
                    Text("Serie \(n + 1)").foregroundStyle(Tema.texto2)
                    Spacer()
                    Text(serie.texto(unidad, porTiempo: porTiempo))
                        .fontWeight(.semibold)
                        .foregroundStyle(Tema.texto)
                    if n == hechas.count - 1 {
                        Button("Quitar esta serie", systemImage: "arrow.uturn.backward") {
                            almacen.sesionActiva?.hechas[i].removeLast()
                            almacen.sesionActiva?.finDescanso = nil
                        }
                        .labelStyle(.iconOnly)
                        .foregroundStyle(Tema.enlace)
                        .frame(width: 40, height: 32)
                    } else {
                        Color.clear.frame(width: 40, height: 32)
                    }
                }
                .padding(.vertical, 6)
                if n < hechas.count - 1 { Separador() }
            }
        }
        .placa(relleno: 16)
    }

    private func tecnica(_ claves: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recuerda").font(.headline).foregroundStyle(Tema.texto)
            ForEach(claves, id: \.self) { clave in
                Text(clave).font(.subheadline).foregroundStyle(Tema.texto2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 4)
    }

    // MARK: Panel de abajo

    @ViewBuilder private var panel: some View {
        VStack(spacing: 10) {
            if let fin = activa.finDescanso {
                Descanso(fin: fin, total: activa.descanso)
            } else if activa.terminada {
                Button("Terminar sesión", action: alTerminar).buttonStyle(BotonPrincipal())
            } else {
                Button(porTiempo ? "Tiempo hecho" : "Serie hecha", action: apuntar)
                    .buttonStyle(BotonPrincipal())
            }
        }
        .padding(.horizontal, Tema.margen)
        .padding(.bottom, 8)
        .animation(.smooth(duration: 0.3), value: activa.finDescanso)
        .sensoryFeedback(.impact(weight: .heavy), trigger: activa.seriesHechas) { antes, ahora in ahora > antes }
    }

    // MARK: Lógica

    private func preparar() {
        let previa = hechas.last ?? almacen.ultimaSerie(e.id)
        peso = previa?.pesoKg.map { (unidad.desde(kg: $0) * 2).rounded() / 2 } ?? 0
        reps = previa?.reps ?? e.repsIniciales
    }

    private func apuntar() {
        guard var nueva = almacen.sesionActiva else { return }
        nueva.hechas[i].append(SerieHecha(ejercicio: e.id, pesoKg: conPeso ? unidad.aKg(peso) : nil, reps: reps))
        if nueva.terminada {
            nueva.finDescanso = nil
        } else {
            nueva.descanso = TimeInterval(e.descanso)
            nueva.finDescanso = e.descanso > 0 ? .now.addingTimeInterval(TimeInterval(e.descanso)) : nil
            // Ejercicio completo: durante el descanso ya ves el siguiente.
            if nueva.avance[i] >= 1, let siguiente = nueva.avance.indices.first(where: { $0 > i && nueva.avance[$0] < 1 })
                ?? nueva.avance.firstIndex(where: { $0 < 1 }) {
                nueva.indice = siguiente
            }
        }
        almacen.sesionActiva = nueva
    }
}

/// Un número grande con más y menos. Mantén pulsado para ir rápido.
private struct Regulador: View {
    let titulo: String
    let valor: String
    let unidad: String
    let menos: () -> Void
    let mas: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text(titulo)
                .font(.subheadline)
                .foregroundStyle(Tema.texto2)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(valor)
                    .font(.system(size: 46, weight: .heavy).width(.expanded))
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if !unidad.isEmpty {
                    Text(unidad).font(.headline).foregroundStyle(Tema.texto2)
                }
            }
            .foregroundStyle(Tema.texto)
            HStack(spacing: 10) {
                boton("minus", menos)
                boton("plus", mas)
            }
        }
        .frame(maxWidth: .infinity)
        .placa(relleno: 16)
        .animation(.snappy(duration: 0.18), value: valor)
        .sensoryFeedback(.selection, trigger: valor)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titulo)
        .accessibilityValue("\(valor) \(unidad)")
        .accessibilityAdjustableAction { direccion in
            switch direccion {
            case .increment: mas()
            case .decrement: menos()
            @unknown default: break
            }
        }
    }

    private func boton(_ simbolo: String, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: simbolo)
                .font(.title3.weight(.bold))
                .foregroundStyle(Tema.texto)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Tema.relieve, in: .rect(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(Pulsable())
        .buttonRepeatBehavior(.enabled)
    }
}

/// El descanso como acero que se enfría.
private struct Descanso: View {
    let fin: Date
    let total: TimeInterval
    @Environment(Almacen.self) private var almacen
    @State private var acabado = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { contexto in
            let queda = max(0, fin.timeIntervalSince(contexto.date))
            VStack(spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Descansa").font(.headline).foregroundStyle(Tema.texto)
                    Spacer()
                    Text(Duration.seconds(queda.rounded(.up)), format: .time(pattern: .minuteSecond))
                        .font(.system(size: 40, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(Tema.texto)
                        .contentTransition(.numericText(countsDown: true))
                }
                BarraDeTemple(tramos: [total > 0 ? queda / total : 0], alto: 18)
                HStack(spacing: 10) {
                    Button("+30 s") {
                        almacen.sesionActiva?.finDescanso = fin.addingTimeInterval(30)
                        almacen.sesionActiva?.descanso = total + 30
                    }
                    .buttonStyle(BotonSecundario())
                    Button("Seguir") { almacen.sesionActiva?.finDescanso = nil }
                        .buttonStyle(BotonPrincipal())
                }
            }
        }
        .placa(relleno: 18)
        .sensoryFeedback(.success, trigger: acabado)
        .task(id: fin) {
            let queda = fin.timeIntervalSinceNow
            if queda > 0 { try? await Task.sleep(for: .seconds(queda)) }
            guard !Task.isCancelled else { return }
            acabado.toggle()
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, almacen.sesionActiva?.finDescanso == fin else { return }
            almacen.sesionActiva?.finDescanso = nil
        }
    }
}

// MARK: - Cardio y movilidad

private struct CardioEnCurso: View {
    let activa: SesionActiva
    let alTerminar: () -> Void

    var body: some View {
        let meta = Double(max(1, activa.sesion.duracion)) * 60
        VStack(alignment: .leading, spacing: 0) {
            Spacer()
            TimelineView(.periodic(from: activa.inicio, by: 1)) { contexto in
                let van = max(0, contexto.date.timeIntervalSince(activa.inicio))
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(Duration.seconds(van.rounded(.down)), format: .time(pattern: van < 3600 ? .minuteSecond : .hourMinuteSecond))
                            .font(.system(size: 84, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(Tema.texto)
                        Text(van >= meta ? "Meta cumplida: \(activa.sesion.duracion) min" : "de \(activa.sesion.duracion) min")
                            .font(.title3)
                            .foregroundStyle(Tema.texto2)
                    }
                    BarraDeTemple(tramos: [min(1, van / meta)], alto: 44)
                }
            }
            if let guia = activa.sesion.guia {
                Text(guia)
                    .font(.title3)
                    .foregroundStyle(Tema.texto)
                    .lineSpacing(3)
                    .padding(.top, 34)
            }
            Spacer()
            Spacer()
            Button("Terminar", action: alTerminar).buttonStyle(BotonPrincipal())
        }
        .padding(.horizontal, Tema.margen)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Cierre

private struct CierreView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion
    @Environment(\.dismiss) private var cerrar
    @State private var esfuerzo = 6.0
    @State private var descartando = false

    var body: some View {
        let activa = almacen.sesionActiva
        let vacia = activa?.sesion.tipo == .fuerza && activa?.seriesHechas == 0
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(vacia ? "Aún no has apuntado series" : "¿Cómo de duro fue?")
                        .font(.ancha(.title2, .heavy))
                        .foregroundStyle(Tema.texto)
                    Text(vacia ? "Puedes seguir entrenando o descartar esta sesión." : resumen(activa))
                        .foregroundStyle(Tema.texto2)
                }
                if !vacia {
                    VStack(spacing: 12) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(Int(esfuerzo))")
                                .font(.system(size: 52, weight: .heavy).width(.expanded))
                                .contentTransition(.numericText())
                            Text("de 10").foregroundStyle(Tema.texto2)
                            Spacer()
                            Text(nombreEsfuerzo).font(.headline)
                        }
                        .foregroundStyle(Tema.texto)
                        Slider(value: $esfuerzo, in: 1...10, step: 1) { Text("Esfuerzo") }
                            .tint(Tema.oro)
                    }
                    .animation(.snappy(duration: 0.2), value: esfuerzo)
                    .sensoryFeedback(.selection, trigger: esfuerzo)
                }
                VStack(spacing: 10) {
                    if vacia {
                        Button("Seguir entrenando") { cerrar() }.buttonStyle(BotonPrincipal())
                    } else {
                        Button("Guardar sesión") { guardar(Int(esfuerzo)) }.buttonStyle(BotonPrincipal())
                    }
                    Button("Descartar", role: .destructive) { descartando = true }
                        .font(.headline)
                        .foregroundStyle(Tema.bronce)
                        .padding(.vertical, 12)
                }
            }
            .padding(24)
            .padding(.top, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .confirmationDialog("¿Descartar la sesión?", isPresented: $descartando, titleVisibility: .visible) {
            Button("Descartar", role: .destructive) {
                salir()
                almacen.sesionActiva = nil
            }
        } message: {
            Text("No quedará en tu registro.")
        }
    }

    private var nombreEsfuerzo: String {
        switch Int(esfuerzo) {
        case ...2: "Muy suave"
        case 3...4: "Suave"
        case 5...6: "Moderado"
        case 7...8: "Duro"
        case 9: "Muy duro"
        default: "Máximo"
        }
    }

    private func resumen(_ activa: SesionActiva?) -> String {
        guard let activa else { return "" }
        let minutos = max(1, Int(Date.now.timeIntervalSince(activa.inicio) / 60))
        guard activa.sesion.tipo == .fuerza else { return "\(minutos) min de \(activa.sesion.nombre.lowercased())." }
        return "\(activa.seriesHechas) de \(plural(activa.sesion.totalSeries, "serie", "series")) en \(minutos) min."
    }

    private func guardar(_ esfuerzo: Int) {
        salir()
        almacen.terminarSesion(esfuerzo: esfuerzo, ahora: .now)
    }

    private func salir() {
        cerrar()
        navegacion.entrenando = false
    }
}

// MARK: - Mini sesión sobre la barra de pestañas

struct MiniSesion: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        if let activa = almacen.sesionActiva {
            Button { navegacion.entrenando = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: activa.sesion.tipo.simbolo)
                        .foregroundStyle(Tema.enlace)
                    Text(activa.sesion.nombre)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(activa.inicio, style: .timer)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(Tema.texto2)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 74, alignment: .trailing)
                    Image(systemName: "chevron.up")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Tema.texto2)
                }
                .padding(.horizontal, 18)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Volver a la sesión \(activa.sesion.nombre)")
        }
    }
}
