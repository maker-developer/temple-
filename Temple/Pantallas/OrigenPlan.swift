import SwiftUI
import UniformTypeIdentifiers

/// El plan es un archivo. Aquí se ve, se comparte y se cambia.
struct OrigenPlanView: View {
    @Environment(Almacen.self) private var almacen
    @State private var importando = false
    @State private var restaurando = false
    @State private var error: String?
    @State private var releido = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                Text("Tus sesiones y tus metas no están escritas en la app. Viven en archivos de tu iPhone, así que se pueden cambiar sin volver a instalar nada.")
                    .font(.title3)
                    .foregroundStyle(Tema.texto)
                    .lineSpacing(3)

                if let aviso = almacen.avisoPlan { AvisoPlan(texto: aviso) }

                Seccion("Tu plan ahora") {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("plan.json", systemImage: "doc.text.fill")
                            .font(.headline)
                            .foregroundStyle(Tema.texto)
                        Text("\(plural(almacen.plan.diasDeFuerza, "día", "días")) de fuerza y \(almacen.plan.minutosDeCardio) min de cardio por semana.")
                            .foregroundStyle(Tema.texto)
                        if let fecha = almacen.fechaPlan {
                            Text("Cambiado \(fecha.formatted(.relative(presentation: .named).locale(.espanol))).")
                                .font(.subheadline)
                                .foregroundStyle(Tema.texto2)
                        }
                        Text("Archivos › En mi iPhone › Temple")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                    .placa()
                }

                Seccion("Cambiarlo") {
                    VStack(spacing: 0) {
                        ShareLink(item: almacen.rutaDelPlan) {
                            FilaEnlace(titulo: "Compartir el plan", detalle: "Mándalo a tu Mac o pásaselo a Claude para que lo ajuste", simbolo: "square.and.arrow.up")
                        }
                        Separador().padding(.leading, 44)
                        Button { importando = true } label: {
                            FilaEnlace(titulo: "Traer un plan nuevo", detalle: "Se revisa antes de aceptarlo", simbolo: "square.and.arrow.down")
                        }
                        Separador().padding(.leading, 44)
                        Button {
                            almacen.releerPlan()
                            releido.toggle()
                        } label: {
                            FilaEnlace(titulo: "Volver a leer el archivo", detalle: "También se hace solo al abrir la app", simbolo: "arrow.clockwise")
                        }
                        Separador().padding(.leading, 44)
                        Button { restaurando = true } label: {
                            FilaEnlace(titulo: "Volver al plan recomendado", detalle: "Se rehace con tu objetivo y tus días", simbolo: "arrow.uturn.backward")
                        }
                    }
                    .buttonStyle(Pulsable())
                    .padding(.horizontal, 18)
                    .padding(.vertical, 4)
                    .placa(relleno: 0)
                }

                Seccion("Los otros archivos") {
                    VStack(alignment: .leading, spacing: 14) {
                        archivo("perfil.json", "Tu objetivo, tu porqué y tus metas.")
                        archivo("registro.json", "Todo lo que has hecho: sesiones, bases y revisiones.")
                    }
                    .placa()
                }
            }
            .padding(.horizontal, Tema.margen)
            .padding(.vertical, 12)
            .padding(.bottom, 24)
        }
        .fondoTemple(alto: 340)
        .navigationTitle("Tu plan es un archivo")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: releido)
        .fileImporter(isPresented: $importando, allowedContentTypes: [.json]) { resultado in
            do {
                try almacen.importarPlan(de: resultado.get())
            } catch {
                self.error = error.localizedDescription
            }
        }
        .alert("Ese plan no se puede usar", isPresented: .init(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("Entendido", role: .cancel) {}
        } message: {
            Text("\(error ?? "") Sigues con el plan que tenías.")
        }
        .confirmationDialog("¿Volver al plan recomendado?", isPresented: $restaurando, titleVisibility: .visible) {
            Button("Cambiar mi plan", role: .destructive) { almacen.rehacerPlan() }
        } message: {
            Text("Se pierde lo que hayas cambiado en plan.json. Tu registro no se toca.")
        }
    }

    private func archivo(_ nombre: String, _ que: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(nombre).font(.body.weight(.semibold)).foregroundStyle(Tema.texto)
            Text(que).font(.subheadline).foregroundStyle(Tema.texto2)
        }
        .accessibilityElement(children: .combine)
    }
}

/// El archivo del plan tiene un fallo. La app sigue con el anterior.
struct AvisoPlan: View {
    let texto: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Tema.bronce)
            VStack(alignment: .leading, spacing: 4) {
                Text("plan.json tiene un fallo")
                    .font(.headline)
                    .foregroundStyle(Tema.texto)
                Text("\(texto) Sigues con el último plan que funcionaba.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .placa(relleno: 18)
        .accessibilityElement(children: .combine)
    }
}
