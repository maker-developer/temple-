import SwiftUI

/// Tu objetivo y tu semana. Al cambiarlos, el plan se rehace.
struct PerfilView: View {
    @Environment(Almacen.self) private var almacen
    @Environment(\.dismiss) private var cerrar
    @AppStorage("unidad") private var unidad = Unidad.delTelefono
    @State private var borrador: Perfil?
    @State private var borrando = false

    var body: some View {
        NavigationStack {
            Form {
                if let perfil = Binding($borrador) {
                    Section("Tu objetivo") {
                        Picker("Objetivo", selection: perfil.objetivo) {
                            ForEach(Objetivo.allCases) { Text($0.nombre).tag($0) }
                        }
                        TextField("Por qué lo haces", text: perfil.porque, axis: .vertical)
                    }
                    Section {
                        Picker("Dónde entrenas", selection: perfil.lugar) {
                            ForEach(Lugar.allCases) { Text($0.nombre).tag($0) }
                        }
                        Picker("Días de fuerza", selection: perfil.dias) {
                            ForEach(Array(perfil.wrappedValue.lugar.diasPosibles), id: \.self) { Text("\($0)").tag($0) }
                        }
                        Picker("Experiencia", selection: perfil.nivel) {
                            ForEach(Nivel.allCases) { Text($0.nombre).tag($0) }
                        }
                    } header: {
                        Text("Tu semana")
                    } footer: {
                        Text("Si cambias el objetivo o la semana, el plan se rehace al guardar.")
                    }
                }
                Section {
                    Picker("Peso en", selection: $unidad) {
                        ForEach(Unidad.allCases) { Text($0.rawValue).tag($0) }
                    }
                }
                Section {
                    Button("Empezar de cero", role: .destructive) { borrando = true }
                }
            }
            .navigationTitle("Objetivo y ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar", systemImage: "xmark") { cerrar() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar", systemImage: "checkmark", action: guardar)
                }
            }
            .confirmationDialog("¿Empezar de cero?", isPresented: $borrando, titleVisibility: .visible) {
                Button("Borrar todo", role: .destructive) {
                    cerrar()
                    almacen.empezarDeCero()
                }
            } message: {
                Text("Se borran tu perfil, tu plan y tu registro de este iPhone.")
            }
        }
        .onAppear { borrador = almacen.perfil }
        .onChange(of: borrador?.lugar) {
            guard let b = borrador else { return }
            borrador?.dias = min(b.dias, b.lugar.diasPosibles.upperBound)
        }
    }

    private func guardar() {
        guard var nuevo = borrador, let antes = almacen.perfil else { return }
        let cambiaPlan = nuevo.objetivo != antes.objetivo || nuevo.dias != antes.dias
            || nuevo.lugar != antes.lugar || nuevo.nivel != antes.nivel
        nuevo.metas.sesiones = nuevo.dias
        almacen.perfil = nuevo
        if cambiaPlan { almacen.rehacerPlan() }
        cerrar()
    }
}
