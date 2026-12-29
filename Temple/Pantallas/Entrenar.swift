import Charts
import SwiftUI

/// El plan de la semana y todo lo que lo sostiene.
struct EntrenarView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                Text(almacen.plan.resumen)
                    .font(.body)
                    .foregroundStyle(Tema.texto2)
                if let aviso = almacen.avisoPlan { AvisoPlan(texto: aviso) }
                semana
                VolumenView()
                recursos
            }
            .padding(.horizontal, Tema.margen)
            .padding(.top, 10)
            .padding(.bottom, 40)
        }
        .fondoTemple(alto: 380)
        .navigationTitle("Entrenar")
        .navigationSubtitle(almacen.plan.nombre)
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { BotonPerfil() }
    }

    private var semana: some View {
        let dias = almacen.semana(de: navegacion.hoy)
        return Seccion("Esta semana") {
            VStack(spacing: 0) {
                ForEach(Array(dias.enumerated()), id: \.element.id) { i, dia in
                    if dia.sesion.tipo == .descanso {
                        FilaDia(dia: dia, hecha: almacen.hecha(dia: i, navegacion.hoy) != nil)
                    } else {
                        NavigationLink { SesionView(sesion: dia.sesion) } label: { FilaDia(dia: dia, hecha: almacen.hecha(dia: i, navegacion.hoy) != nil) }
                            .buttonStyle(Pulsable())
                    }
                    if i < dias.count - 1 { Separador().padding(.leading, 72) }
                }
            }
            .padding(.vertical, 6)
            .placa(relleno: 0)
        }
    }

    private var recursos: some View {
        Seccion("Tu plan por dentro") {
            VStack(spacing: 0) {
                NavigationLink { BibliotecaView() } label: {
                    FilaEnlace(
                        titulo: "Biblioteca de ejercicios",
                        detalle: "\(almacen.ejercicios.count) ejercicios con técnica y alternativas",
                        simbolo: "books.vertical.fill"
                    )
                }
                Separador().padding(.leading, 44)
                NavigationLink { OrigenPlanView() } label: {
                    FilaEnlace(
                        titulo: "De dónde sale tu plan",
                        detalle: "De un archivo que puedes cambiar sin tocar la app",
                        simbolo: "doc.text.fill"
                    )
                }
            }
            .buttonStyle(Pulsable())
            .padding(.horizontal, 18)
            .padding(.vertical, 4)
            .placa(relleno: 0)
        }
    }
}

private struct FilaDia: View {
    let dia: Almacen.Dia
    let hecha: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 1) {
                Text(dia.fecha.formatted(.dateTime.weekday(.abbreviated).locale(.espanol)))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Tema.texto2)
                Text(dia.fecha.formatted(.dateTime.day()))
                    .font(.ancha(.headline))
                    .foregroundStyle(Tema.texto)
            }
            .frame(width: 40)

            Capsule().fill(dia.sesion.tipo.color).frame(width: 4, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(dia.sesion.nombre)
                    .font(.body.weight(dia.esHoy ? .bold : .medium))
                    .foregroundStyle(dia.sesion.tipo == .descanso ? Tema.texto2 : Tema.texto)
                if dia.sesion.tipo != .descanso {
                    Text(dia.sesion.resumen)
                        .font(.subheadline)
                        .foregroundStyle(Tema.texto2)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            estado
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background { if dia.esHoy { Tema.relieve } }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var estado: some View {
        if hecha {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Tema.oro)
                .accessibilityLabel("Hecho")
        } else if dia.esHoy {
            Text("Hoy")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Tema.fondo)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Tema.texto, in: .capsule)
        } else if dia.sesion.tipo != .descanso {
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Tema.texto2)
        }
    }
}

// MARK: - Series por músculo

struct VolumenView: View {
    @Environment(Almacen.self) private var almacen

