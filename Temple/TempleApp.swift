import SwiftUI

@main
struct TempleApp: App {
    @State private var almacen: Almacen
    @State private var navegacion: Navegacion
    @Environment(\.scenePhase) private var fase

    init() {
        _almacen = State(initialValue: Almacen())
        _navegacion = State(initialValue: Navegacion())
        Self.titulosAnchos()
    }

    var body: some Scene {
        WindowGroup {
            Raiz()
                .environment(almacen)
                .environment(navegacion)
                .environment(\.locale, .espanol)
                .environment(\.calendar, Calendario.actual)
                .tint(Tema.enlace)
        }
        .onChange(of: fase) { _, nueva in
            guard nueva == .active else { return }
            navegacion.actualizarHoy()
            // Por si el plan cambió desde fuera mientras la app estaba cerrada.
            almacen.releerPlan()
        }
    }

    private static func titulosAnchos() {
        let barra = UINavigationBar.appearance()
        let grande = UIFont.systemFont(ofSize: 34, weight: .heavy, width: .expanded)
        let normal = UIFont.systemFont(ofSize: 17, weight: .bold, width: .expanded)
        barra.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: grande)]
        barra.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: normal)]
    }
}

enum Pestana: String {
    case hoy, bienestar, progreso, entrenar
}

/// Dónde estás dentro de la app.
@MainActor @Observable
final class Navegacion {
    var pestana: Pestana = .hoy
    /// La sesión en curso ocupa toda la pantalla.
    var entrenando = false
    var perfil = false
    private(set) var hoy: Date = .now

    init() {
        actualizarHoy()
    }

    func actualizarHoy() {
        hoy = .now
    }

    /// Empieza una sesión o vuelve a la que ya está en marcha.
    func empezar(_ sesion: Sesion, _ variante: Variante, en almacen: Almacen) {
        if almacen.sesionActiva == nil {
            almacen.sesionActiva = SesionActiva(sesion: variante.aplicar(a: sesion), variante: variante)
        }
        entrenando = true
    }
}

struct Raiz: View {
    @Environment(Almacen.self) private var almacen
    @Environment(Navegacion.self) private var navegacion

    var body: some View {
        @Bindable var navegacion = navegacion
        ZStack {
            if almacen.perfil == nil {
                BienvenidaView().transition(.opacity)
            } else {
                TabView(selection: $navegacion.pestana) {
                    Tab("Hoy", systemImage: "sun.max.fill", value: Pestana.hoy) {
                        NavigationStack { HoyView() }
                    }
                    Tab("Bienestar", systemImage: "heart.fill", value: Pestana.bienestar) {
                        NavigationStack { BienestarView() }
                    }
                    Tab("Progreso", systemImage: "chart.line.uptrend.xyaxis", value: Pestana.progreso) {
                        NavigationStack { ProgresoView() }
                    }
                    Tab("Entrenar", systemImage: "dumbbell.fill", value: Pestana.entrenar, role: .prominent) {
                        NavigationStack { EntrenarView() }
                    }
                }
                .tabBarMinimizeBehavior(.onScrollDown)
                .tabViewBottomAccessory(isEnabled: almacen.sesionActiva != nil) { MiniSesion() }
                .fullScreenCover(isPresented: $navegacion.entrenando) { SesionActivaView() }
                .sheet(isPresented: $navegacion.perfil) { PerfilView() }
                .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.5), value: almacen.perfil == nil)
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            navegacion.actualizarHoy()
        }
    }
}

/// Acceso a tu perfil desde las pantallas principales.
struct BotonPerfil: ToolbarContent {
    @Environment(Navegacion.self) private var navegacion

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Objetivo y ajustes", systemImage: "person.fill") { navegacion.perfil = true }
        }
    }
}
