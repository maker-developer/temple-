import SwiftUI

// MARK: - Superficies

extension View {
    /// Superficie donde se agrupa contenido relacionado.
    func placa(relleno: CGFloat = 20) -> some View {
        padding(relleno)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Tema.placa, in: .rect(cornerRadius: Tema.radio, style: .continuous))
    }

    /// Fondo común de las pantallas, con la plancha de acero arriba.
    func fondoTemple(alto: CGFloat = 520) -> some View {
        background(alignment: .top) {
            ZStack(alignment: .top) {
                Tema.fondo.ignoresSafeArea()
                FondoAcero(alto: alto)
            }
        }
    }
}

/// Una sección con su título, sin adornos.
struct Seccion<Contenido: View, Extra: View>: View {
    let titulo: String
    @ViewBuilder var extra: Extra
    @ViewBuilder var contenido: Contenido

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(titulo)
                    .font(.ancha(.title3))
                    .foregroundStyle(Tema.texto)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 12)
                extra
            }
            contenido
        }
    }
}

extension Seccion where Extra == EmptyView {
    init(_ titulo: String, @ViewBuilder contenido: () -> Contenido) {
        self.init(titulo: titulo, extra: { EmptyView() }, contenido: contenido)
    }
}

// MARK: - Botones

/// Se hunde un poco al tocar.
struct Pulsable: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

/// La acción principal de cada pantalla. Solo hay una.
struct BotonPrincipal: ButtonStyle {
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.ancha(.headline))
            .foregroundStyle(activo ? Tema.sobreAccion : Tema.texto2)
            .padding(.horizontal, 20)
            .padding(.vertical, 17)
            .frame(maxWidth: .infinity)
            .background(activo ? AnyShapeStyle(Tema.accion.gradient) : AnyShapeStyle(Tema.relieve), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

struct BotonSecundario: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Tema.texto)
            .padding(.horizontal, 20)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .background(Tema.relieve, in: .capsule)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

// MARK: - Piezas

/// Una fila que lleva a otra pantalla.
struct FilaEnlace: View {
    let titulo: String
    var detalle: String?
    let simbolo: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: simbolo)
                .font(.body.weight(.semibold))
                .foregroundStyle(Tema.enlace)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo).font(.body.weight(.medium)).foregroundStyle(Tema.texto)
                if let detalle {
                    Text(detalle).font(.subheadline).foregroundStyle(Tema.texto2)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Tema.texto2)
        }
        .padding(.vertical, 14)
        .contentShape(.rect)
    }
}

/// Escala de 1 a 5, de mal a bien.
struct Escala: View {
    let titulo: String
    let extremos: (String, String)
    @Binding var valor: Int?

    var body: some View {
        HStack(spacing: 4) {
            Text(titulo)
                .font(.body.weight(.medium))
                .foregroundStyle(Tema.texto)
            Spacer(minLength: 8)
            ForEach(1...5, id: \.self) { n in
                Button {
                    valor = n
                } label: {
                    Circle()
                        .fill((valor ?? 0) >= n ? Tema.oro : Tema.relieve)
                        .strokeBorder((valor ?? 0) >= n ? .clear : Tema.linea, lineWidth: 1)
                        .frame(width: 24, height: 24)
                        .frame(width: 40, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.snappy(duration: 0.2), value: valor)
        .sensoryFeedback(.selection, trigger: valor)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titulo)
        .accessibilityValue(valor.map { "\($0) de 5" } ?? "Sin responder")
        .accessibilityHint("De \(extremos.0) a \(extremos.1)")
        .accessibilityAdjustableAction { direccion in
            switch direccion {
            case .increment: valor = min(5, (valor ?? 0) + 1)
            case .decrement: valor = max(1, (valor ?? 2) - 1)
            @unknown default: break
            }
        }
    }
}

/// Lo que se ve en un gráfico cuando todavía no hay nada.
struct Vacio: View {
    let texto: String

    var body: some View {
        Text(texto)
            .font(.subheadline)
            .foregroundStyle(Tema.texto2)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
    }
}

/// Un dato con su porqué y su fuente.
struct FichaEvidencia: View {
    let dato: Evidencia

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(dato.titulo)
                .font(.headline)
                .foregroundStyle(Tema.texto)
            Text(dato.texto)
                .font(.subheadline)
                .foregroundStyle(Tema.texto2)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: dato.url) {
                Label(dato.fuente, systemImage: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .labelStyle(FuenteEstilo())
            }
            .foregroundStyle(Tema.enlace)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FuenteEstilo: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon.imageScale(.small)
        }
    }
}

struct Separador: View {
    var body: some View {
        Rectangle().fill(Tema.linea).frame(height: 1)
    }
}

// MARK: - Textos

extension Int {
    /// Con separador de miles de tu región.
    var texto: String { formatted(.number.locale(.espanol)) }
}

extension Double {
    /// Horas en claro: «7 h 30 min».
    var horas: String {
        let minutos = Int((self * 60).rounded())
        return minutos % 60 == 0 ? "\(minutos / 60) h" : "\(minutos / 60) h \(minutos % 60) min"
    }

    func texto(_ decimales: Int = 1) -> String {
        formatted(.number.precision(.fractionLength(0...decimales)).locale(.espanol))
    }
}

func plural(_ n: Int, _ uno: String, _ varios: String) -> String {
    "\(n.texto) \(n == 1 ? uno : varios)"
}

extension Sesion {
    /// «6 ejercicios · 19 series · 55 min»
    var resumen: String {
        switch tipo {
        case .fuerza:
            "\(plural(lista.count, "ejercicio", "ejercicios")) · \(plural(totalSeries, "serie", "series")) · \(duracion) min"
        case .cardio, .movilidad:
            "\(duracion) min"
        case .descanso:
            "Día libre"
        }
    }
}
