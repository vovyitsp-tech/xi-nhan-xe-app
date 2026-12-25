import SwiftUI
import Combine

// MARK: - Models
enum LedEffect: String, CaseIterable, Identifiable {
    case off = "Tắt", white = "Trắng", rainbow = "Cầu vồng", chase = "Chạy đuổi"
    case police = "Police", breathing = "Hô hấp", amber = "Vàng nháy"
    var id: String { rawValue }
    var code: String {
        switch self {
        case .off: return "off"; case .white: return "white"; case .rainbow: return "rainbow"
        case .chase: return "chase"; case .police: return "police"
        case .breathing: return "breathing"; case .amber: return "amber"
        }
    }
    var icon: String {
        switch self {
        case .off: return "power"; case .white: return "sun.max.fill"; case .rainbow: return "rainbow"
        case .chase: return "arrow.right.circle.fill"; case .police: return "light.beacon.max.fill"
        case .breathing: return "waveform.path"; case .amber: return "exclamationmark.triangle.fill"
        }
    }
}

enum TurnMode: String, CaseIterable, Identifiable {
    case off = "Tắt", left = "Trái", right = "Phải", hazard = "Hazard", auto = "AUTO"
    var id: String { rawValue }
    var code: String { ["Tắt":"off","Trái":"left","Phải":"right","Hazard":"hazard","AUTO":"auto"][rawValue] ?? "off" }
}

enum ScreenEffect: String, CaseIterable, Identifiable {
    case stop = "STOP", left = "Xi nhan trái", right = "Xi nhan phải"
    case hazard = "Hazard", logo = "Logo ERA", text = "Chữ chạy"
    var id: String { rawValue }
    var code: String {
        switch self {
        case .stop: return "stop"; case .left: return "left"; case .right: return "right"
        case .hazard: return "hazard"; case .logo: return "logo"; case .text: return "text"
        }
    }
    var icon: String {
        switch self {
        case .stop: return "octagon.fill"; case .left: return "arrow.left"
        case .right: return "arrow.right"; case .hazard: return "exclamationmark.triangle.fill"
        case .logo: return "e.circle.fill"; case .text: return "textformat"
        }
    }
}

// MARK: - Store (app nói chuyện với ESP qua HTTP)
final class EraGlowStore: ObservableObject {
    @Published var ledIP = "192.168.4.1"
    @Published var screenIP = "192.168.4.2"
    @Published var isLEDConnected = false
    @Published var isScreenConnected = false
    @Published var demiV: LedEffect = .rainbow
    @Published var demiMiddle: LedEffect = .rainbow
    @Published var turnMode: TurnMode = .off
    @Published var headlightOn = false
    @Published var brightness: Double = 85
    @Published var speed: Double = 60
    @Published var screenEffect: ScreenEffect = .stop
    @Published var screenText = "ERA GLOW"
    @Published var screenBrightness: Double = 80
    @Published var screenSpeed: Double = 60
    @Published var syncTurnSignal = true
    @Published var nightMode = "Tự động"

    private var failCount = 0
    private var timer: Timer?

    init() { startPing() }

    func startPing() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            self?.pingLED()
        }
        pingLED()
    }

    // FIX lỗi cũ: bất kỳ phản hồi HTTP 200 nào cũng bật xanh,
    // ping fail 2 lần liên tiếp mới chuyển đỏ (tránh nhấp nháy khi kéo slider).
    private func request(_ urlString: String, isPing: Bool = false) {
        guard let url = URL(string: urlString) else { return }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.5
        URLSession.shared.dataTask(with: req) { [weak self] _, response, _ in
            guard let self else { return }
            let ok = (response as? HTTPURLResponse)?.statusCode == 200
            DispatchQueue.main.async {
                if ok {
                    self.failCount = 0
                    self.isLEDConnected = true
                } else if isPing {
                    self.failCount += 1
                    if self.failCount >= 2 { self.isLEDConnected = false }
                }
            }
        }.resume()
    }

    func pingLED() { request("http://\(ledIP)/ping", isPing: true) }
    func testConnection() { failCount = 0; pingLED() }

    func sendLed(zone: String, effect: String) {
        let b = Int(brightness), s = Int(speed)
        request("http://\(ledIP)/set?zone=\(zone)&effect=\(effect)&brightness=\(b)&speed=\(s)")
    }
    func sendTurn() { request("http://\(ledIP)/set?zone=turn&mode=\(turnMode.code)&speed=\(Int(speed))") }
    func sendHeadlight() { request("http://\(ledIP)/set?zone=headlight&state=\(headlightOn ? 1 : 0)") }
    func sendScreen() {
        let text = screenText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        request("http://\(screenIP)/screen?effect=\(screenEffect.code)&text=\(text)&brightness=\(Int(screenBrightness))&speed=\(Int(screenSpeed))")
    }
}

