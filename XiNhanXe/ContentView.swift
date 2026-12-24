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
    @State private var selected = 19
    @State private var auto = true
    @State private var brightness = 85.0
    @State private var speed = 60.0
    @State private var demiOn = true
    @State private var demiColor = 0
    @State private var demiStyle = 0
    @State private var demiBrightness = 80.0
    @State private var screenMode = 0
    @State private var customText = "STOP"
    @State private var textColor = Color.red
    @State private var followLeft = true
    @State private var followRight = true
    @State private var followHazard = false
    @State private var followBrake = false
    @State private var screenBrightness = 75.0
    @State private var landscape = true
    @State private var clock = ""
    @State private var work: [String: DispatchWorkItem] = [:]
    let effects: [(Int,String,String)] = [(19,"Chạy đuổi cầu vồng","rainbow"),(5,"Rainbow","rainbow"),(4,"Đuổi 2 bên","arrow.left.and.right"),(6,"Sao băng","sparkles"),(7,"Police","light.beacon.max"),(8,"Thở vàng","waveform"),(15,"Lửa chạy","flame"),(18,"Tim đập","heart"),(0,"Đuổi xen kẽ","shuffle"),(1,"Xi nhan trái","arrow.left"),(2,"Xi nhan phải","arrow.right"),(3,"Hazard","exclamationmark.triangle"),(9,"Đỏ xanh","circle.lefthalf.filled"),(10,"Sóng tím","water.waves"),(11,"Knight Rider","minus"),(12,"Lấp đầy","rectangle.fill"),(13,"Giữa ra","arrow.up.left.and.arrow.down.right"),(14,"Vào giữa","arrow.down.right.and.arrow.up.left"),(16,"Matrix","terminal"),(17,"Nhấp nháy","star")]
    let screenModes = ["STOP","Logo","DARK MODE","Video","Chữ chạy","Đồng hồ"]
    let neon: [Color] = [.cyan,.pink,.orange,.yellow,.red,.purple,.green,.mint,.blue,.indigo,.teal,.orange,.pink,.purple,.red,.cyan,.green,.yellow,.mint,.white]
    var selectedName: String { effects.first{$0.0==selected}?.1 ?? "Tắt" }
    func f(_ s: CGFloat, _ w: Font.Weight = .regular) -> Font { .system(size: s, weight: w, design: .rounded) }
    var grad: LinearGradient { LinearGradient(colors: [.purple,.cyan], startPoint: .topLeading, endPoint: .bottomTrailing) }
    var body: some View {
        TabView(selection: $tab) {
            page(control).tabItem{Label("Điều khiển",systemImage:"scooter")}.tag(0)
            page(effectsView).tabItem{Label("Hiệu ứng",systemImage:"sparkles")}.tag(1)
            page(screenView).tabItem{Label("Màn hình",systemImage:"display")}.tag(2)
            page(connectView).tabItem{Label("Kết nối",systemImage:"wifi")}.tag(3)
            page(settingsView).tabItem{Label("Cài đặt",systemImage:"gearshape")}.tag(4)
        }.preferredColorScheme(.dark).tint(.cyan)
        .onAppear{ Timer.scheduledTimer(withTimeInterval:3,repeats:true){_ in ping(); tick()}; ping(); tick() }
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
    var control: some View { VStack(spacing:10){
        ZStack(alignment:.bottomLeading){
            Image("bike").resizable().scaledToFill().frame(maxWidth:.infinity).frame(height:168).clipped()
            LinearGradient(colors:[.clear,.black.opacity(0.55)],startPoint:.center,endPoint:.bottom)
            HStack(spacing:5){ Text("🌈").font(f(12)); Text("LED đang chạy:").font(f(12,.medium)).foregroundStyle(.white)
                Text(selectedName).font(f(12,.bold)).foregroundStyle(.cyan) }
                .lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal,10).frame(height:30)
                .background(.black.opacity(0.55)).clipShape(Capsule()).overlay(Capsule().stroke(.cyan.opacity(0.5))).padding(10)
        }.frame(height:168).clipShape(RoundedRectangle(cornerRadius:18))
         .overlay(RoundedRectangle(cornerRadius:18).stroke(LinearGradient(colors:[.cyan.opacity(0.65),.purple.opacity(0.65)],startPoint:.topLeading,endPoint:.bottomTrailing)))
         .shadow(color:.purple.opacity(0.35),radius:10,y:4)
        card(VStack(alignment:.leading,spacing:8){
            HStack(spacing:8){ Image(systemName:"lightbulb.fill").font(f(14,.bold)).foregroundStyle(.yellow).shadow(color:.yellow,radius:5)
                VStack(alignment:.leading,spacing:0){ Text("DEMI").font(f(14,.black)).foregroundStyle(.white); Text("Đèn demi xe").font(f(11)).foregroundStyle(.white.opacity(0.6)) }
                Spacer(); Toggle("",isOn:$demiOn).labelsHidden().tint(.cyan).onChange(of:demiOn){_ in sendDemi()} }
            Picker("",selection:$demiColor){Text("Trắng").tag(0);Text("Xanh băng").tag(1);Text("Tím").tag(2);Text("Rainbow").tag(3)}
                .pickerStyle(.segmented).onChange(of:demiColor){_ in sendDemi()}
            Picker("",selection:$demiStyle){Text("Cố định").tag(0);Text("Thở nhẹ").tag(1);Text("Chạy chậm").tag(2)}
                .pickerStyle(.segmented).onChange(of:demiStyle){_ in sendDemi()}
            HStack(spacing:8){ Text("Sáng demi").font(f(11,.semibold)).foregroundStyle(.white.opacity(0.85)).lineLimit(1)
                GlowSlider(value:$demiBrightness,color:.yellow,onChange:{sendLater("demi"){sendDemi()}})
                Text("\(Int(demiBrightness))%").font(f(11,.bold)).foregroundStyle(.cyan).frame(width:34,alignment:.trailing) }
        })
        HStack(spacing:10){
            dirBtn("TRÁI","Xi nhan trái","arrow.left",.blue,selected==1){choose(1)}
            dirBtn("AUTO","Tự động","arrow.triangle.2.circlepath",.purple,auto){auto.toggle();tap();send(ledIP,auto ? "/set?m=27" : "/set?m=\(selected >= 0 ? selected : 26)")}
            dirBtn("PHẢI","Xi nhan phải","arrow.right",.blue,selected==2){choose(2)}
        }
        title("✨ Hiệu ứng LED","Chọn để chạy ngay")
        grid(Array(effects.prefix(8)))
        HStack(alignment:.top,spacing:10){
            sliderCard("☀️ Độ sáng",$brightness,.yellow){sendLater("b"){send(ledIP,"/bright?b=\(Int(brightness))")}}
            sliderCard("⚡ Tốc độ",$speed,.cyan){sendLater("s"){send(ledIP,"/speed?s=\(Int(speed))")}}
        }
        HStack(spacing:10){
            actionBtn("⚠️ Hazard","Xi nhan ưu tiên",.orange){choose(3)}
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
                }.padding(.horizontal,3).frame(maxWidth:.infinity).frame(height:62).foregroundStyle(.white)
                 .background(selected==e.0 ? AnyShapeStyle(grad) : AnyShapeStyle(Color.white.opacity(0.055)))
                 .clipShape(RoundedRectangle(cornerRadius:14))
                 .overlay(RoundedRectangle(cornerRadius:14).stroke(selected==e.0 ? Color.cyan : Color.white.opacity(0.14),lineWidth:selected==e.0 ? 1.5 : 1))
                 .shadow(color:selected==e.0 ? .purple.opacity(0.75) : .clear,radius:8) }
            }
        }
    }
    var screenPreview:String{ switch screenMode{case 0:return "STOP";case 1:return "DAT.BIKE";case 2:return "DARK MODE";case 3:return "VIDEO";case 4:return customText.isEmpty ? "Chữ chạy":customText;default:return clock} }
    var screenView: some View { VStack(spacing:10){
        title("🖥️ Màn hình ESP",screenConnected ? "Đã kết nối" : "Chưa kết nối")
        ZStack{ RoundedRectangle(cornerRadius:18).fill(.black.opacity(0.85)).frame(height:142)
            RoundedRectangle(cornerRadius:18).stroke(LinearGradient(colors:[.red.opacity(0.7),.purple.opacity(0.7)],startPoint:.leading,endPoint:.trailing))
            Text(screenPreview).font(.system(size:36,weight:.black,design:.rounded)).foregroundStyle(screenMode==0 ? .red : .cyan)
                .shadow(color:screenMode==0 ? .red : .cyan,radius:10).lineLimit(1).minimumScaleFactor(0.4).padding(.horizontal,10) }
        Text("Đang hiển thị: \(screenModes[screenMode])").font(f(12,.semibold)).foregroundStyle(.cyan).lineLimit(1)
        LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:3),spacing:8){
            ForEach(Array(screenModes.enumerated()),id:\.offset){ i,n in
                Button{tap();screenMode=i;send(screenIP,"/screen/set?m=\(i)")}label:{
                    Text(n).font(f(12,.bold)).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7)
                    .frame(maxWidth:.infinity).frame(height:50).foregroundStyle(.white)
                    .background(screenMode==i ? AnyShapeStyle(grad) : AnyShapeStyle(Color.white.opacity(0.055)))
                    .clipShape(RoundedRectangle(cornerRadius:14))
                    .overlay(RoundedRectangle(cornerRadius:14).stroke(screenMode==i ? Color.cyan : Color.white.opacity(0.14)))
                    .shadow(color:screenMode==i ? .purple.opacity(0.7) : .clear,radius:7) } }
        }
        card(VStack(spacing:8){
            TextField("Chữ tùy chỉnh",text:$customText).font(f(13)).padding(.horizontal,10).frame(height:38)
                .background(.white.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius:10)).foregroundStyle(.white)
            ColorPicker("Màu chữ",selection:$textColor).font(f(13,.semibold)).foregroundStyle(.white)
            Button{tap();screenMode=4;let c=hex(textColor);let t=customText.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? "";send(screenIP,"/screen/text?t=\(t)&c=\(c)")}label:{
                Text("HIỂN THỊ CHỮ").font(f(13,.black)).frame(maxWidth:.infinity).frame(height:42).foregroundStyle(.white)
                .background(grad).clipShape(RoundedRectangle(cornerRadius:12)).shadow(color:.purple.opacity(0.6),radius:7) }
        })
        card(VStack(spacing:8){
            followToggle("⬅️ Trái - Hiện mũi tên trái",$followLeft,"left")
            followToggle("➡️ Phải - Hiện mũi tên phải",$followRight,"right")
            followToggle("⚠️ Hazard - Hiện cảnh báo",$followHazard,"hazard")
            followToggle("🛑 Phanh - Hiện STOP",$followBrake,"brake")
        })
        sliderCard("☀️ Độ sáng màn hình",$screenBrightness,.cyan){sendLater("sb"){send(screenIP,"/screen/bright?b=\(Int(screenBrightness))")}}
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
        ipCard("🖥️ Màn hình IP",$screenIP,"192.168.4.2",screenConnected){pingScreen()}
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
        title("⚙️ Cài đặt")
        card(VStack(spacing:12){
            Toggle("Rung khi chạm (Haptic)",isOn:$haptic).font(f(13,.semibold)).foregroundStyle(.white).tint(.cyan)
            Divider().background(.white.opacity(0.15))
            Toggle("Switchback (tắt demi khi xi nhan)",isOn:$switchback).font(f(13,.semibold)).foregroundStyle(.white).tint(.cyan)
                .onChange(of:switchback){ v in send(ledIP,"/switchback?on=\(v ? 1:0)") }
            Divider().background(.white.opacity(0.15))
            HStack{ Image(systemName:"scooter").foregroundStyle(.cyan); Text("ERA GLOW • ESP8266 / ESP32").font(f(11,.medium)).foregroundStyle(.white.opacity(0.6)).lineLimit(1); Spacer() }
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
    func sendDemi(){ tap();send(ledIP,"/demi?on=\(demiOn ? 1:0)&color=\(demiColor)&style=\(demiStyle)&brightness=\(Int(demiBrightness))") }
    func send(_ ip:String,_ path:String){ guard let u=URL(string:"http://\(ip)\(path)") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r).resume() }
    func sendLater(_ k:String,_ a:@escaping()->Void){ work[k]?.cancel(); let w=DispatchWorkItem{ a() }; work[k]=w; DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:w) }
    func ping(){ guard let u=URL(string:"http://\(ledIP)/ping") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{connected=(resp as? HTTPURLResponse)?.statusCode==200}}.resume() }
    func pingScreen(){ guard let u=URL(string:"http://\(screenIP)/ping") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{screenConnected=(resp as? HTTPURLResponse)?.statusCode==200}}.resume() }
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
