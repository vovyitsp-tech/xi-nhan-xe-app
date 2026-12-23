import SwiftUI

struct ContentView: View {
    @State private var brightness: Double = 55
    @State private var speed: Double = 50
    @State private var selected = 19
    @State private var status = "XI_NHAN_XE  •  192.168.4.1"

    let effects = ["Duoi xen ke","Xi nhan trai","Xi nhan phai","Hazard","Duoi 2 ben",
                   "Rainbow","Sao bang","Police","Tho vang","Do xanh",
                   "Song tim","Knight Rider","Lap day","Giua ra","Vao giua",
                   "Lua chay","Matrix","Nhap nhay","Tim dap","Duoi rainbow"]
    let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    func send(_ path: String) {
        guard let url = URL(string: "http://192.168.4.1" + path) else { return }
        URLSession.shared.dataTask(with: url) { _, _, err in
            DispatchQueue.main.async {
                status = err == nil ? "Da gui lenh OK" : "Chua ket noi XI_NHAN_XE"
            }
        }.resume()
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    Text("XI NHAN XE").font(.largeTitle.bold()).foregroundColor(.white)
                    Text(status).font(.caption).foregroundColor(.green)

                    // Preview LED cau vong
                    TimelineView(.animation) { tl in
                        let t = tl.date.timeIntervalSinceReferenceDate
                        HStack(spacing: 4) {
                            ForEach(0..<36, id: \.self) { i in
                                Circle()
                                    .fill(Color(hue: (Double(i)/36 + t*0.3).truncatingRemainder(dividingBy: 1),
                                                saturation: 1, brightness: brightness/100))
                                    .frame(width: 7, height: 7)
                                    .shadow(color: .purple, radius: 4)
                            }
                        }
                    }
                    .padding(.vertical, 10)

                    VStack(alignment: .leading) {
                        Text("Do sang: \(Int(brightness))%").foregroundColor(.white)
                        Slider(value: $brightness, in: 5...100) { _ in
                            send("/bright?b=\(Int(brightness))")
                        }
                        Text("Toc do: \(Int(speed))%").foregroundColor(.white)
                        Slider(value: $speed, in: 10...100) { _ in
                            send("/speed?s=\(Int(speed))")
                        }
                    }

                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(effects.indices, id: \.self) { i in
                            Button(effects[i]) {
                                selected = i
                                send("/set?m=\(i)")
                            }
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(selected == i ? Color.orange : Color.blue.opacity(0.7))
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        }
                    }

                    HStack(spacing: 12) {
                        Button("HAZARD") { send("/set?m=3") }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(Color.orange).foregroundColor(.white)
                            .cornerRadius(16).font(.headline)
                        Button("TAT") { send("/set?m=26") }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .background(Color.red).foregroundColor(.white)
                            .cornerRadius(16).font(.headline)
                    }
                    Button("AUTO") { send("/set?m=27") }
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.gray).foregroundColor(.white)
                        .cornerRadius(16)
                }
                .padding()
            }
        }
    }
}