// MARK: - LED animation helpers
func ledColor(effect: LedEffect, index: Int, count: Int, time: Double, speed: Double, brightness: Double) -> Color {
    let t = time * (0.3 + speed / 50)
    let alpha = 0.25 + brightness / 100 * 0.75
    switch effect {
    case .off: return .white.opacity(0.12)
    case .white: return .white.opacity(alpha)
    case .rainbow:
        let hue = (Double(index) / Double(max(count,1)) + t * 0.25).truncatingRemainder(dividingBy: 1)
        return Color(hue: hue, saturation: 1, brightness: 1).opacity(alpha)
    case .chase:
        let pos = Int(t * 8) % max(count,1)
        return (index == pos || index == (pos + count - 1) % max(count,1)) ? .cyan.opacity(alpha) : .cyan.opacity(0.12)
    case .police:
        let phase = Int(t * 4) % 2 == 0
        return ((index < count/2) == phase ? Color.red : Color.blue).opacity(alpha)
    case .breathing:
        let v = (sin(t * 2) + 1) / 2
        return .purple.opacity(0.15 + v * alpha)
    case .amber:
        return Int(t * 2) % 2 == 0 ? .orange.opacity(alpha) : .orange.opacity(0.12)
    }
}

// MARK: - Bike preview with animated LED overlay
struct BikePreview: View {
    @ObservedObject var store: EraGlowStore
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x * size.width, y: y * size.height) }
                // Thân xe cách điệu (thay bằng ảnh ERA E1 trắng trong Assets khi build thiệt)
                var bodyPath = Path()
                bodyPath.move(to: pt(0.30, 0.78)); bodyPath.addQuadCurve(to: pt(0.42, 0.30), control: pt(0.28, 0.45))
                bodyPath.addQuadCurve(to: pt(0.58, 0.30), control: pt(0.50, 0.22))
                bodyPath.addQuadCurve(to: pt(0.72, 0.78), control: pt(0.72, 0.45))
                bodyPath.addQuadCurve(to: pt(0.30, 0.78), control: pt(0.50, 0.88))
                ctx.fill(bodyPath, with: .color(.white.opacity(0.92)))
                ctx.draw(Text("ERA E1").font(.system(size: 13, weight: .bold, design: .rounded)).foregroundColor(.black.opacity(0.55)),
                         at: pt(0.50, 0.84))
                // Tia sáng bi cầu
                if store.headlightOn {
                    var beam = Path()
                    beam.move(to: pt(0.50, 0.34)); beam.addLine(to: pt(0.06, 0.16)); beam.addLine(to: pt(0.06, 0.52)); beam.closeSubpath()
                    ctx.fill(beam, with: .color(.white.opacity(0.28)))
                }
                // Bi cầu
                ctx.fill(Path(ellipseIn: CGRect(x: pt(0.455,0).x, y: pt(0,0.285).y, width: size.width*0.09, height: size.width*0.09)),
                         with: .color(store.headlightOn ? .white : .gray.opacity(0.7)))
                func strip(from a: CGPoint, to b: CGPoint, count: Int, effect: LedEffect) {
                    for i in 0..<count {
                        let f = count > 1 ? Double(i) / Double(count - 1) : 0
                        let p = CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f)
                        let c = ledColor(effect: effect, index: i, count: count, time: time, speed: store.speed, brightness: store.brightness)
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)), with: .color(c.opacity(0.35)))
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)), with: .color(c))
                    }
                }
                // Demi chữ V (2 dải) + demi dọc giữa: 2 phần riêng
                strip(from: pt(0.40, 0.40), to: pt(0.465, 0.68), count: 12, effect: store.demiV)
                strip(from: pt(0.60, 0.40), to: pt(0.535, 0.68), count: 12, effect: store.demiV)
                strip(from: pt(0.50, 0.44), to: pt(0.50, 0.70), count: 12, effect: store.demiMiddle)
                // Xi nhan
                let blink = Int(time * (0.5 + store.speed / 60)) % 2 == 0
                if store.turnMode == .left || store.turnMode == .hazard {
                    strip(from: pt(0.30, 0.52), to: pt(0.38, 0.52), count: 5, effect: blink ? .amber : .off)
                }
                if store.turnMode == .right || store.turnMode == .hazard {
                    strip(from: pt(0.62, 0.52), to: pt(0.70, 0.52), count: 5, effect: blink ? .amber : .off)
                }
            }
        }
        .frame(height: 300)
        .background(RadialGradient(colors: [.purple.opacity(0.35), .black], center: .center, startRadius: 20, endRadius: 320))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}

