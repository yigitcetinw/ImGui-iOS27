import SwiftUI // SwiftUI bileşenleri (Button, ZStack, Color vb.)

struct ContentView: View { // Ana görünüm
    @State private var isImGuiOpen = false // Start butonuna basılınca ImGui menüsünü açan durum

    var body: some View { // Ekran yerleşimi
        ZStack { // Katmanları üst üste koyar
            Color(red: 0.05, green: 0.05, blue: 0.07) // Koyu arka plan rengi
                .ignoresSafeArea() // Tüm ekranı kaplar

            if isImGuiOpen { // Start'a basıldıysa orijinal ImGui görünümünü gösterir
                ImGuiMetalView(isOpen: $isImGuiOpen) // Metal + ImGui köprü görünümü
                    .ignoresSafeArea() // Tam ekran çizim için güvenli alanları yok sayar
            } else { // Başlangıçta ekranda sadece ortada Start butonu görünür
                Button(action: { // Start butonuna basıldığında çalışır
                    withAnimation(.easeInOut(duration: 0.15)) { // Yumuşak geçiş
                        isImGuiOpen = true // ImGui menüsünü açar
                    }
                }) {
                    Text("Start") // Buton metni
                        .font(.system(size: 20, weight: .bold)) // Kalın ve okunaklı yazı tipi
                        .foregroundColor(.white) // Beyaz yazı rengi
                        .padding(.horizontal, 40) // Yatay iç boşluk
                        .padding(.vertical, 16) // Dikey iç boşluk
                        .background(Color.red) // Belirgin buton arka planı
                        .cornerRadius(12) // Köşe yuvarlatma
                }
            }
        }
    }
}
