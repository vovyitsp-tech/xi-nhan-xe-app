import SwiftUI
import UIKit

struct ContentView: View {
    @AppStorage("ledIP") private var ledIP = "192.168.4.1"
    @AppStorage("screenIP") private var screenIP = "192.168.4.2"
    @AppStorage("haptic") private var haptic = true
    @AppStorage("switchback") private var switchback = true
    @State private var tab = 0
    @State private var connected = false
    @State private var screenConnected = false
    @State private var pingFails = 0
    @State private var screenPingFails = 0
    @State private var timerStarted = false
    @State private var selected = 19
    @State private var auto = true
    @State private var brightness = 85.0
    @State private var speed = 60.0
    // Demi tách 2 phần: chữ V và dọc giữa, chỉnh riêng từng phần
    @State private var demiZone = 0
    @State private var demiOn = true
    @State private var demiColor = 0
    @State private var demiStyle = 0
    @State private var demiBrightness = 80.0
    @State private var demiMiddleOn = true
    @State private var demiMiddleColor = 3
    @State private var demiMiddleStyle = 0
    @State private var demiMiddleBrightness = 80.0
    @State private var headlightOn = false
    @State private var screenMode = 0
    @State private var customText = "STOP"
    @State private var textColor = Color.red
    @State private var followLeft = true
    @State private var followRight = true
    @State private var followHazard = false
    @State private var followBrake = false
    @State private var screenBrightness = 75.0
    @State private var landscape = true
    @State private var screenSpeed = 1.0
    @State private var brightnessPreset = 2
    @State private var syncTurn = true
    @State private var clock = ""
    @State private var work: [String: DispatchWorkItem] = [:]
    let effects: [(Int,String,String)] = [(19,"Chạy đuổi cầu vồng","rainbow"),(5,"Rainbow","rainbow"),(4,"Đuổi 2 bên","arrow.left.and.right"),(6,"Sao băng","sparkles"),(7,"Police","light.beacon.max"),(8,"Thở vàng","waveform"),(15,"Lửa chạy","flame"),(18,"Tim đập","heart"),(0,"Đuổi xen kẽ","shuffle"),(1,"Xi nhan trái","arrow.left"),(2,"Xi nhan phải","arrow.right"),(3,"Hazard","exclamationmark.triangle"),(9,"Đỏ xanh","circle.lefthalf.filled"),(10,"Sóng tím","water.waves"),(11,"Knight Rider","minus"),(12,"Lấp đầy","rectangle.fill"),(13,"Giữa ra","arrow.up.left.and.arrow.down.right"),(14,"Vào giữa","arrow.down.right.and.arrow.up.left"),(16,"Matrix","terminal"),(17,"Nhấp nháy","star")]
    let screenModes = ["STOP","Xi nhan trái","Xi nhan phải","Hazard","Logo ERA","Chữ chạy"]
    let neon: [Color] = [.cyan,.pink,.orange,.yellow,.red,.purple,.green,.mint,.blue,.indigo,.teal,.orange,.pink,.purple,.red,.cyan,.green,.yellow,.mint,.white]
    var selectedName: String { effects.first{$0.0==selected}?.1 ?? "Tắt" }
    func f(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .rounded) }
    var grad: LinearGradient { LinearGradient(colors: [.purple,.cyan], startPoint: .topLeading, endPoint: .bottomTrailing) }

    // Binding theo phần demi đang chọn, để giữ nguyên card DEMI cũ
    var demiOnBinding: Binding<Bool> { Binding(get: { demiZone == 0 ? demiOn : demiMiddleOn },
                                               set: { if demiZone == 0 { demiOn = $0 } else { demiMiddleOn = $0 } }) }
    var demiColorBinding: Binding<Int> { Binding(get: { demiZone == 0 ? demiColor : demiMiddleColor },
                                                 set: { if demiZone == 0 { demiColor = $0 } else { demiMiddleColor = $0 } }) }
    var demiStyleBinding: Binding<Int> { Binding(get: { demiZone == 0 ? demiStyle : demiMiddleStyle },
                                                 set: { if demiZone == 0 { demiStyle = $0 } else { demiMiddleStyle = $0 } }) }
    var demiBrightnessBinding: Binding<Double> { Binding(get: { demiZone == 0 ? demiBrightness : demiMiddleBrightness },
                                                         set: { if demiZone == 0 { demiBrightness = $0 } else { demiMiddleBrightness = $0 } }) }

    var body: some View {
        TabView(selection: $tab) {
            page(control).tabItem{Label("Điều khiển",systemImage:"scooter")}.tag(0)
            page(effectsView).tabItem{Label("Hiệu ứng",systemImage:"sparkles")}.tag(1)
            page(screenView).tabItem{Label("Màn hình",systemImage:"display")}.tag(2)
            page(connectView).tabItem{Label("Kết nối",systemImage:"wifi")}.tag(3)
            page(settingsView).tabItem{Label("Cài đặt",systemImage:"gearshape")}.tag(4)
        }.preferredColorScheme(.dark).tint(.cyan)
        .onAppear{
            if !timerStarted {
                timerStarted = true
                Timer.scheduledTimer(withTimeInterval:3,repeats:true){_ in ping(); pingScreen(); tick()}
            }
            ping(); pingScreen(); tick()
        }
    }
    func page<V: View>(_ v: V) -> some View {
        ZStack {
            LinearGradient(colors:[Color(red:0.01,green:0.02,blue:0.16),Color(red:0.08,green:0.02,blue:0.28),Color(red:0,green:0.01,blue:0.08)],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
            Circle().fill(Color.cyan.opacity(0.22)).frame(width:220,height:220).blur(radius:70).offset(x:-150,y:-330)
            Circle().fill(Color.purple.opacity(0.30)).frame(width:260,height:260).blur(radius:80).offset(x:160,y:180)
            Circle().fill(Color.pink.opacity(0.14)).frame(width:180,height:180).blur(radius:70).offset(x:-140,y:380)
            ScrollView(showsIndicators:false){ VStack(spacing:10){header;status;v}.padding(.horizontal,14).padding(.top,10).padding(.bottom,100) }
        }
    }
    var header: some View {
        HStack(spacing:12){
            ZStack{ RoundedRectangle(cornerRadius:13,style:.continuous).fill(LinearGradient(colors:[.blue,.purple],startPoint:.topLeading,endPoint:.bottomTrailing)).frame(width:44,height:44).shadow(color:.cyan.opacity(0.75),radius:10).overlay(RoundedRectangle(cornerRadius:13,style:.continuous).stroke(.cyan.opacity(0.55),lineWidth:1))
                Image(systemName:"scooter").font(f(20,.bold)).foregroundStyle(.white).shadow(color:.cyan,radius:4) }
            VStack(alignment:.leading,spacing:1){
                Text("ERA GLOW").font(f(22,.black)).foregroundStyle(LinearGradient(colors:[.white,.cyan],startPoint:.leading,endPoint:.trailing)).lineLimit(1).minimumScaleFactor(0.7)
                Text("Điều khiển LED xe • ESP8266").font(f(11,.medium)).foregroundStyle(.cyan).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength:4)
            Button{tab=4}label:{ Image(systemName:"gearshape.fill").font(f(15,.semibold)).foregroundStyle(.white).frame(width:36,height:36).background(.white.opacity(0.08)).clipShape(Circle()).overlay(Circle().stroke(.white.opacity(0.25),lineWidth:1)) }
        }
    }
    var status: some View {
        HStack(spacing:7){
            Circle().fill(connected ? Color.green : Color.red).frame(width:9,height:9).shadow(color:connected ? .green : .red,radius:6)
            Image(systemName:"wifi").font(f(12,.bold)).foregroundStyle(.cyan)
            Text(connected ? "Đã kết nối" : "Chưa kết nối").font(f(13,.bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7).fixedSize(horizontal:true,vertical:false)
            Text(connected ? "• \(ledIP)" : "").font(f(11,.medium)).foregroundStyle(.gray).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength:0)
        }.padding(.horizontal,12).frame(height:40).background(.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius:20,style:.continuous))
         .overlay(RoundedRectangle(cornerRadius:20,style:.continuous).stroke(LinearGradient(colors:[.cyan.opacity(0.55),.purple.opacity(0.55)],startPoint:.leading,endPoint:.trailing)))
    }
    func card<V: View>(_ v: V) -> some View {
        v.padding(12).frame(maxWidth:.infinity,alignment:.leading).background(.white.opacity(0.055)).clipShape(RoundedRectangle(cornerRadius:17))
         .overlay(RoundedRectangle(cornerRadius:17).stroke(LinearGradient(colors:[.cyan.opacity(0.5),.purple.opacity(0.55)],startPoint:.topLeading,endPoint:.bottomTrailing)))
         .shadow(color:.black.opacity(0.35),radius:8,y:4)
    }
    func title(_ t: String, _ sub: String = "") -> some View {
        HStack(spacing:6){ Text(t).font(f(15,.bold)).foregroundStyle(.white).lineLimit(1); Spacer(); if !sub.isEmpty{ Text(sub).font(f(11,.medium)).foregroundStyle(.cyan).lineLimit(1).minimumScaleFactor(0.7) } }
    }

    // MARK: - LED chạy trên ảnh xe
    func demiPreviewColor(zone: Int, index: Int, count: Int, time: Double) -> Color {
        let on = zone == 0 ? demiOn : demiMiddleOn
        if !on { return .white.opacity(0.08) }
        let color = zone == 0 ? demiColor : demiMiddleColor
        let style = zone == 0 ? demiStyle : demiMiddleStyle
        let bright = (zone == 0 ? demiBrightness : demiMiddleBrightness) / 100
        var alpha = 0.25 + bright * 0.75
        if style == 1 { alpha *= 0.45 + 0.55 * (sin(time * 2.2) + 1) / 2 }
        if style == 2 {
            let pos = Int(time * (2 + speed / 25)) % max(count,1)
            let d = min(abs(index - pos), count - abs(index - pos))
            alpha *= d == 0 ? 1 : (d == 1 ? 0.55 : 0.18)
        }
        switch color {
        case 1: return Color(red:0.62,green:0.90,blue:1).opacity(alpha)
        case 2: return Color.purple.opacity(alpha)
        case 3:
            let hue = (Double(index) / Double(max(count,1)) + time * 0.18).truncatingRemainder(dividingBy: 1)
            return Color(hue:hue,saturation:1,brightness:1).opacity(alpha)
        default: return Color.white.opacity(alpha)
        }
    }
    func effectPreviewColor(index: Int, count: Int, time: Double) -> Color {
        let t = time * (0.4 + speed / 55)
        let alpha = 0.30 + brightness / 100 * 0.70
        switch selected {
        case -1: return .white.opacity(0.08)
        case 19, 5:
            let hue = (Double(index) / Double(max(count,1)) + t * 0.35).truncatingRemainder(dividingBy: 1)
            return Color(hue:hue,saturation:1,brightness:1).opacity(alpha)
        case 7:
            let phase = Int(t * 4) % 2 == 0
            return ((index < count/2) == phase ? Color.red : Color.blue).opacity(alpha)
        case 1, 2, 3:
            return Color.orange.opacity(Int(t * 2) % 2 == 0 ? alpha : 0.10)
        case 8:
            return Color.yellow.opacity(0.15 + (sin(t * 2) + 1) / 2 * alpha)
        case 15:
            return (index % 3 == 0 ? Color.red : Color.orange).opacity(alpha * (0.55 + 0.45 * abs(sin(t * 6 + Double(index)))))
        case 18:
            return Color.pink.opacity(0.20 + pow((sin(t * 3) + 1) / 2, 2) * alpha)
        default:
            let idx = effects.firstIndex{$0.0==selected} ?? 0
            let pos = Int(t * 9) % max(count,1)
            let d = min(abs(index - pos), count - abs(index - pos))
            return neon[idx % neon.count].opacity(d == 0 ? alpha : (d == 1 ? alpha * 0.55 : 0.12))
        }
    }
    var bikeLEDOverlay: some View {
        TimelineView(.animation) { timeline in
            Canvas { ctx, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let imgW = size.height * 1.013
                let x0 = (size.width - imgW) / 2
                func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x:x0 + x * imgW, y:y * size.height) }
                func quad(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint, _ f: Double) -> CGPoint {
                    let g = 1 - f
                    return CGPoint(x:g*g*a.x + 2*g*f*c.x + f*f*b.x, y:g*g*a.y + 2*g*f*c.y + f*f*b.y)
                }
                func strip(_ a:(Double,Double), _ c:(Double,Double), _ b:(Double,Double), count:Int, color:(Int,Int)->Color) {
                    let pa = pt(a.0,a.1), pc = pt(c.0,c.1), pb = pt(b.0,b.1)
                    for i in 0..<count {
                        let fr = count > 1 ? Double(i) / Double(count - 1) : 0
                        let p = quad(pa,pc,pb,fr)
                        let col = color(i,count)
                        ctx.fill(Path(ellipseIn:CGRect(x:p.x-5,y:p.y-5,width:10,height:10)), with:.color(col.opacity(0.16)))
                        ctx.fill(Path(ellipseIn:CGRect(x:p.x-2.1,y:p.y-2.1,width:4.2,height:4.2)), with:.color(col))
                        ctx.fill(Path(ellipseIn:CGRect(x:p.x-1.1,y:p.y-1.1,width:2.2,height:2.2)), with:.color(.white.opacity(0.75)))
                    }
                }
                // Tia sáng bi cầu chiếu ra trước khi bật đèn pha
                if headlightOn {
                    var beam = Path()
                    beam.move(to:pt(0.335,0.150))
                    beam.addLine(to:pt(-0.050,0.240))
                    beam.addLine(to:pt(-0.050,0.430))
                    beam.closeSubpath()
                    ctx.fill(beam, with:.color(.white.opacity(0.14)))
                    let hp = pt(0.342,0.145)
                    ctx.fill(Path(ellipseIn:CGRect(x:hp.x-15,y:hp.y-15,width:30,height:30)), with:.color(.white.opacity(0.35)))
                }
                // Demi chữ V trùng 2 dải rainbow trên mặt nạ, demi dọc giữa nằm giữa
                strip((0.293,0.285),(0.258,0.380),(0.232,0.455), count:30){ i,n in demiPreviewColor(zone:0,index:i,count:n,time:time) }
                strip((0.405,0.285),(0.330,0.380),(0.262,0.455), count:30){ i,n in demiPreviewColor(zone:0,index:i,count:n,time:time) }
                strip((0.338,0.290),(0.292,0.385),(0.247,0.455), count:30){ i,n in demiPreviewColor(zone:1,index:i,count:n,time:time) }
                // Hiệu ứng đang chọn chạy trên dải xi nhan vàng bên hông mặt nạ
                if selected != -1 {
                    strip((0.330,0.458),(0.382,0.448),(0.435,0.438), count:20){ i,n in effectPreviewColor(index:i,count:n,time:time) }
                    strip((0.168,0.445),(0.176,0.455),(0.184,0.465), count:6){ i,n in effectPreviewColor(index:i,count:n,time:time) }
                }
            }
        }.frame(height:250)
    }

    var control: some View { VStack(spacing:10){
        ZStack(alignment:.bottomLeading){
            LinearGradient(colors:[Color(red:0.02,green:0.02,blue:0.10),Color(red:0.10,green:0.03,blue:0.24)],startPoint:.topLeading,endPoint:.bottomTrailing).frame(height:250)
            Image("bike").resizable().scaledToFit().frame(height:250).frame(maxWidth:.infinity,alignment:.center)
            bikeLEDOverlay
            LinearGradient(colors:[.clear,.black.opacity(0.55)],startPoint:.center,endPoint:.bottom)
            HStack(spacing:5){ Text("🌈").font(f(12)); Text("LED đang chạy:").font(f(12,.medium)).foregroundStyle(.white)
                Text(selectedName).font(f(12,.bold)).foregroundStyle(.cyan) }
                .lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal,10).frame(height:30)
                .background(.black.opacity(0.55)).clipShape(Capsule()).overlay(Capsule().stroke(.cyan.opacity(0.5))).padding(10)
        }.frame(height:250).clipShape(RoundedRectangle(cornerRadius:18))
         .overlay(RoundedRectangle(cornerRadius:18).stroke(LinearGradient(colors:[.cyan.opacity(0.65),.purple.opacity(0.65)],startPoint:.topLeading,endPoint:.bottomTrailing)))
         .shadow(color:.purple.opacity(0.35),radius:10,y:4)
        card(VStack(alignment:.leading,spacing:8){
            HStack(spacing:8){ Image(systemName:"lightbulb.fill").font(f(14,.bold)).foregroundStyle(.yellow).shadow(color:.yellow,radius:5)
                VStack(alignment:.leading,spacing:0){ Text("DEMI").font(f(14,.black)).foregroundStyle(.white); Text("Đèn demi xe").font(f(11)).foregroundStyle(.white.opacity(0.6)) }
                Spacer(); Toggle("",isOn:demiOnBinding).labelsHidden().tint(.cyan).onChange(of:demiOnBinding.wrappedValue){_ in sendDemi()} }
            Picker("",selection:$demiZone){Text("Demi chữ V").tag(0);Text("Demi dọc giữa").tag(1)}
                .pickerStyle(.segmented)
            Picker("",selection:demiColorBinding){Text("Trắng").tag(0);Text("Xanh băng").tag(1);Text("Tím").tag(2);Text("Rainbow").tag(3)}
                .pickerStyle(.segmented).onChange(of:demiColorBinding.wrappedValue){_ in sendDemi()}
            Picker("",selection:demiStyleBinding){Text("Cố định").tag(0);Text("Thở nhẹ").tag(1);Text("Chạy chậm").tag(2)}
                .pickerStyle(.segmented).onChange(of:demiStyleBinding.wrappedValue){_ in sendDemi()}
            HStack(spacing:8){ Text("Sáng demi").font(f(11,.semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                GlowSlider(value:demiBrightnessBinding,color:.yellow,onChange:{sendLater("demi"){sendDemi()}})
                Text("\(Int(demiBrightnessBinding.wrappedValue))%").font(f(11,.bold)).foregroundStyle(.cyan).frame(width:34,alignment:.trailing) }
            Divider().background(.white.opacity(0.15))
            HStack(spacing:8){ Image(systemName:"headlight.high.beam.fill").font(f(13,.bold)).foregroundStyle(.white).shadow(color:.white,radius:5)
                VStack(alignment:.leading,spacing:0){ Text("ĐÈN PHA BI CẦU").font(f(12,.black)).foregroundStyle(.white)
                    Text(headlightOn ? "Đang chiếu thẳng ra trước" : "Đang tắt").font(f(11)).foregroundStyle(.white.opacity(0.6)) }
                Spacer(); Toggle("",isOn:$headlightOn).labelsHidden().tint(.cyan)
                    .onChange(of:headlightOn){ v in tap();send(ledIP,"/headlight?on=\(v ? 1:0)") } }
        })
        HStack(spacing:10){
            dirBtn("TRÁI","Xi nhan trái","arrow.left",.blue,selected==1){choose(1)}
            dirBtn("AUTO","Tự động","arrow.triangle.2.circlepath",.purple,auto){auto.toggle();tap();send(ledIP,auto ? "/set?m=27" : "/set?m=\(selected >= 0 ? selected : 26)")}
            dirBtn("PHẢI","Xi nhan phải","arrow.right",.blue,selected==2){choose(2)}
        }
        title("✨ Hiệu ứng LED","Chọn để chạy ngay")
        grid(Array(effects.prefix(8)))
        HStack(alignment:.top,spacing:10){
            sliderCard("☀ Độ sáng",$brightness,.yellow){sendLater("b"){send(ledIP,"/bright?b=\(Int(brightness))")}}
            sliderCard("⚡ Tốc độ",$speed,.cyan){sendLater("s"){send(ledIP,"/speed?s=\(Int(speed))")}}
        }
        HStack(spacing:10){
            actionBtn("⚠ Hazard","Xi nhan ưu tiên",.orange){choose(3)}
            actionBtn("⏻ TẮT LED","",.red){tap();selected = -1;send(ledIP,"/set?m=26")}
        }
    } }
    func dirBtn(_ t:String,_ sub:String,_ icon:String,_ c:Color,_ on:Bool,_ a:@escaping()->Void) -> some View {
        Button(action:a){ VStack(spacing:1){
            HStack(spacing:4){ Image(systemName:icon).font(f(12,.black)); Text(t).font(f(14,.black)) }.lineLimit(1).minimumScaleFactor(0.7)
            Text(sub).font(f(10,.medium)).opacity(0.85).lineLimit(1).minimumScaleFactor(0.65)
        }.frame(maxWidth:.infinity).frame(height:50).foregroundStyle(.white)
         .background(LinearGradient(colors:[c.opacity(on ? 0.95 : 0.45),Color.purple.opacity(on ? 0.85 : 0.35)],startPoint:.leading,endPoint:.trailing))
         .clipShape(RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(on ? Color.cyan : c.opacity(0.5),lineWidth:on ? 1.5 : 1))
         .shadow(color:on ? c.opacity(0.65) : .clear,radius:7) }
    }
    func actionBtn(_ t:String,_ sub:String,_ c:Color,_ a:@escaping()->Void) -> some View {
        Button(action:a){ VStack(spacing:0){ Text(t).font(f(13,.black)).lineLimit(1).minimumScaleFactor(0.7)
            if !sub.isEmpty{ Text(sub).font(f(10,.medium)).opacity(0.85).lineLimit(1) } }
            .frame(maxWidth:.infinity).frame(height:46).foregroundStyle(.white)
            .background(LinearGradient(colors:[c.opacity(0.9),c.opacity(0.45)],startPoint:.leading,endPoint:.trailing))
            .clipShape(RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(c.opacity(0.7)))
            .shadow(color:c.opacity(0.45),radius:6) }
    }
    var effectsView: some View { VStack(spacing:10){ title("✨ Tất cả hiệu ứng","20 chế độ"); grid(effects) } }
    func grid(_ list:[(Int,String,String)]) -> some View {
        LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:8){
            ForEach(Array(list.enumerated()),id:\.element.0){ i,e in
                Button{choose(e.0)}label:{ VStack(spacing:3){
                    Image(systemName:e.2).font(f(17,.bold)).foregroundStyle(selected==e.0 ? .white : neon[i % neon.count])
                        .shadow(color:neon[i % neon.count].opacity(0.8),radius:5)
                    Text(e.1).font(f(10,.semibold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.75)
                    if selected==e.0{ Text("Đang chạy ✓").font(f(9,.bold)).foregroundStyle(.cyan).lineLimit(1).minimumScaleFactor(0.7) }
                }.padding(.horizontal,3).frame(maxWidth:.infinity).frame(height:70).foregroundStyle(.white)
                 .background(selected==e.0 ? AnyShapeStyle(grad) : AnyShapeStyle(Color.white.opacity(0.055)))
                 .clipShape(RoundedRectangle(cornerRadius:14))
                 .overlay(RoundedRectangle(cornerRadius:14).stroke(selected==e.0 ? Color.cyan : Color.white.opacity(0.14),lineWidth:selected==e.0 ? 1.5 : 1))
                 .shadow(color:selected==e.0 ? .purple.opacity(0.75) : .clear,radius:8) }
            }
        }
    }
    var screenPreview:String{ switch screenMode{case 0:return "STOP";case 1:return "<<<";case 2:return ">>>";case 3:return "⚠";case 4:return "ERA";default:return customText.isEmpty ? "ERA GLOW":customText} }
    var screenPreviewColor:Color{ switch screenMode{case 0:return .red;case 1,2,3:return .orange;case 4:return .purple;default:return .cyan} }
    func stopLogo(_ size: CGFloat) -> some View {
        ZStack{
            VStack(spacing:size*0.16){
                Capsule().fill(LinearGradient(colors:[.clear,.red,.orange],startPoint:.leading,endPoint:.trailing))
                    .frame(width:size*4.6,height:max(2,size*0.045)).offset(x:-size*0.35)
                Capsule().fill(LinearGradient(colors:[.clear,.red.opacity(0.85),.clear],startPoint:.leading,endPoint:.trailing))
                    .frame(width:size*5.2,height:max(2,size*0.035))
                Capsule().fill(LinearGradient(colors:[.orange,.red,.clear],startPoint:.leading,endPoint:.trailing))
                    .frame(width:size*4.6,height:max(2,size*0.045)).offset(x:size*0.35)
            }
            Text("STOP").font(.system(size:size,weight:.black,design:.rounded)).italic()
                .foregroundStyle(Color(red:0.35,green:0,blue:0)).offset(x:size*0.045,y:size*0.055)
            Text("STOP").font(.system(size:size,weight:.black,design:.rounded)).italic()
                .foregroundStyle(LinearGradient(colors:[Color(red:1,green:0.75,blue:0.45),.red,Color(red:0.55,green:0,blue:0.05)],startPoint:.top,endPoint:.bottom))
                .shadow(color:.red,radius:size*0.16).shadow(color:.orange.opacity(0.75),radius:size*0.30)
            Text("STOP").font(.system(size:size,weight:.black,design:.rounded)).italic()
                .foregroundStyle(LinearGradient(colors:[.white.opacity(0.85),.clear,.clear],startPoint:.top,endPoint:.center))
                .offset(y:-size*0.02)
        }.lineLimit(1)
    }
    func eraLogo(_ size: CGFloat) -> some View {
        ZStack{
            Ellipse().stroke(LinearGradient(colors:[.purple,.pink,.orange],startPoint:.leading,endPoint:.trailing),lineWidth:max(2,size*0.07))
                .frame(width:size*2.9,height:size*0.95).rotationEffect(.degrees(-11))
                .shadow(color:.purple,radius:size*0.16)
            Text("ERA").font(.system(size:size,weight:.black,design:.rounded)).italic()
                .foregroundStyle(Color(red:0.20,green:0,blue:0.35)).offset(x:size*0.04,y:size*0.05)
            Text("ERA").font(.system(size:size,weight:.black,design:.rounded)).italic()
                .foregroundStyle(LinearGradient(colors:[Color(red:0.65,green:0.45,blue:1),.pink,.orange],startPoint:.leading,endPoint:.trailing))
                .shadow(color:.purple,radius:size*0.18).shadow(color:.pink.opacity(0.65),radius:size*0.32)
            Text("E1").font(.system(size:size*0.42,weight:.black,design:.rounded)).italic()
                .foregroundStyle(LinearGradient(colors:[.white,.cyan],startPoint:.top,endPoint:.bottom))
                .shadow(color:.cyan,radius:size*0.12)
                .offset(x:size*1.18,y:size*0.34)
        }.lineLimit(1)
    }
    func screenMini(_ i:Int) -> some View {
        ZStack{
            if i==0 { stopLogo(19) }
            else if i==4 { eraLogo(17) }
            else {
                Text(i==1 ? "<<<" : i==2 ? ">>>" : i==3 ? "• •" : "ERA GLOW »")
                    .font(.system(size:15,weight:.black,design:.rounded)).italic()
                    .foregroundStyle(i==5 ? Color.white : Color.orange)
                    .shadow(color:.orange,radius:6).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth:.infinity).frame(height:42).background(.black.opacity(0.75))
        .clipShape(RoundedRectangle(cornerRadius:10))
    }
    var screenView: some View { VStack(spacing:10){
        HStack(alignment:.top){
            VStack(alignment:.leading,spacing:2){
                Text("Màn hình").font(f(24,.black)).foregroundStyle(.white)
                Capsule().fill(grad).frame(width:54,height:3)
            }
            Spacer()
            VStack(alignment:.trailing,spacing:3){
                Text("4.3 inch • Xe máy").font(f(11,.medium)).foregroundStyle(.white.opacity(0.65))
                Text("800 x 480 • 16:9").font(f(10,.bold)).foregroundStyle(.cyan)
                    .padding(.horizontal,7).frame(height:20).background(.purple.opacity(0.35)).clipShape(Capsule())
            }
        }
        ZStack{
            RoundedRectangle(cornerRadius:18).fill(.black.opacity(0.88)).frame(height:190)
            RoundedRectangle(cornerRadius:18).stroke(LinearGradient(colors:[.purple.opacity(0.7),.orange.opacity(0.55)],startPoint:.leading,endPoint:.trailing))
            VStack(spacing:4){
                HStack{ Text("XEM TRƯỚC TRỰC TIẾP").font(f(10,.black)).foregroundStyle(.white.opacity(0.8))
                    Circle().fill(.red).frame(width:6,height:6); Text("LIVE").font(f(10,.black)).foregroundStyle(.red); Spacer()
                    Text(screenConnected ? "Đã kết nối" : "Chưa kết nối").font(f(10,.bold)).foregroundStyle(screenConnected ? .green : .red) }
                TimelineView(.animation){ timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate * screenSpeed
                    Group{
                        if screenMode==0 { stopLogo(62) }
                        else if screenMode==4 { eraLogo(56) }
                        else {
                            Text(screenPreview)
                                .font(.system(size:46,weight:.black,design:.rounded)).italic()
                                .foregroundStyle(screenPreviewColor)
                                .shadow(color:screenPreviewColor,radius:14).shadow(color:screenPreviewColor.opacity(0.7),radius:26)
                                .lineLimit(1).minimumScaleFactor(0.35)
                        }
                    }
                    .opacity(screenMode==3 ? (Int(t*2)%2==0 ? 1 : 0.25) : screenMode==0 ? 0.82 + 0.18*sin(t*3) : 1)
                    .scaleEffect(screenMode==0 ? 1 + 0.025*sin(t*3) : 1)
                    .offset(x: screenMode==5 ? 150 - CGFloat((t*70).truncatingRemainder(dividingBy:300)) : (screenMode==1 || screenMode==2) ? CGFloat(sin(t*4)*10) * (screenMode==1 ? -1 : 1) : 0)
                    .frame(maxWidth:.infinity).frame(height:104)
                }.clipped()
                HStack{ Text("▣ 4.3\" • 800x480").font(f(10,.semibold)).foregroundStyle(.white.opacity(0.75))
                    Spacer(); Text("16:9").font(f(10,.bold)).foregroundStyle(.white.opacity(0.75))
                    Text("☀ \(Int(screenBrightness))%").font(f(10,.bold)).foregroundStyle(.orange) }
            }.padding(12)
        }
        title("Hiệu ứng hiển thị","Chỉnh sửa ›")
        LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:3),spacing:8){
            ForEach(Array(screenModes.enumerated()),id:\.offset){ i,n in
                Button{tap();screenMode=i;send(screenIP,"/screen/set?m=\(i)")}label:{
                    VStack(alignment:.leading,spacing:5){
                        screenMini(i)
                        Text(n).font(f(12,.bold)).lineLimit(1).minimumScaleFactor(0.7)
                        Text(screenMode==i ? "● Đang phát" : " ").font(f(10,.semibold)).foregroundStyle(.cyan).lineLimit(1)
                    }.padding(7).frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(.white)
                    .background(screenMode==i ? AnyShapeStyle(LinearGradient(colors:[.purple.opacity(0.75),.pink.opacity(0.45)],startPoint:.topLeading,endPoint:.bottomTrailing)) : AnyShapeStyle(Color.white.opacity(0.055)))
                    .clipShape(RoundedRectangle(cornerRadius:14))
                    .overlay(RoundedRectangle(cornerRadius:14).stroke(screenMode==i ? Color.purple : Color.white.opacity(0.14),lineWidth:screenMode==i ? 1.5 : 1))
                    .shadow(color:screenMode==i ? .purple.opacity(0.7) : .clear,radius:7) } }
        }
        card(VStack(spacing:8){
            HStack{ Text("☀ Độ sáng màn hình").font(f(13,.bold)).foregroundStyle(.white); Spacer()
                Text("\(Int(screenBrightness))%").font(f(12,.black)).foregroundStyle(.white)
                    .padding(.horizontal,9).frame(height:24)
                    .background(LinearGradient(colors:[.purple,.orange],startPoint:.leading,endPoint:.trailing)).clipShape(Capsule()) }
            GlowSlider(value:$screenBrightness,color:.orange,onChange:{brightnessPreset=3;sendLater("sb"){send(screenIP,"/screen/bright?b=\(Int(screenBrightness))")}})
            HStack(spacing:7){
                ForEach(Array(["☀ Ban ngày","☾ Ban đêm","◐ Tự động","Tùy chỉnh"].enumerated()),id:\.offset){ i,n in
                    Button{tap();brightnessPreset=i
                        if i==0{screenBrightness=100}else if i==1{screenBrightness=35}else if i==2{screenBrightness=75}
                        if i<3{send(screenIP,"/screen/bright?b=\(Int(screenBrightness))")}
                    }label:{ Text(n).font(f(11,.bold)).lineLimit(1).minimumScaleFactor(0.65)
                        .frame(maxWidth:.infinity).frame(height:34).foregroundStyle(.white)
                        .background(brightnessPreset==i ? AnyShapeStyle(LinearGradient(colors:[.purple,.pink],startPoint:.leading,endPoint:.trailing)) : AnyShapeStyle(Color.white.opacity(0.07)))
                        .clipShape(Capsule()) } }
            }
        })
        card(VStack(spacing:8){
            HStack{ Text("◷ Tốc độ animation").font(f(13,.bold)).foregroundStyle(.white); Spacer()
                Text(String(format:"%.1fx",screenSpeed)).font(f(12,.black)).foregroundStyle(.white)
                    .padding(.horizontal,9).frame(height:24).background(.purple.opacity(0.8)).clipShape(Capsule()) }
            GlowSlider(value:Binding(get:{(screenSpeed-0.5)/1.5*100},set:{screenSpeed=0.5+$0/100*1.5}),color:.purple,
                       onChange:{sendLater("ss"){send(screenIP,"/screen/speed?x=\(String(format:"%.2f",screenSpeed))")}})
            HStack(spacing:7){
                ForEach([0.5,1.0,1.5,2.0],id:\.self){ v in
                    Button{tap();screenSpeed=v;send(screenIP,"/screen/speed?x=\(String(format:"%.2f",v))")}label:{
                        Text(String(format:"%.1fx",v)).font(f(12,.bold))
                        .frame(maxWidth:.infinity).frame(height:34).foregroundStyle(.white)
                        .background(abs(screenSpeed-v)<0.01 ? AnyShapeStyle(Color.purple) : AnyShapeStyle(Color.white.opacity(0.07)))
                        .clipShape(RoundedRectangle(cornerRadius:10)) } }
            }
        })
        card(VStack(alignment:.leading,spacing:8){
            HStack{ Text("T").font(f(15,.black)).foregroundStyle(.white)
                    .frame(width:38,height:38).background(.purple.opacity(0.75)).clipShape(RoundedRectangle(cornerRadius:10))
                VStack(alignment:.leading,spacing:1){ Text("Nội dung chữ chạy").font(f(13,.bold)).foregroundStyle(.white)
                    Text("Tối đa 12 ký tự • Hỗ trợ tiếng Việt").font(f(10)).foregroundStyle(.white.opacity(0.55)) }
                Spacer() }
            HStack(spacing:8){
                TextField("ERA GLOW",text:$customText).font(f(14,.semibold)).padding(.horizontal,10).frame(height:40)
                    .background(.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius:10)).foregroundStyle(.white)
                ColorPicker("",selection:$textColor).labelsHidden().frame(width:44)
            }
        })
        card(VStack(spacing:10){
            HStack{ Image(systemName:"arrow.left.arrow.right").foregroundStyle(.white)
                    .frame(width:38,height:38).background(.purple.opacity(0.75)).clipShape(RoundedRectangle(cornerRadius:10))
                VStack(alignment:.leading,spacing:1){ Text("Đồng bộ xi nhan").font(f(13,.bold)).foregroundStyle(.white)
                    Text("Tự động nhấp nháy khi bấm xi nhan trên xe").font(f(10)).foregroundStyle(.white.opacity(0.55)).lineLimit(1).minimumScaleFactor(0.7) }
                Spacer()
                Toggle("",isOn:$syncTurn).labelsHidden().tint(.purple)
                    .onChange(of:syncTurn){ v in tap();followLeft=v;followRight=v;followHazard=v
                        send(screenIP,"/screen/follow?left=\(v ? 1:0)&right=\(v ? 1:0)&hazard=\(v ? 1:0)") } }
            if syncTurn {
                followToggle("⬅ Trái - Hiện mũi tên trái",$followLeft,"left")
                followToggle("➡ Phải - Hiện mũi tên phải",$followRight,"right")
                followToggle("⚠ Hazard - Hiện cảnh báo",$followHazard,"hazard")
                followToggle("🛑 Phanh - Hiện STOP",$followBrake,"brake")
            }
        })
        Button{tap()
            send(screenIP,"/screen/set?m=\(screenMode)")
            send(screenIP,"/screen/bright?b=\(Int(screenBrightness))")
            send(screenIP,"/screen/speed?x=\(String(format:"%.2f",screenSpeed))")
            if screenMode==5{ let c=hex(textColor);let t=customText.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? ""
                send(screenIP,"/screen/text?t=\(t)&c=\(c)") }
        }label:{
            Text("⬇  Lưu & Đẩy xuống màn hình 4.3\"").font(f(15,.black)).lineLimit(1).minimumScaleFactor(0.7)
            .frame(maxWidth:.infinity).frame(height:52).foregroundStyle(.white)
            .background(LinearGradient(colors:[.purple,.pink,.orange],startPoint:.leading,endPoint:.trailing))
            .clipShape(RoundedRectangle(cornerRadius:15)).shadow(color:.purple.opacity(0.65),radius:9) }
        Text("Cập nhật qua WiFi • ~2 giây").font(f(11,.medium)).foregroundStyle(.white.opacity(0.55))
        Picker("Hướng màn hình",selection:$landscape){Text("Ngang").tag(true);Text("Dọc").tag(false)}
            .pickerStyle(.segmented).onChange(of:landscape){ v in tap();send(screenIP,"/screen/rotate?landscape=\(v ? 1:0)") }
    } }
    func followToggle(_ t:String,_ b:Binding<Bool>,_ k:String) -> some View {
        Toggle(t,isOn:b).font(f(12,.semibold)).foregroundStyle(.white).tint(.cyan)
            .onChange(of:b.wrappedValue){ v in tap();send(screenIP,"/screen/follow?\(k)=\(v ? 1:0)") }
    }
    var connectView: some View { VStack(spacing:10){
        title("📶 Kết nối")
        ipCard("💡 LED IP",$ledIP,"192.168.4.1",connected){ping()}
        ipCard("🖥 Màn hình IP",$screenIP,"192.168.4.2",screenConnected){pingScreen()}
    } }
    func ipCard(_ t:String,_ ip:Binding<String>,_ ph:String,_ ok:Bool,_ test:@escaping()->Void) -> some View {
        card(VStack(alignment:.leading,spacing:8){
            HStack{ Text(t).font(f(13,.bold)).foregroundStyle(.white); Spacer()
                Circle().fill(ok ? Color.green : Color.red).frame(width:9,height:9).shadow(color:ok ? .green : .red,radius:5)
                Text(ok ? "OK" : "Chưa kết nối").font(f(11,.bold)).foregroundStyle(ok ? .green : .red).lineLimit(1) }
            TextField(ph,text:ip).font(f(14,.semibold)).keyboardType(.decimalPad).autocorrectionDisabled()
                .padding(.horizontal,10).frame(height:40).background(.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius:10)).foregroundStyle(.white)
            Button{tap();test()}label:{ Text("Test kết nối").font(f(12,.black)).frame(maxWidth:.infinity).frame(height:38)
                .foregroundStyle(.white).background(grad).clipShape(RoundedRectangle(cornerRadius:11)) }
        })
    }
    var settingsView: some View { VStack(spacing:10){
        title("⚙ Cài đặt")
        card(VStack(spacing:12){
            Toggle("Rung khi chạm (Haptic)",isOn:$haptic).font(f(13,.semibold)).foregroundStyle(.white).tint(.cyan)
            Divider().background(.white.opacity(0.15))
            Toggle("Switchback (tắt demi khi xi nhan)",isOn:$switchback).font(f(13,.semibold)).foregroundStyle(.white).tint(.cyan)
                .onChange(of:switchback){ v in send(ledIP,"/switchback?on=\(v ? 1:0)") }
            Divider().background(.white.opacity(0.15))
            HStack{ Image(systemName:"scooter").foregroundStyle(.cyan); Text("ERA GLOW • ESP8266 / ESP32").font(f(11,.medium)).foregroundStyle(.white.opacity(0.6)).lineLimit(1); Spacer() }
        })
        card(VStack(spacing:8){
            HStack(spacing:8){ Image(systemName:"info.circle.fill").foregroundStyle(.cyan)
                Text("ABOUT").font(f(13,.black)).foregroundStyle(.white); Spacer() }
            VStack(spacing:2){
                Text("Designed & Created by").font(f(11,.medium)).foregroundStyle(.white.opacity(0.6))
                Text("META & VY.IT").font(f(18,.black))
                    .foregroundStyle(LinearGradient(colors:[.white,.cyan],startPoint:.leading,endPoint:.trailing))
            }.frame(maxWidth:.infinity)
            Divider().background(.white.opacity(0.15))
            HStack{ Text("Version").font(f(12,.semibold)).foregroundStyle(.white.opacity(0.75)); Spacer()
                Text("1.3.1").font(f(12,.black)).foregroundStyle(.cyan) }
            HStack{ Text("Bản test").font(f(12,.semibold)).foregroundStyle(.white.opacity(0.75)); Spacer()
                Text("STOP + ERA E1 logo").font(f(11,.medium)).foregroundStyle(.white.opacity(0.55)).lineLimit(1) }
        })
    } }
    func sliderCard(_ t:String,_ v:Binding<Double>,_ c:Color,_ a:@escaping()->Void) -> some View {
        card(VStack(spacing:4){
            HStack(spacing:4){ Text(t).font(f(11,.bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7); Spacer(minLength:2)
                Text("\(Int(v.wrappedValue))%").font(f(11,.black)).foregroundStyle(c) }
            GlowSlider(value:v,color:c,onChange:a)
        })
    }
    func tap(){ if haptic{UIImpactFeedbackGenerator(style:.medium).impactOccurred()} }
    func choose(_ id:Int){ tap();selected=id;send(ledIP,"/set?m=\(id)") }
    func sendDemi(){
        tap()
        let zone = demiZone == 0 ? "v" : "middle"
        send(ledIP,"/demi?zone=\(zone)&on=\(demiOnBinding.wrappedValue ? 1:0)&color=\(demiColorBinding.wrappedValue)&style=\(demiStyleBinding.wrappedValue)&brightness=\(Int(demiBrightnessBinding.wrappedValue))")
    }
    func send(_ ip:String,_ path:String){
        guard let u=URL(string:"http://\(ip)\(path)") else{return}
        var r=URLRequest(url:u);r.timeoutInterval=2;r.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with:r){_,resp,_ in
            // ESP có trả lời là đã nối được, kể cả 404
            if resp is HTTPURLResponse {
                DispatchQueue.main.async{
                    if ip == ledIP { connected = true; pingFails = 0 }
                    if ip == screenIP { screenConnected = true; screenPingFails = 0 }
                }
            }
        }.resume()
    }
    func sendLater(_ k:String,_ a:@escaping()->Void){ work[k]?.cancel(); let w=DispatchWorkItem{ a() }; work[k]=w; DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:w) }
    func ping(){
        guard let u=URL(string:"http://\(ledIP)/ping") else{return}
        var r=URLRequest(url:u);r.timeoutInterval=2;r.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{
            if resp is HTTPURLResponse { connected = true; pingFails = 0 }
            else { pingFails += 1; if pingFails >= 2 { connected = false } }
        }}.resume()
    }
    func pingScreen(){
        guard let u=URL(string:"http://\(screenIP)/ping") else{return}
        var r=URLRequest(url:u);r.timeoutInterval=2;r.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{
            if resp is HTTPURLResponse { screenConnected = true; screenPingFails = 0 }
            else { screenPingFails += 1; if screenPingFails >= 2 { screenConnected = false } }
        }}.resume()
    }
    func tick(){ let fmt=DateFormatter();fmt.dateFormat="HH:mm";clock=fmt.string(from:Date()) }
    func hex(_ c:Color)->String{ let u=UIColor(c);var r:CGFloat=0,g:CGFloat=0,b:CGFloat=0,a:CGFloat=0;u.getRed(&r,green:&g,blue:&b,alpha:&a);return String(format:"%02X%02X%02X",Int(r*255),Int(g*255),Int(b*255)) }
}

struct GlowSlider: View {
    @Binding var value: Double
    var color: Color = .cyan
    var onChange: () -> Void = {}
    var body: some View {
        GeometryReader { geo in
            let w = max(geo.size.width, 1)
            let frac = CGFloat(min(max(value, 0), 100) / 100)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12)).frame(height: 6)
                Capsule().fill(LinearGradient(colors: [color, .purple, .pink], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(6, w * frac), height: 6)
                    .shadow(color: color.opacity(0.85), radius: 6)
                Circle().fill(Color.white).frame(width: 20, height: 20)
                    .overlay(Circle().stroke(color, lineWidth: 3))
                    .shadow(color: color.opacity(0.9), radius: 7)
                    .offset(x: min(max(w * frac - 10, 0), max(w - 20, 0)))
            }
            .frame(height: 28)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                let f = min(max(g.location.x / w, 0), 1)
                value = Double(f) * 100
                onChange()
            })
        }.frame(height: 28)
    }
}