    var body: some View {
        let volumen = almacen.plan.volumen(almacen.catalogo)
        Seccion("Series por músculo") {
            VStack(alignment: .leading, spacing: 16) {
                Chart {
                    ForEach(volumen, id: \.musculo) { fila in
                        BarMark(
                            x: .value("Series por semana", fila.series),
                            y: .value("Músculo", fila.musculo.nombre),
                            height: .fixed(13)
                        )
                        .clipShape(.rect(bottomTrailingRadius: 4, topTrailingRadius: 4))
                        .foregroundStyle(Tema.oro)
                        .annotation(position: .trailing, spacing: 7) {
                            Text(fila.series.texto())
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(Tema.texto)
                        }
                    }
                    RuleMark(x: .value("Referencia", 10))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        .foregroundStyle(Tema.texto2)
                        .annotation(position: .top, spacing: 6) {
                            Text("Referencia: 10")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Tema.texto2)
                        }
                }
                .chartXAxis(.hidden)
                .chartXScale(domain: 0...(max(12, volumen.map(\.series).max() ?? 0) + 2))
                .chartYAxis {
                    AxisMarks(preset: .aligned, position: .leading) { _ in
                        AxisValueLabel()
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto)
                    }
                }
                .frame(height: 330)

                Text("Es lo que suma tu plan cada semana. Un músculo cuenta 1 si es el principal del ejercicio y ½ si solo ayuda. Unas 10 series es la referencia para ganar músculo; con 4 ya se progresa.")
                    .font(.footnote)
                    .foregroundStyle(Tema.texto2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .placa()
        }
    }
}

// MARK: - Detalle de una sesión

