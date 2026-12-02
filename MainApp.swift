import SwiftUI // SwiftUI arayüz çerçevesi

@main // Uygulamanın başlangıç noktası
struct ImGuiStartAppApp: App { // Ana uygulama yapısı
    var body: some Scene { // Uygulama sahnesi
        WindowGroup { // Ana pencere
            ContentView() // İlk açılan ekran
                .preferredColorScheme(.dark) // Koyu tema sabitler
        }
    }
}
