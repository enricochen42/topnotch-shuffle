import SwiftUI

struct NotchPreviewView: View {
    let wallpaperURL: URL?
    let isNotchEnabled: Bool
    let isRoundedCornersEnabled: Bool
    let cornerRadius: Double
    
    @State private var previewImage: NSImage?
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Outer laptop bezel
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(nsColor: .windowBackgroundColor))
                    .shadow(color: .black.opacity(0.3), radius: 6, x: 0, y: 3)
                
                // Screen display area
                ZStack(alignment: .top) {
                    if let image = previewImage {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width - 16, height: geometry.size.height - 16)
                            .clipped()
                    } else {
                        Rectangle()
                            .fill(LinearGradient(
                                colors: [.purple.opacity(0.6), .blue.opacity(0.8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: geometry.size.width - 16, height: geometry.size.height - 16)
                    }
                    
                    // Hardware notch mockup in center
                    MacBookNotchShape()
                        .fill(Color.black)
                        .frame(width: 80, height: 16)
                    
                    // Menu bar items simulation (just light dots/icons)
                    HStack {
                        Image(systemName: "applelogo")
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.85))
                            .padding(.leading, 8)
                        Spacer()
                        HStack(spacing: 6) {
                            Image(systemName: "wifi")
                                .font(.system(size: 8))
                            Image(systemName: "battery.100")
                                .font(.system(size: 8))
                            Text("13:11")
                                .font(.system(size: 8, weight: .medium))
                        }
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.trailing, 8)
                    }
                    .frame(height: 16)
                }
                .frame(width: geometry.size.width - 16, height: geometry.size.height - 16)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
            }
        }
        .onAppear {
            updatePreview()
        }
        .onChange(of: wallpaperURL) { _ in updatePreview() }
        .onChange(of: isNotchEnabled) { _ in updatePreview() }
        .onChange(of: isRoundedCornersEnabled) { _ in updatePreview() }
        .onChange(of: cornerRadius) { _ in updatePreview() }
    }
    
    private func updatePreview() {
        guard let url = wallpaperURL else {
            previewImage = nil
            return
        }
        
        DispatchQueue.global(qos: .userInteractive).async {
            let img = WallpaperProcessor.shared.renderPreview(
                sourceURL: url,
                targetSize: CGSize(width: 580, height: 360),
                isNotchCamouflageEnabled: isNotchEnabled,
                isRoundedCornersEnabled: isRoundedCornersEnabled,
                cornerRadius: cornerRadius
            )
            DispatchQueue.main.async {
                self.previewImage = img
            }
        }
    }
}

/// A shape representing the physical MacBook camera notch
struct MacBookNotchShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let notchRadius: CGFloat = 4.0
        
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + 4, y: rect.maxY - notchRadius))
        path.addArc(
            center: CGPoint(x: rect.minX + 4 + notchRadius, y: rect.maxY - notchRadius),
            radius: notchRadius,
            startAngle: .degrees(180),
            endAngle: .degrees(90),
            clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX - 4 - notchRadius, y: rect.maxY))
        path.addArc(
            center: CGPoint(x: rect.maxX - 4 - notchRadius, y: rect.maxY - notchRadius),
            radius: notchRadius,
            startAngle: .degrees(90),
            endAngle: .degrees(0),
            clockwise: true
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