// MARK: - Reusable UI
struct EffectGrid: View {
    @Binding var selected: LedEffect
    var onPick: () -> Void
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
            ForEach(LedEffect.allCases) { e in
                Button { selected = e; onPick() } label: {
                    VStack(spacing: 6) {
                        Image(systemName: e.icon).font(.title3)
                        Text(e.rawValue).font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(selected == e ? Color.purple.opacity(0.55) : Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }.foregroundColor(.white)
            }
        }
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.headline.weight(.bold)).foregroundColor(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Main
struct ContentView: View {
    @StateObject var store = EraGlowStore()
    var body: some View {
        TabView {
            controlTab.tabItem { Label("Điều khiển", systemImage: "lightbulb.fill") }
            screenTab.tabItem { Label("Màn hình", systemImage: "display") }
            connectTab.tabItem { Label("Kết nối", systemImage: "wifi") }
            settingsTab.tabItem { Label("Cài đặt", systemImage: "gearshape.fill") }
        }
        .preferredColorScheme(.dark)
        .fontDesign(.rounded)
    }

    var header: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("ERA GLOW").font(.title2.weight(.black))
                HStack(spacing: 6) {
                    Circle().fill(store.isLEDConnected ? .green : .red).frame(width: 9, height: 9)
                    Text(store.isLEDConnected ? "Đã kết nối • \(store.ledIP)" : "Chưa kết nối")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(store.isLEDConnected ? .green : .red)
                }
            }
            Spacer()
            Image(systemName: "wifi").foregroundColor(store.isLEDConnected ? .green : .gray)
        }
    }

    var controlTab: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                BikePreview(store: store)
                SectionTitle(text: "DEMI CHỮ V")
                EffectGrid(selected: $store.demiV) { store.sendLed(zone: "demi_v", effect: store.demiV.code) }
                SectionTitle(text: "DEMI DỌC GIỮA")
                EffectGrid(selected: $store.demiMiddle) { store.sendLed(zone: "demi_middle", effect: store.demiMiddle.code) }
                SectionTitle(text: "XI NHAN")
                HStack(spacing: 10) {
                    ForEach(TurnMode.allCases) { m in
                        Button(m.rawValue) {
                            store.turnMode = m; store.sendTurn()
                            if store.syncTurnSignal {
                                if m == .left { store.screenEffect = .left }
                                if m == .right { store.screenEffect = .right }
                                if m == .hazard { store.screenEffect = .hazard }
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(store.turnMode == m ? Color.orange.opacity(0.7) : Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 16)).foregroundColor(.white)
                        .font(.subheadline.weight(.bold))
                    }
                }
                Toggle("Đèn pha bi cầu", isOn: $store.headlightOn)
                    .onChange(of: store.headlightOn) { _ in store.sendHeadlight() }
                    .padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(spacing: 14) {
                    HStack { Text("Độ sáng"); Spacer(); Text("\(Int(store.brightness))%").bold() }
                    Slider(value: $store.brightness, in: 0...100) { if !$0 { store.sendLed(zone: "all", effect: "brightness") } }
                    HStack { Text("Tốc độ"); Spacer(); Text("\(Int(store.speed))%").bold() }
                    Slider(value: $store.speed, in: 0...100) { if !$0 { store.sendLed(zone: "all", effect: "speed") } }
                }
                .padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
            }.padding()
        }.background(Color.black)
    }

    var screenTab: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                // Preview màn hình 4.3" tỉ lệ 16:9, animation chạy trực tiếp
                TimelineView(.animation) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    ZStack {
                        RoundedRectangle(cornerRadius: 20).fill(.black)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.25), lineWidth: 2))
                        screenPreviewContent(time: t)
                    }.aspectRatio(16/9, contentMode: .fit)
                }
                SectionTitle(text: "HIỆU ỨNG HIỂN THỊ")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                    ForEach(ScreenEffect.allCases) { e in
                        Button { store.screenEffect = e; store.sendScreen() } label: {
                            VStack(spacing: 6) {
                                Image(systemName: e.icon).font(.title3)
                                Text(e.rawValue).font(.caption.weight(.semibold))
                            }.frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(store.screenEffect == e ? Color.red.opacity(0.55) : Color.white.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }.foregroundColor(.white)
                    }
                }
                if store.screenEffect == .text {
                    TextField("Nhập chữ chạy", text: $store.screenText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { store.sendScreen() }
                }
                VStack(spacing: 14) {
                    HStack { Text("Độ sáng màn hình"); Spacer(); Text("\(Int(store.screenBrightness))%").bold() }
                    Slider(value: $store.screenBrightness, in: 0...100) { if !$0 { store.sendScreen() } }
                    HStack { Text("Tốc độ animation"); Spacer(); Text("\(Int(store.screenSpeed))%").bold() }
                    Slider(value: $store.screenSpeed, in: 0...100) { if !$0 { store.sendScreen() } }
                    Picker("Chế độ sáng", selection: $store.nightMode) {
                        ForEach(["Ban ngày", "Ban đêm", "Tự động"], id: \.self) { Text($0) }
                    }.pickerStyle(.segmented)
                    Toggle("Đồng bộ xi nhan", isOn: $store.syncTurnSignal)
                }
                .padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
            }.padding()
        }.background(Color.black)
    }

    @ViewBuilder func screenPreviewContent(time: Double) -> some View {
        switch store.screenEffect {
        case .stop: stopPreview(time: time)
        case .left, .right: arrowPreview(time: time)
        case .hazard: hazardPreview(time: time)
        case .logo: logoPreview
        case .text: textPreview(time: time)
        }
    }

    func stopPreview(time: Double) -> some View {
        let speed = 0.4 + store.screenSpeed / 60
        let pulse = 0.75 + 0.25 * sin(time * speed * 3)
        return Text("STOP").font(.system(size: 54, weight: .black, design: .rounded))
            .foregroundColor(.red).opacity(pulse)
            .shadow(color: .red, radius: 18)
    }

    func arrowPreview(time: Double) -> some View {
        let speed = 0.4 + store.screenSpeed / 60
        let offset = CGFloat((time * speed * 40).truncatingRemainder(dividingBy: 60)) - 30
        return Image(systemName: store.screenEffect == .left ? "chevron.left.2" : "chevron.right.2")
            .font(.system(size: 64, weight: .black)).foregroundColor(.orange)
            .offset(x: store.screenEffect == .left ? -offset : offset)
            .shadow(color: .orange, radius: 14)
    }

    func hazardPreview(time: Double) -> some View {
        let speed = 0.4 + store.screenSpeed / 60
        return Image(systemName: "exclamationmark.triangle.fill")
            .font(.system(size: 64)).foregroundColor(.yellow)
            .opacity(Int(time * speed * 2) % 2 == 0 ? 1 : 0.25)
            .shadow(color: .yellow, radius: 14)
    }

    var logoPreview: some View {
        VStack { Text("ERA").font(.system(size: 48, weight: .black, design: .rounded))
            Text("E1 • GLOW").font(.headline).foregroundColor(.purple) }
            .foregroundColor(.white).shadow(color: .purple, radius: 12)
    }

    func textPreview(time: Double) -> some View {
        let speed = 0.4 + store.screenSpeed / 60
        let offset = 220 - CGFloat((time * speed * 70).truncatingRemainder(dividingBy: 440))
        return Text(store.screenText.isEmpty ? "ERA GLOW" : store.screenText)
            .font(.system(size: 40, weight: .black, design: .rounded))
            .foregroundColor(.cyan).offset(x: offset).shadow(color: .cyan, radius: 12)
    }

    var connectTab: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "LED")
                    HStack {
                        Circle().fill(store.isLEDConnected ? .green : .red).frame(width: 10, height: 10)
                        Text(store.isLEDConnected ? "Đã kết nối" : "Chưa kết nối").bold()
                        Spacer(); Text(store.ledIP).foregroundColor(.gray)
                    }
                    TextField("IP LED", text: $store.ledIP).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(text: "MÀN HÌNH")
                    HStack {
                        Circle().fill(store.isScreenConnected ? .green : .red).frame(width: 10, height: 10)
                        Text(store.isScreenConnected ? "Đã kết nối" : "Chưa kết nối").bold()
                        Spacer(); Text(store.screenIP).foregroundColor(.gray)
                    }
                    TextField("IP màn hình", text: $store.screenIP).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                }.padding().background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 16))
                Button("Test kết nối") { store.testConnection() }
                    .frame(maxWidth: .infinity).padding()
                    .background(Color.purple).clipShape(RoundedRectangle(cornerRadius: 16))
                    .foregroundColor(.white).font(.headline)
            }.padding()
        }.background(Color.black)
    }

    var settingsTab: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                VStack(spacing: 10) {
                    Image(systemName: "c.circle.fill").font(.system(size: 54)).foregroundColor(.purple)
                    Text("ERA GLOW").font(.title.weight(.black))
                    Text("Designed & Created by").foregroundColor(.gray)
                    Text("META & VY.IT").font(.title3.weight(.black))
                    Divider()
                    HStack { Text("Version"); Spacer(); Text("1.1.1").bold() }
                    HStack { Text("Bản test"); Spacer(); Text("Fix WiFi + Demi 2 phần + Màn hình").foregroundColor(.gray) }
                }
                .frame(maxWidth: .infinity).padding()
                .background(Color.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 20))
            }.padding()
        }.background(Color.black)
    }
}
