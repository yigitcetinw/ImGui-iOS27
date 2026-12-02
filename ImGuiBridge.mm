#import "ImGuiBridge.h"         // Kendi başlık dosyamız
#import <Metal/Metal.h>           // Metal GPU komutları ve cihaz erişimi
#import <MetalKit/MetalKit.h>     // MTKView ve MTKViewDelegate

#include "imgui.h"                // Orijinal Dear ImGui çekirdek başlığı
#include "backends/imgui_impl_metal.h" // Orijinal Dear ImGui Metal backend başlığı

@interface ImGuiHostViewController () <MTKViewDelegate> // MTKView çizim delegesini uygular
@property (nonatomic, strong) MTKView *mtkView; // Metal çizim yüzeyi
@property (nonatomic, strong) id<MTLDevice> device; // GPU cihaz nesnesi
@property (nonatomic, strong) id<MTLCommandQueue> commandQueue; // GPU komut kuyruğu
@property (nonatomic, assign) BOOL imguiInitialized; // ImGui'nin bir kez başlatıldığını takip eder
@property (nonatomic, assign) CFTimeInterval lastTime; // Delta time hesabı için son zaman damgası
@property (nonatomic, assign) BOOL showDemoWindow; // Orijinal ImGui Demo penceresi bayrağı
@property (nonatomic, assign) BOOL featureToggle; // Örnek kontrol anahtarı
@property (nonatomic, assign) float sliderValue; // Örnek kaydırıcı değeri
@end

@implementation ImGuiHostViewController

- (void)viewDidLoad { // Controller ekrana yüklendiğinde çalışır
    [super viewDidLoad]; // Üst sınıf başlatması

    self.device = MTLCreateSystemDefaultDevice(); // Cihazın varsayılan Metal GPU'sunu alır
    self.commandQueue = [self.device newCommandQueue]; // Komut kuyruğu oluşturur

    self.mtkView = [[MTKView alloc] initWithFrame:self.view.bounds device:self.device]; // Tam ekran MTKView oluşturur
    self.mtkView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight; // Ekran boyutuna uyum sağlar
    self.mtkView.delegate = self; // Çizim döngüsünü bu sınıfa bağlar
    self.mtkView.clearColor = MTLClearColorMake(0.05, 0.05, 0.07, 1.0); // Arka plan temizleme rengi
    self.mtkView.colorPixelFormat = MTLPixelFormatBGRA8Unorm; // Standart 8-bit renk formatı
    self.mtkView.preferredFramesPerSecond = 60; // 60 FPS çizim hedefi

    [self.view addSubview:self.mtkView]; // MTKView'i ana görünüme ekler

    self.featureToggle = YES; // Varsayılan örnek anahtar durumu
    self.sliderValue = 0.5f; // Varsayılan örnek kaydırıcı değeri
    self.showDemoWindow = NO; // Demo penceresi başlangıçta kapalı
    self.lastTime = CACurrentMediaTime(); // İlk zaman damgasını kaydeder

    [self setupImGui]; // Orijinal Dear ImGui'yi başlatır
}

- (void)setupImGui { // Dear ImGui bağlamı ve Metal backend kurulumu
    if (self.imguiInitialized) return; // Zaten kurulduysa tekrar çalışmaz

    IMGUI_CHECKVERSION(); // Derlenen ImGui başlık/kütüphane sürümünü doğrular
    ImGui::CreateContext(); // Yeni ImGui bağlamı (context) oluşturur

    ImGuiIO &io = ImGui::GetIO(); // Giriş/çıkış ve ekran ayarları referansı
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableKeyboard; // Klavye navigasyon bayrağı
    io.ConfigFlags |= ImGuiConfigFlags_NavEnableGamepad; // Gamepad navigasyon bayrağı

    ImGui::StyleColorsDark(); // Orijinal koyu ImGui teması
    ImGuiStyle &style = ImGui::GetStyle(); // Stil ayarları referansı
    style.ScaleAllSizes(1.4f); // Mobil dokunmatik ekranlarda buton/kontrolleri daha rahat basılabilir yapar

    ImGui_ImplMetal_Init(self.device); // ImGui Metal backend'ini GPU cihazıyla başlatır
    self.imguiInitialized = YES; // Kurulum tamamlandı
}

- (void)dealloc { // Controller bellekten silinirken çalışır
    if (self.imguiInitialized) { // ImGui başlatıldıysa kaynakları temizler
        ImGui_ImplMetal_Shutdown(); // Metal backend kaynaklarını serbest bırakır
        ImGui::DestroyContext(); // ImGui bağlamını yok eder
    }
}

- (void)updateImGuiIOForView:(MTKView *)view { // Ekran boyutu, ölçek ve geçen süreyi ImGui'ye bildirir
    ImGuiIO &io = ImGui::GetIO(); // IO referansı

    CGSize size = view.bounds.size; // Nokta (point) cinsinden görünüm boyutu
    CGFloat scale = view.contentScaleFactor > 0 ? view.contentScaleFactor : UIScreen.mainScreen.scale; // Retina ölçeği

    io.DisplaySize = ImVec2((float)size.width, (float)size.height); // ImGui ekran boyutunu günceller
    io.DisplayFramebufferScale = ImVec2((float)scale, (float)scale); // Framebuffer ölçeğini günceller

    CFTimeInterval currentTime = CACurrentMediaTime(); // Şu anki zaman
    float deltaTime = (float)(currentTime - self.lastTime); // İki kare arası geçen süre
    self.lastTime = currentTime; // Son zamanı günceller
    io.DeltaTime = deltaTime > 0.0f ? deltaTime : (1.0f / 60.0f); // Geçerli deltaTime değeri
}

