import SwiftUI

/// Azar con semilla: las rayas del acero salen siempre iguales.
struct Azar {
    private var estado: UInt64

    init(semilla: UInt64) { estado = (semilla &* 0x9E37_79B9_7F4A_7C15) | 1 }

    mutating func valor() -> Double {
        estado ^= estado << 13
        estado ^= estado >> 7
        estado ^= estado << 17
        return Double(estado % 10_000) / 10_000
    }
}

/// Rayas finas de acero cepillado.
struct Cepillado: View {
    var fuerza: Double = 1
    @Environment(\.colorScheme) private var modo

    var body: some View {
        Canvas { contexto, tamano in
            var azar = Azar(semilla: 11)
            let tope = (modo == .dark ? 0.06 : 0.10) * fuerza
            var y: CGFloat = 0
            while y < tamano.height {
                let ancho = tamano.width * (0.25 + 0.9 * azar.valor())
                let x = tamano.width * (azar.valor() * 1.1 - 0.3)
                let tinta: Color = azar.valor() > 0.45 ? .white : .black
                contexto.fill(
                    Path(CGRect(x: x, y: y, width: ancho, height: 0.6)),
                    with: .color(tinta.opacity(azar.valor() * tope))
                )
                y += 0.9
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// La plancha de acero que corona las pantallas principales.
struct FondoAcero: View {
    var alto: CGFloat = 520

    var body: some View {
        LinearGradient(
            colors: [Color(claro: 0xC6CCD5, oscuro: 0x2D333C), Tema.fondo],
            startPoint: .top, endPoint: .bottom
        )
        .overlay {
            Cepillado(fuerza: 1.3)
                .mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom))
        }
        .frame(height: alto)
        .ignoresSafeArea(edges: .top)
    }
}

/// Barra de acero que se templa por tramos. Es la firma de Temple:
/// días de la semana, ejercicios de una sesión o pasos de la bienvenida.
struct BarraDeTemple: View {
    /// Cuánto se ha templado cada tramo, de 0 a 1.
    var tramos: [Double]
    var alto: CGFloat = 54
    /// Tramos con una marca grabada: ahí toca entrenar.
    var grabados: Set<Int> = []

    @Environment(\.colorScheme) private var modo
    @Environment(\.accessibilityReduceMotion) private var sinMovimiento

    private var forma: RoundedRectangle { RoundedRectangle(cornerRadius: alto * 0.3, style: .continuous) }

    var body: some View {
        GeometryReader { geo in
            let ancho = geo.size.width / CGFloat(max(1, tramos.count))
            ZStack(alignment: .leading) {
                LinearGradient(colors: [Tema.aceroClaro, Tema.aceroOscuro], startPoint: .top, endPoint: .bottom)
                Cepillado(fuerza: 2.4)
                marcas(ancho: ancho)
                calor.mask(alignment: .leading) { mascara(ancho: ancho) }
                muescas(ancho: ancho)
                brillo
            }
            .clipShape(forma)
            .overlay { forma.strokeBorder(.white.opacity(modo == .dark ? 0.10 : 0.45), lineWidth: 0.75) }
            // El calor se nota debajo de la barra.
            .background(alignment: .leading) {
                LinearGradient(gradient: Tema.temple, startPoint: .leading, endPoint: .trailing)
                    .mask(alignment: .leading) { mascara(ancho: ancho) }
                    .blur(radius: alto * 0.32)
                    .opacity(modo == .dark ? 0.55 : 0.40)
                    .offset(y: alto * 0.16)
            }
        }
        .frame(height: alto)
        .animation(sinMovimiento ? nil : .smooth(duration: 0.9), value: tramos)
        .accessibilityHidden(true)
    }

    private var calor: some View {
        LinearGradient(gradient: Tema.temple, startPoint: .leading, endPoint: .trailing)
            .overlay { Cepillado(fuerza: 2.2) }
    }

    /// Luz arriba y sombra abajo: la barra tiene cuerpo.
    private var brillo: some View {
        LinearGradient(
            stops: [
                .init(color: .white.opacity(0.34), location: 0),
                .init(color: .white.opacity(0.06), location: 0.30),
                .init(color: .clear, location: 0.55),
                .init(color: .black.opacity(0.26), location: 1)
            ],
            startPoint: .top, endPoint: .bottom
        )
    }

    private func mascara(ancho: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(tramos.indices, id: \.self) { i in
                Rectangle()
                    .scaleEffect(x: tramos[i], anchor: .leading)
                    .frame(width: ancho)
            }
        }
    }

    private func muescas(ancho: CGFloat) -> some View {
        ForEach(Array(tramos.indices.dropFirst()), id: \.self) { i in
            HStack(spacing: 0) {
                Rectangle().fill(.black.opacity(modo == .dark ? 0.55 : 0.30)).frame(width: 1.25)
                Rectangle().fill(.white.opacity(modo == .dark ? 0.12 : 0.45)).frame(width: 0.75)
            }
            .offset(x: ancho * CGFloat(i) - 1)
        }
    }

    private func marcas(ancho: CGFloat) -> some View {
        ForEach(grabados.sorted(), id: \.self) { i in
            let lado = alto * 0.16
            Circle()
                .fill(.black.opacity(modo == .dark ? 0.45 : 0.28))
                .frame(width: lado, height: lado)
                .background {
                    Circle().fill(.white.opacity(modo == .dark ? 0.16 : 0.6)).offset(y: 1)
                }
                .offset(x: ancho * (CGFloat(i) + 0.5) - lado / 2)
        }
    }
}

/// Una de las cuatro bases del día: se toca y se templa.
struct Moneda: View {
    let pilar: Pilar
    let meta: String
    let hecha: Bool
    let alTocar: () -> Void

    @Environment(\.colorScheme) private var modo

    var body: some View {
        Button(action: alTocar) {
            VStack(spacing: 9) {
                ZStack {
                    Circle().fill(
                        LinearGradient(colors: [Tema.aceroClaro, Tema.aceroOscuro], startPoint: .top, endPoint: .bottom)
                    )
                    Cepillado(fuerza: 2).clipShape(.circle)
                    Circle().fill(pilar.color).opacity(hecha ? 1 : 0)
                    Circle().fill(
                        LinearGradient(colors: [.white.opacity(0.28), .clear, .black.opacity(0.18)], startPoint: .top, endPoint: .bottom)
                    )
                    Image(systemName: hecha ? "checkmark" : pilar.simbolo)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(hecha ? .white : Tema.texto)
                        .contentTransition(.symbolEffect(.replace))
                }
                .frame(width: 62, height: 62)
                .overlay { Circle().strokeBorder(.white.opacity(modo == .dark ? 0.10 : 0.5), lineWidth: 0.75) }
                .shadow(color: hecha ? pilar.color.opacity(0.45) : .clear, radius: 12, y: 5)

                VStack(spacing: 2) {
                    Text(pilar.nombre)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Tema.texto)
                    Text(meta)
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(Pulsable())
        .animation(.snappy(duration: 0.3), value: hecha)
        .sensoryFeedback(.impact(weight: .medium), trigger: hecha) { _, ahora in ahora }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pilar.nombre)
        .accessibilityValue(hecha ? "Hecho" : "Meta: \(meta)")
        .accessibilityAddTraits(hecha ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, alTocar)
    }
}