struct SesionView: View {
    let sesion: Sesion
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let guia = sesion.guia {
                    Text(guia)
                        .font(.title3)
                        .foregroundStyle(Tema.texto)
                        .lineSpacing(3)
                }
                if sesion.tipo == .fuerza {
                    VStack(spacing: 0) {
                        ForEach(Array(sesion.lista.enumerated()), id: \.offset) { i, e in
                            if let ficha = almacen.catalogo[e.id] {
                                NavigationLink { FichaEjercicioView(ejercicio: ficha) } label: { fila(i, e) }
                                    .buttonStyle(Pulsable())
                            } else {
                                fila(i, e)
                            }
                            if i < sesion.lista.count - 1 { Separador().padding(.leading, 58) }
                        }
                    }
                    .padding(.vertical, 6)
                    .placa(relleno: 0)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Cómo leerlo").font(.headline).foregroundStyle(Tema.texto)
                        Text("**3 × 8-12** son 3 series de 8 a 12 repeticiones. **Deja 2** es parar cuando aún podrías hacer 2 más. Cuando llegues arriba del rango en todas las series, sube un poco el peso.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 4)
                }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.vertical, 12)
        }
        .fondoTemple(alto: 340)
        .navigationTitle(sesion.nombre)
        .navigationSubtitle(sesion.resumen)
        .navigationBarTitleDisplayMode(.large)
        .safeAreaBar(edge: .bottom) {
            if sesion.tipo != .descanso {
                Button(almacen.sesionActiva == nil ? "Empezar" : "Seguir con la sesión en curso") {
                    navegacion.empezar(sesion, .completa, en: almacen)
                }
                .buttonStyle(BotonPrincipal())
                .padding(.horizontal, Tema.margen)
                .padding(.bottom, 8)
            }
        }
    }

    private func fila(_ i: Int, _ e: EjercicioPlan) -> some View {
        HStack(spacing: 14) {
            Text("\(i + 1)")
                .font(.ancha(.headline))
                .foregroundStyle(e.principal == true ? Tema.enlace : Tema.texto2)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(almacen.nombre(e))
                    .font(.body.weight(.medium))
                    .foregroundStyle(Tema.texto)
                Text(e.detalle(porTiempo: almacen.porTiempo(e)))
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            if almacen.catalogo[e.id] != nil {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Tema.texto2)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension EjercicioPlan {
    /// «3 × 8-12 · deja 2 · descansa 2 min»
    func detalle(porTiempo: Bool) -> String {
        var partes = ["\(series) × \(reps)\(porTiempo ? " s" : "")"]
        if let reserva { partes.append("deja \(reserva)") }
        partes.append("descansa \(descanso.descansoCorto)")
        return partes.joined(separator: " · ")
    }
}

extension Int {
    /// Segundos en corto: «75 s», «2 min», «2:30 min».
    var descansoCorto: String {
        if self < 120 { return "\(self) s" }
        return self % 60 == 0 ? "\(self / 60) min" : String(format: "%d:%02d min", self / 60, self % 60)
    }
}

// MARK: - Biblioteca

struct BibliotecaView: View {
    @Environment(Almacen.self) private var almacen
    @State private var busqueda = ""
    @State private var musculo: Musculo?

    private var encontrados: [Ejercicio] {
        almacen.ejercicios
            .filter { musculo == nil || $0.principales.contains(musculo!) || $0.secundarios.contains(musculo!) }
            .filter { busqueda.isEmpty || $0.nombre.localizedStandardContains(busqueda) || $0.equipo.localizedStandardContains(busqueda) }
            .sorted { $0.nombre.localizedStandardCompare($1.nombre) == .orderedAscending }
    }

    var body: some View {
        List {
            ForEach(encontrados) { e in
                NavigationLink { FichaEjercicioView(ejercicio: e) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(e.nombre).font(.body.weight(.medium)).foregroundStyle(Tema.texto)
                        Text("\(e.principales.map(\.nombre).joined(separator: ", ")) · \(e.equipo)")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Tema.placa)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Tema.fondo)
        .overlay {
            if encontrados.isEmpty { ContentUnavailableView.search(text: busqueda) }
        }
        .navigationTitle("Ejercicios")
        .navigationSubtitle(musculo?.nombre ?? "Todos los músculos")
        .searchable(text: $busqueda, prompt: "Nombre o equipo")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("Músculo", systemImage: musculo == nil ? "line.3.horizontal.decrease" : "line.3.horizontal.decrease.circle.fill") {
                    Picker("Músculo", selection: $musculo) {
                        Text("Todos").tag(Musculo?.none)
                        ForEach(Musculo.allCases) { Text($0.nombre).tag(Musculo?.some($0)) }
                    }
                }
            }
        }
    }
}

struct FichaEjercicioView: View {
    let ejercicio: Ejercicio
    @Environment(Almacen.self) private var almacen
    @AppStorage("unidad") private var unidad = Unidad.delTelefono

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                VStack(alignment: .leading, spacing: 12) {
                    dato("Trabaja", ejercicio.principales.map(\.nombre))
                    if !ejercicio.secundarios.isEmpty { dato("Ayuda", ejercicio.secundarios.map(\.nombre)) }
                    dato("Equipo", [ejercicio.equipo])
                    if let ultima = almacen.ultimaSerie(ejercicio.id) {
                        dato("Última vez", [ultima.texto(unidad, porTiempo: ejercicio.porTiempo == true)])
                    }
                }
                Seccion("Cómo se hace") {
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(Array(ejercicio.claves.enumerated()), id: \.offset) { i, clave in
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Text("\(i + 1)")
                                    .font(.ancha(.headline))
                                    .foregroundStyle(Tema.enlace)
                                    .frame(width: 22)
                                Text(clave)
                                    .font(.body)
                                    .foregroundStyle(Tema.texto)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .placa()
                }
                let otras = ejercicio.alternativas.compactMap { almacen.catalogo[$0] }
                if !otras.isEmpty {
                    Seccion("Si la máquina está ocupada") {
                        VStack(spacing: 0) {
                            ForEach(Array(otras.enumerated()), id: \.element.id) { i, otra in
                                NavigationLink { FichaEjercicioView(ejercicio: otra) } label: {
                                    FilaEnlace(titulo: otra.nombre, detalle: otra.equipo, simbolo: otra.simbolo)
                                }
                                .buttonStyle(Pulsable())
                                if i < otras.count - 1 { Separador().padding(.leading, 44) }
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 4)
                        .placa(relleno: 0)
                    }
                }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.vertical, 12)
            .padding(.bottom, 24)
        }
        .fondoTemple(alto: 340)
        .navigationTitle(ejercicio.nombre)
        .navigationBarTitleDisplayMode(.large)
    }

    private func dato(_ nombre: String, _ valores: [String]) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(nombre)
                .foregroundStyle(Tema.texto2)
                .frame(width: 92, alignment: .leading)
            Text(valores.joined(separator: ", "))
                .fontWeight(.semibold)
                .foregroundStyle(Tema.texto)
        }
        .font(.body)
        .accessibilityElement(children: .combine)
    }
}

extension SerieHecha {
    /// «135 lb × 8» o «40 s»
    func texto(_ unidad: Unidad, porTiempo: Bool) -> String {
        let veces = porTiempo ? "\(reps) s" : (pesoKg == nil ? plural(reps, "repetición", "repeticiones") : "\(reps)")
        guard let pesoKg, pesoKg > 0 else { return porTiempo || self.pesoKg == nil ? veces : "\(reps) sin peso" }
        return "\(unidad.texto(kg: pesoKg)) × \(veces)"
    }
}
