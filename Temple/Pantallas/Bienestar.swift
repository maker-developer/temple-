import SwiftUI

/// Lo que sostiene el entreno: comer, moverse, dormir y la cabeza.
struct BienestarView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                Seccion("Tus bases esta semana") { semana }
                Seccion("Tus metas y su porqué") {
                    VStack(spacing: 0) {
                        ForEach(Pilar.allCases) { pilar in
                            NavigationLink { PilarView(pilar: pilar) } label: {
                                FilaEnlace(titulo: pilar.nombre, detalle: almacen.perfil?.metas.corta(pilar), simbolo: pilar.simbolo)
                            }
                            .buttonStyle(Pulsable())
                            if pilar != Pilar.allCases.last { Separador().padding(.leading, 44) }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 4)
                    .placa(relleno: 0)
                }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.top, 10)
            .padding(.bottom, 40)
        }
        .fondoTemple(alto: 380)
        .navigationTitle("Bienestar")
        .navigationSubtitle("Lo que sostiene tu entreno")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { BotonPerfil() }
    }

    private var semana: some View {
        let dias = almacen.semana(de: navegacion.hoy)
        return VStack(alignment: .leading, spacing: 6) {
            ForEach(Pilar.allCases) { pilar in
                HStack(spacing: 0) {
                    Text(pilar.nombre)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Tema.texto)
                        .frame(width: 84, alignment: .leading)
                    ForEach(dias) { dia in casilla(pilar, dia) }
                }
            }
            Text("Toca un día para marcarlo.")
                .font(.footnote)
                .foregroundStyle(Tema.texto2)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .placa(relleno: 18)
    }

    private func casilla(_ pilar: Pilar, _ dia: Almacen.Dia) -> some View {
        let hecha = almacen.bases(dia.fecha).contains(pilar)
        let futuro = dia.fecha > navegacion.hoy
        return Button { almacen.alternar(pilar, dia.fecha) } label: {
            ZStack {
                Circle().fill(hecha ? pilar.color : Tema.relieve)
                if hecha {
                    Image(systemName: "checkmark").foregroundStyle(.white)
                } else {
                    Text(dia.fecha.formatted(.dateTime.weekday(.narrow).locale(.espanol))).foregroundStyle(Tema.texto2)
                }
            }
            .font(.caption.weight(.bold))
            .frame(width: 30, height: 30)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(futuro)
        .opacity(futuro ? 0.4 : 1)
        .sensoryFeedback(.selection, trigger: hecha)
        .accessibilityLabel("\(pilar.nombre), \(dia.fecha.formatted(.dateTime.weekday(.wide).locale(.espanol)))")
        .accessibilityValue(hecha ? "Hecho" : "Sin marcar")
    }
}

/// Por qué importa un pilar, con sus fuentes.
struct PilarView: View {
    let pilar: Pilar
    @Environment(Almacen.self) private var almacen

    var body: some View {
        let datos = Evidencia.de(pilar)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ForEach(datos) { dato in
                    FichaEvidencia(dato: dato)
                    if dato.id != datos.last?.id { Separador() }
                }
            }
            .placa()
            .padding(.horizontal, Tema.margen)
            .padding(.vertical, 12)
        }
        .fondoTemple(alto: 340)
        .navigationTitle(pilar.nombre)
        .navigationSubtitle("Tu meta: \(almacen.perfil?.metas.corta(pilar) ?? "sin definir")")
        .navigationBarTitleDisplayMode(.large)
    }
}
