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
    var selectedName: String { effects.first{$0.0==selected}?.1 ?? "Tắt" }
    var body: some View {
        TabView(selection:$tab){
            page(control).tabItem{Label("Điều khiển",systemImage:"scooter")}.tag(0)
            page(effectsView).tabItem{Label("Hiệu ứng",systemImage:"star")}.tag(1)
            page(screenView).tabItem{Label("Màn hình",systemImage:"display")}.tag(2)
            page(connectView).tabItem{Label("Kết nối",systemImage:"wifi")}.tag(3)
            page(settingsView).tabItem{Label("Cài đặt",systemImage:"gearshape")}.tag(4)
        }.preferredColorScheme(.dark).tint(.cyan)
        .onAppear{ Timer.scheduledTimer(withTimeInterval:3,repeats:true){_ in ping(); tick()}; ping(); tick() }
    }
    func page<V:View>(_ v:V)->some View{ ZStack{ LinearGradient(colors:[Color(red:0,green:0.02,blue:0.12),Color(red:0,green:0.05,blue:0.25),.black],startPoint:.top,endPoint:.bottom).ignoresSafeArea(); ScrollView{ VStack(spacing:14){header;status;v}.padding() } } }
    var header:some View{ HStack{ Image(systemName:"scooter").font(.largeTitle).foregroundStyle(.cyan); VStack(alignment:.leading){Text("ERA GLOW").font(.largeTitle.bold()).foregroundStyle(.white);Text("Điều khiển LED xe • ESP8266").foregroundStyle(.blue)}; Spacer(); Button{tab=4}label:{Image(systemName:"gearshape").foregroundStyle(.white)} } }
    var status:some View{ HStack{ Circle().fill(connected ? .green:.red).frame(width:12,height:12); Image(systemName:"wifi").foregroundStyle(.cyan); Text(connected ? "Đã kết nối":"Chưa kết nối").bold().foregroundStyle(.white); Text("XI_NHAN_XE • \(ledIP)").foregroundStyle(.gray); Spacer() }.padding().background(.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius:14)) }
    func card<V:View>(_ v:V)->some View{ v.padding().background(.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).stroke(.cyan.opacity(0.4))) }
    var control:some View{ VStack(spacing:14){
        ZStack(alignment:.bottomLeading){ Image("bike").resizable().scaledToFit().frame(maxWidth:.infinity).background(Color.blue.opacity(0.15)).clipShape(RoundedRectangle(cornerRadius:16)); Text("🌈 LED đang chạy: \(selectedName)").foregroundStyle(.cyan).padding(8).background(.black.opacity(0.6)).clipShape(Capsule()).padding(8) }
        card(VStack(alignment:.leading,spacing:10){ Toggle(isOn:$demiOn){VStack(alignment:.leading){Text("DEMI").bold().foregroundStyle(.white);Text("Đèn demi xe").foregroundStyle(.gray)}}.onChange(of:demiOn){_ in sendDemi()}
            Text("Màu demi").foregroundStyle(.gray); Picker("",selection:$demiColor){Text("Trắng").tag(0);Text("Xanh băng").tag(1);Text("Tím").tag(2);Text("Rainbow").tag(3)}.pickerStyle(.segmented).onChange(of:demiColor){_ in sendDemi()}
            Picker("",selection:$demiStyle){Text("Cố định").tag(0);Text("Thở nhẹ").tag(1);Text("Chạy chậm").tag(2)}.pickerStyle(.segmented).onChange(of:demiStyle){_ in sendDemi()}
            Text("Độ sáng demi \(Int(demiBrightness))%").foregroundStyle(.white); Slider(value:$demiBrightness,in:0...100).onChange(of:demiBrightness){_ in sendLater("demi"){sendDemi()}} })
        HStack{ bigBtn("TRÁI\nXi nhan trái","backward.fill",.blue){choose(1)}; bigBtn("AUTO\nTự động","arrow.triangle.2.circlepath",auto ? .purple:.blue){auto.toggle();tap();send(ledIP, auto ? "/set?m=27" : "/set?m=\(selected >= 0 ? selected : 26)")}; bigBtn("PHẢI\nXi nhan phải","forward.fill",.blue){choose(2)} }
        HStack{Text("Hiệu ứng LED").font(.title3.bold()).foregroundStyle(.white);Spacer();Text("Chọn để chạy ngay").foregroundStyle(.cyan)}
        grid(Array(effects.prefix(8)))
        HStack{ sliderCard("Độ sáng", $brightness){sendLater("b"){send(ledIP,"/bright?b=\(Int(brightness))")}}; sliderCard("Tốc độ chạy",$speed){sendLater("s"){send(ledIP,"/speed?s=\(Int(speed))")}} }
        HStack{ bigBtn("⚠️ BẬT XI NHAN ƯU TIÊN\nHazard","",.orange){choose(3)}; bigBtn("⏻ TẮT LED","",.red){tap();selected = -1;send(ledIP,"/set?m=26")} }
    } }
    var effectsView:some View{ VStack{Text("Tất cả hiệu ứng").font(.title2.bold()).foregroundStyle(.white); grid(effects)} }
    func grid(_ list:[(Int,String,String)])->some View{ LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:10){ ForEach(list,id:\.0){ e in Button{choose(e.0)}label:{ VStack{Image(systemName:e.2).font(.title2);Text(e.1).font(.caption).multilineTextAlignment(.center); if selected==e.0{Text("Đang chạy ✓").font(.caption2).foregroundStyle(.cyan)}}.frame(maxWidth:.infinity,minHeight:82).foregroundStyle(.white).background(selected==e.0 ? Color.purple.opacity(0.5):Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(selected==e.0 ? .cyan:.gray.opacity(0.3),lineWidth:selected==e.0 ? 2:1)) } } } }
    var screenPreview:String{ switch screenMode{case 0:return "STOP";case 1:return "DAT.BIKE";case 2:return "DARK MODE";case 3:return "VIDEO";case 4:return customText.isEmpty ? "Chữ chạy":customText;default:return clock} }
    var screenView:some View{ VStack(spacing:14){
        Text("Màn hình ESP").font(.title2.bold()).foregroundStyle(.white).frame(maxWidth:.infinity,alignment:.leading)
        ZStack{ RoundedRectangle(cornerRadius:16).fill(.black).frame(height:170); Text(screenPreview).font(.system(size:44,weight:.black,design:.monospaced)).foregroundStyle(screenMode==0 ? .red:.cyan).shadow(color:.red,radius:12) }
        Text("Đang hiển thị: \(screenModes[screenMode])").foregroundStyle(.cyan)
        LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible()),GridItem(.flexible())],spacing:10){ ForEach(Array(screenModes.enumerated()),id:\.offset){ i,n in Button{tap();screenMode=i;send(screenIP,"/screen/set?m=\(i)")}label:{Text(n).frame(maxWidth:.infinity,minHeight:64).foregroundStyle(.white).background(screenMode==i ? Color.purple.opacity(0.5):Color.white.opacity(0.06)).clipShape(RoundedRectangle(cornerRadius:14)).overlay(RoundedRectangle(cornerRadius:14).stroke(screenMode==i ? .cyan:.gray.opacity(0.3))) } } }
        card(VStack(spacing:10){ TextField("Chữ tùy chỉnh",text:$customText).textFieldStyle(.roundedBorder); ColorPicker("Màu chữ",selection:$textColor); Button("HIỂN THỊ CHỮ"){tap();screenMode=4;let c=hex(textColor);let t=customText.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? "";send(screenIP,"/screen/text?t=\(t)&c=\(c)")}.frame(maxWidth:.infinity).padding().background(LinearGradient(colors:[.blue,.purple],startPoint:.leading,endPoint:.trailing)).foregroundStyle(.white).clipShape(RoundedRectangle(cornerRadius:12)) })
        card(VStack{ followToggle("Trái - Hiện mũi tên trái",$followLeft,"left"); followToggle("Phải - Hiện mũi tên phải",$followRight,"right"); followToggle("Hazard - Hiện cảnh báo",$followHazard,"hazard"); followToggle("Phanh - Hiện STOP",$followBrake,"brake") })
        sliderCard("Độ sáng màn hình",$screenBrightness){sendLater("sb"){send(screenIP,"/screen/bright?b=\(Int(screenBrightness))")}}
        Picker("Hướng màn hình",selection:$landscape){Text("Ngang").tag(true);Text("Dọc").tag(false)}.pickerStyle(.segmented).onChange(of:landscape){ v in tap();send(screenIP,"/screen/rotate?landscape=\(v ? 1:0)") }
    } }
    func followToggle(_ t:String,_ b:Binding<Bool>,_ k:String)->some View{ Toggle(t,isOn:b).foregroundStyle(.white).onChange(of:b.wrappedValue){ v in tap();send(screenIP,"/screen/follow?\(k)=\(v ? 1:0)") } }
    var connectView:some View{ VStack(spacing:14){ card(VStack(spacing:10){Text("LED IP").foregroundStyle(.white);TextField("192.168.4.1",text:$ledIP).textFieldStyle(.roundedBorder).keyboardType(.decimalPad);Button("Test LED"){tap();ping()}.foregroundStyle(.cyan);Text(connected ? "LED: OK":"LED: Chưa kết nối").foregroundStyle(connected ? .green:.red)}); card(VStack(spacing:10){Text("Màn hình IP").foregroundStyle(.white);TextField("192.168.4.2",text:$screenIP).textFieldStyle(.roundedBorder).keyboardType(.decimalPad);Button("Test màn hình"){tap();pingScreen()}.foregroundStyle(.cyan);Text(screenConnected ? "Màn hình: OK":"Màn hình: Chưa kết nối").foregroundStyle(screenConnected ? .green:.red)}) } }
    var settingsView:some View{ card(VStack(spacing:16){Toggle("Rung khi chạm (Haptic)",isOn:$haptic).foregroundStyle(.white);Toggle("Switchback (tắt demi khi xi nhan)",isOn:$switchback).foregroundStyle(.white).onChange(of:switchback){ v in send(ledIP,"/switchback?on=\(v ? 1:0)")};Text("ERA GLOW • ESP8266 / ESP32").foregroundStyle(.gray)}) }
    func bigBtn(_ t:String,_ icon:String,_ c:Color,_ a:@escaping()->Void)->some View{ Button(action:a){HStack{if !icon.isEmpty{Image(systemName:icon)};Text(t).multilineTextAlignment(.center)}.frame(maxWidth:.infinity,minHeight:56).foregroundStyle(.white).background(c.opacity(0.55)).clipShape(RoundedRectangle(cornerRadius:14))} }
    func sliderCard(_ t:String,_ v:Binding<Double>,_ a:@escaping()->Void)->some View{ card(VStack{ HStack{Text(t).foregroundStyle(.white);Spacer();Text("\(Int(v.wrappedValue))%").foregroundStyle(.cyan)}; Slider(value:v,in:0...100).onChange(of:v.wrappedValue){_ in a()} }) }
    func tap(){ if haptic{UIImpactFeedbackGenerator(style:.medium).impactOccurred()} }
    func choose(_ id:Int){ tap();selected=id;send(ledIP,"/set?m=\(id)") }
    func sendDemi(){ tap();send(ledIP,"/demi?on=\(demiOn ? 1:0)&color=\(demiColor)&style=\(demiStyle)&brightness=\(Int(demiBrightness))") }
    func send(_ ip:String,_ path:String){ guard let u=URL(string:"http://\(ip)\(path)") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r).resume() }
    func sendLater(_ k:String,_ a:@escaping()->Void){ work[k]?.cancel(); let w=DispatchWorkItem{ a() }; work[k]=w; DispatchQueue.main.asyncAfter(deadline:.now()+0.25,execute:w) }
    func ping(){ guard let u=URL(string:"http://\(ledIP)/ping") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{connected=(resp as? HTTPURLResponse)?.statusCode==200}}.resume() }
    func pingScreen(){ guard let u=URL(string:"http://\(screenIP)/ping") else{return}; var r=URLRequest(url:u);r.timeoutInterval=2;URLSession.shared.dataTask(with:r){_,resp,_ in DispatchQueue.main.async{screenConnected=(resp as? HTTPURLResponse)?.statusCode==200}}.resume() }
    func tick(){ let f=DateFormatter();f.dateFormat="HH:mm";clock=f.string(from:Date()) }
    func hex(_ c:Color)->String{ let u=UIColor(c);var r:CGFloat=0,g:CGFloat=0,b:CGFloat=0,a:CGFloat=0;u.getRed(&r,green:&g,blue:&b,alpha:&a);return String(format:"%02X%02X%02X",Int(r*255),Int(g*255),Int(b*255)) }
}
