#pragma once // Başlık dosyasının birden fazla kez dahil edilmesini engeller

#import <SwiftUI/SwiftUI.h> // UIHostingController / SwiftUI UIViewRepresentable uyumluluğu için
#import <UIKit/UIKit.h>     // UIViewController ve dokunmatik olaylar için
 
NS_ASSUME_NONNULL_BEGIN // Nullability uyarılarını düzenli tutar

@interface ImGuiHostViewController : UIViewController // Metal + Dear ImGui'yi yöneten controller
@property (nonatomic, copy, nullable) void (^onCloseRequested)(void); // Menüden kapatma istendiğinde tetiklenen callback
@end

struct ImGuiMetalView: UIViewControllerRepresentable { // SwiftUI içinde ImGuiHostViewController açan yapı
    @Binding var isOpen: Bool // ContentView ile açık/kapalı senkronizasyonu

    func makeUIViewController(context: Context) -> ImGuiHostViewController { // Controller oluşturur
        let controller = ImGuiHostViewController() // Yeni ImGui controller örneği
        controller.onCloseRequested = { // Kapatma tetiklenirse çalışır
            DispatchQueue.main.async { // Ana iş parçacığında durumu günceller
                self.isOpen = false // Start ekranına geri döner
            }
        }
        return controller // Controller'ı döndürür
    }

    func updateUIViewController(_ uiViewController: ImGuiHostViewController, context: Context) { // Güncelleme kancası
        // Şu an ek güncelleme gerekmiyor
    }
}

NS_ASSUME_NONNULL_END
