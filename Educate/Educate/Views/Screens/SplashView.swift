import SwiftUI

// ─────────────────────────────────────────────────────────────────────────────
// Equivalente a SplashScreen.kt
//
// Android → iOS:
//   LaunchedEffect(Unit)    →  .onAppear { }
//   delay(20ms) loop        →  Timer.scheduledTimer
//   graphicsLayer { scaleX }→  .scaleEffect()
//   ProgressCircleShape     →  Shape personalizado con Path + trim
//   Color(0xFFFFFFFF)       →  Color.white
// ─────────────────────────────────────────────────────────────────────────────
struct SplashView: View {
    var onFinished: () -> Void
    
    @State private var progress: CGFloat = 0.0
    @State private var showPercent: Bool = true
    @State private var timer: Timer? = nil
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 40) {
                
                // Logo con efecto de carga circular
                // Equivalente al Box con graphicsLayer + ProgressCircleShape
                ZStack {
                    // Fondo circular gris claro
                    Circle()
                        .stroke(Color.gray.opacity(0.15), lineWidth: 6)
                        .frame(width: 200, height: 200)
                    
                    // Arco de progreso (equivalente a ProgressCircleShape)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            EducateColors.primary,
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 200, height: 200)
                        .rotationEffect(.degrees(-90)) // Equivalente a startAngle = -90f
                        .animation(.linear(duration: 0.02), value: progress)
                    
                    // Logo con animación de escala
                    // Equivalente a scaleX = 0.9f + (progress * 0.1f)
                    Image("logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 160, height: 160)
                        .scaleEffect(0.9 + (progress * 0.1))
                        .animation(.linear(duration: 0.02), value: progress)
                    
                    // Contador de porcentaje
                    if showPercent {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                }
                
                // Texto de carga
                Text("Cargando...")
                    .font(EducateTypography.bodyMedium)
                    .foregroundColor(.gray)
                
                Text("Educate")
                    .font(EducateTypography.headlineLarge)
                    .foregroundColor(EducateColors.primary)
            }
        }
        .onAppear {
            startProgress()
        }
    }
    
    // Equivalente al for loop con delay(20ms) en LaunchedEffect
    private func startProgress() {
        var count = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { t in
            count += 1
            progress = CGFloat(count) / 100.0
            
            if count >= 100 {
                t.invalidate()
                showPercent = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    onFinished()
                }
            }
        }
    }
}