#pragma mark - MTKViewDelegate

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size { // Boyut değiştiğinde çağrılır
    [self updateImGuiIOForView:view]; // Boyut/ölçek bilgisini günceller
}

- (void)drawInMTKView:(MTKView *)view { // Her karede çağrılan ana çizim fonksiyonu
    if (!self.imguiInitialized) return; // ImGui hazır değilse çizim yapmaz

    [self updateImGuiIOForView:view]; // Güncel boyut ve zaman bilgisini aktarır

    id<MTLCommandBuffer> commandBuffer = [self.commandQueue commandBuffer]; // Bu kare için komut buffer'ı
    MTLRenderPassDescriptor *renderPassDescriptor = view.currentRenderPassDescriptor; // Aktif render pass
    if (!commandBuffer || !renderPassDescriptor) return; // Geçerli değilse atlar

    ImGui_ImplMetal_NewFrame(renderPassDescriptor); // Metal backend için yeni kare başlatır
    ImGui::NewFrame(); // Orijinal Dear ImGui yeni kare başlatır

    // Ekranda açılan ana ImGui menü penceresi
    ImGui::SetNextWindowPos(ImVec2(24, 60), ImGuiCond_FirstUseEver); // İlk açılışta üstten güvenli konum
    ImGui::SetNextWindowSize(ImVec2(340, 260), ImGuiCond_FirstUseEver); // Varsayılan pencere boyutu

    if (ImGui::Begin("ImGui Menu", NULL, ImGuiWindowFlags_None)) { // Orijinal ImGui penceresi açar
        ImGui::Text("Start butonuna basilarak acildi."); // Bilgilendirme metni
        ImGui::Separator(); // Yatay ayırıcı çizgi

        ImGui::Checkbox("Ornek Ozellik", &self.featureToggle); // Onay kutusu örneği
        ImGui::SliderFloat("Deger", &self.sliderValue, 0.0f, 1.0f); // Kaydırıcı örneği

        if (ImGui::Button("Demo Penceresi")) { // Resmi ImGui Demo penceresini aç/kapat butonu
            self.showDemoWindow = !self.showDemoWindow; // Bayrağı tersine çevirir
        }

        ImGui::SameLine(); // Sonraki butonu aynı satıra koyar

        if (ImGui::Button("Kapat (Start'a Don)")) { // Start ekranına geri dönüş butonu
            if (self.onCloseRequested) { // Callback tanımlıysa çağırır
                self.onCloseRequested(); // SwiftUI tarafındaki isOpen değerini false yapar
            }
        }
    }
    ImGui::End(); // Ana ImGui penceresini kapatır

    if (self.showDemoWindow) { // İstenirse orijinal ImGui Demo penceresini gösterir
        ImGui::ShowDemoWindow(&self.showDemoWindow); // Resmi demo penceresi
    }

    ImGui::Render(); // ImGui çizim verilerini (draw data) hazırlar
    ImDrawData *drawData = ImGui::GetDrawData(); // Hazırlanan çizim verisini alır

    id<MTLRenderCommandEncoder> renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor:renderPassDescriptor]; // Render encoder oluşturur
    if (renderEncoder && drawData) { // Geçerliyse çizimi GPU'ya gönderir
        ImGui_ImplMetal_RenderDrawData(drawData, self.commandQueue, commandBuffer, renderEncoder); // ImGui çizimi
    }
    [renderEncoder endEncoding]; // Render komutlarını sonlandırır

    [commandBuffer presentDrawable:view.currentDrawable]; // Çizilen kareyi ekranda gösterir
    [commandBuffer commit]; // Komut buffer'ını GPU'ya gönderir
}

#pragma mark - Touch Handling

- (void)handleTouches:(NSSet<UITouch *> *)touches isDown:(BOOL)isDown { // Dokunmatik olayları ImGui'ye aktarır
    UITouch *touch = touches.anyObject; // İlk dokunuş nesnesi
    if (!touch) return; // Dokunuş yoksa çıkar

    CGPoint location = [touch locationInView:self.mtkView]; // Dokunulan koordinat
    ImGuiIO &io = ImGui::GetIO(); // IO referansı

    io.AddMousePosEvent((float)location.x, (float)location.y); // Dokunmatik konumu fare/imleç pozisyonu gibi verir
    io.AddMouseButtonEvent(0, isDown); // Sol tık basıldı / bırakıldı olayını gönderir
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { // Parmağın ekrana değdiği an
    [self handleTouches:touches isDown:YES]; // Basılı olarak bildirir
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { // Parmağın ekranda sürüklendiği an
    [self handleTouches:touches isDown:YES]; // Güncel konumu basılı halde bildirir
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { // Parmağın ekrandan kalktığı an
    [self handleTouches:touches isDown:NO]; // Bırakıldı olarak bildirir
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { // Dokunuşun iptal olduğu an
    [self handleTouches:touches isDown:NO]; // Bırakıldı olarak bildirir
}

@end
