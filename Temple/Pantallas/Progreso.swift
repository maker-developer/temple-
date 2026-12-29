import SwiftUI

/// Tu objetivo, las semanas del programa y lo que llevas hecho.
struct ProgresoView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        let sesiones = almacen.registro.sesiones.sorted { $0.fecha > $1.fecha }
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                if let perfil = almacen.perfil { objetivo(perfil) }
                Seccion("Lo que has hecho") {
                    VStack(alignment: .leading, spacing: 0) {
                        if sesiones.isEmpty {
                            Vacio(texto: "Cuando termines tu primera sesión, aparecerá aquí.")
                        }
                        ForEach(sesiones.prefix(20)) { sesion in
                            fila(sesion)
                            if sesion.id != sesiones.prefix(20).last?.id { Separador() }
                        }
                    }
                    .placa(relleno: 18)
                }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.top, 10)
            .padding(.bottom, 40)
        }
        .fondoTemple(alto: 420)
        .navigationTitle("Progreso")
        .navigationSubtitle("Semana \(almacen.semanaDelPrograma(navegacion.hoy)) de \(almacen.perfil?.semanas ?? 12)")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { BotonPerfil() }
    }

    private func objetivo(_ perfil: Perfil) -> some View {
        let primera = Calendario.lunes(de: perfil.inicio)
        let meta = Double(max(1, almacen.plan.diasDeFuerza))
        let tramos = (0..<perfil.semanas).map { i in
            min(1, Double(almacen.fuerzaEstaSemana(Calendario.sumar(i * 7, a: primera))) / meta)
        }
        return VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text(perfil.objetivo.nombre)
                    .font(.ancha(.largeTitle, .heavy))
                    .foregroundStyle(Tema.texto)
                if !perfil.porque.isEmpty {
                    Text("«\(perfil.porque)»").font(.title3).foregroundStyle(Tema.texto2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            BarraDeTemple(tramos: tramos)
            Text("Cada tramo es una semana. Se templa con tus días de fuerza.")
                .font(.footnote)
                .foregroundStyle(Tema.texto2)
        }
    }

    private func fila(_ s: SesionHecha) -> some View {
        HStack(spacing: 14) {
            Image(systemName: s.tipo.simbolo)
                .foregroundStyle(s.tipo.color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.nombre).font(.body.weight(.medium)).foregroundStyle(Tema.texto)
                Text("\(s.fecha.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(.espanol))) · \(s.minutos) min")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 8)
            if let esfuerzo = s.esfuerzo {
                Text("\(esfuerzo)/10").font(.ancha(.headline)).foregroundStyle(Tema.texto)
            }
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
