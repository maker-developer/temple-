import Foundation

/// Por qué Temple pide lo que pide. Cada dato lleva su fuente.
struct Evidencia: Identifiable {
    enum Tema: String, CaseIterable, Identifiable {
        case entrenar = "Entrenar"
        case moverse = "Moverse"
        case comer = "Comer"
        case dormir = "Dormir"
        case mente = "Mente"
        case constancia = "Constancia"
        var id: Self { self }
    }

    let tema: Tema
    let titulo: String
    let texto: String
    let fuente: String
    let url: URL
    var id: String { titulo }

    private init(_ tema: Tema, _ titulo: String, _ texto: String, _ fuente: String, _ url: String) {
        self.tema = tema
        self.titulo = titulo
        self.texto = texto
        self.fuente = fuente
        self.url = URL(string: url)!
    }

    static func de(_ pilar: Pilar) -> [Evidencia] {
        let tema: Tema = switch pilar {
        case .comer: .comer
        case .moverse: .moverse
        case .dormir: .dormir
        case .mente: .mente
        }
        return todas.filter { $0.tema == tema }
    }

    static let todas: [Evidencia] = [
        Evidencia(.entrenar, "Hacerlo pesa más que hacerlo perfecto",
                  "La guía de 2026 reúne 137 revisiones y más de 30,000 personas. Lo que más cambia las cosas es entrenar cada músculo grande al menos dos veces por semana y mantenerlo.",
                  "ACSM, 2026", "https://acsm.org/resistance-training-guidelines-update-2026/"),
        Evidencia(.entrenar, "Unas 10 series por músculo a la semana",
                  "Es la referencia para ganar músculo. Para ganar fuerza pesan más las cargas altas, cerca del 80 % de tu máximo.",
                  "ACSM, 2026", "https://acsm.org/resistance-training-guidelines-update-2026/"),
        Evidencia(.entrenar, "Cerca del límite, sin llegar siempre",
                  "El músculo crece más cuanto más te acercas al fallo. La fuerza sube parecido aunque dejes varias repeticiones en reserva.",
                  "Robinson y col., 2024", "https://www.eurekalert.org/news-releases/1053119"),
        Evidencia(.entrenar, "Descansa más de un minuto",
                  "Hay una pequeña ventaja en descansar más de 60 segundos entre series. Pasados los 90 no se ven diferencias claras para el músculo.",
                  "Singer y col., 2024", "https://pubmed.ncbi.nlm.nih.gov/39205815/"),
        Evidencia(.entrenar, "Con poco tiempo también cuenta",
                  "Con cuatro series semanales por músculo ya se progresa. Por eso existe la versión corta.",
                  "Iversen y col., 2021", "https://pubmed.ncbi.nlm.nih.gov/34125411/"),
        Evidencia(.moverse, "De 150 a 300 minutos por semana",
                  "Es la recomendación de actividad moderada para adultos, más dos días de fuerza. Si es intensa, vale la mitad de tiempo.",
                  "OMS, 2020", "https://www.who.int/europe/publications/i/item/9789240014886"),
        Evidencia(.moverse, "7,000 pasos es una buena meta",
                  "Frente a 2,000 pasos al día, 7,000 se asocian con un 47 % menos de riesgo de morir. Son estudios de observación: muestran relación, no causa.",
                  "Ding y col., 2025", "https://pubmed.ncbi.nlm.nih.gov/40713949/"),
        Evidencia(.moverse, "El cardio no se come el músculo",
                  "Combinar cardio y pesas no frena el crecimiento ni la fuerza máxima. La fuerza explosiva mejora algo menos, sobre todo si haces los dos en la misma sesión.",
                  "Schumann y col., 2022", "https://pubmed.ncbi.nlm.nih.gov/34757594/"),
        Evidencia(.comer, "Proteína: 1.6 g por kilo al día",
                  "Con pesas, comer más que eso casi no añadió músculo en 49 estudios. No es un muro: algunas personas pueden aprovechar algo más.",
                  "Morton y col., 2018", "https://pubmed.ncbi.nlm.nih.gov/28698222/"),
        Evidencia(.comer, "Bajar despacio protege el músculo",
                  "Perder entre 0.5 y 1 % de tu peso por semana, con pesas y proteína, ayuda a conservarlo.",
                  "Helms y col., 2014", "https://pmc.ncbi.nlm.nih.gov/articles/PMC4033492"),
        Evidencia(.dormir, "Siete horas o más",
                  "Es la recomendación para adultos. Dormir menos de forma habitual se asocia con aumento de peso, diabetes, hipertensión y depresión.",
                  "AASM y SRS, 2015", "https://pubmed.ncbi.nlm.nih.gov/26194576/"),
        Evidencia(.dormir, "La hora importa tanto como las horas",
                  "En 60,977 personas, acostarse y levantarse a horas parecidas predijo mejor la mortalidad que la duración del sueño.",
                  "Windred y col., 2024", "https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10782501/"),
        Evidencia(.dormir, "Una noche mala se nota en el músculo",
                  "En un estudio pequeño, con 13 adultos, una noche sin dormir redujo un 18 % la fabricación de proteína muscular.",
                  "Lamon y col., 2021", "https://pubmed.ncbi.nlm.nih.gov/33400856/"),
        Evidencia(.mente, "Moverse también cuida el ánimo",
                  "En 218 estudios, caminar o trotar, el yoga y la fuerza aliviaron la depresión. No sustituye a un profesional.",
                  "Noetel y col., 2024", "https://pmc.ncbi.nlm.nih.gov/articles/PMC10870815/"),
        Evidencia(.mente, "Cómo te sientes es un buen dato",
                  "Tus propias respuestas reflejan la carga de entreno con más sensibilidad que muchas medidas objetivas. Por eso Temple pregunta en vez de darte una nota misteriosa.",
                  "Saw y col., 2016", "https://pmc.ncbi.nlm.nih.gov/articles/PMC4789708"),
        Evidencia(.constancia, "Vuelve a la siguiente",
                  "De 54 ideas probadas con 61,293 personas de gimnasio, la mejor fue premiar el regreso después de fallar un día.",
                  "Milkman y col., 2021", "https://www.hks.harvard.edu/publications/megastudies-improve-impact-applied-behavioural-science"),
        Evidencia(.constancia, "Un hábito tarda unos dos meses",
                  "La mediana está entre 59 y 66 días, pero va de 4 a 335 según la persona. Lo de los 21 días no se sostiene.",
                  "Singh y col., 2024", "https://pubmed.ncbi.nlm.nih.gov/39685110/"),
        Evidencia(.constancia, "Decide antes qué harás si se tuerce",
                  "Los planes del tipo «si pasa esto, entonces hago esto» aumentan la actividad física, con un efecto entre pequeño y medio.",
                  "Bélanger-Gravel y col., 2013", "https://www.mcmasteroptimalaging.org/full-article/he/meta-analytic-review-effect-implementation-intentions-physical-activity-25322"),
        Evidencia(.constancia, "Apuntarlo ayuda",
                  "De lo que hacen las apps, registrar lo que haces es lo que más claro funciona. El efecto es pequeño, pero suma cada semana.",
                  "Gu y col., 2026", "https://pubmed.ncbi.nlm.nih.gov/43056703"),
        Evidencia(.constancia, "Sin rachas que se rompen",
                  "Ver una racha rota quita ganas de seguir, sobre todo si te culpas. Temple cuenta por semanas y no te lo restriega.",
                  "Silverman y Barasch, 2023", "https://www.insead.edu/faculty-research/publications/journal-articles/or-track-how-broken-streaks-affect-consumer")
    ]
}
