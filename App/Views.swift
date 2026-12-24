import SwiftUI

@main
struct MonitorApp: App {
    @StateObject private var obd = OBD()
    var body: some Scene {
        WindowGroup {
            TabView {
                Home(obd: obd).tabItem { Label("Mașina", systemImage: "car") }
                Modules(obd: obd).tabItem { Label("Module", systemImage: "cpu") }
                LogView(obd: obd).tabItem { Label("Jurnal", systemImage: "doc.text") }
            }
            .preferredColorScheme(.light)
        }
    }
}

struct Home: View {
    @ObservedObject var obd: OBD
    var body: some View {
        ScrollView {
            Text("320d").font(.headline).padding(.top)
            Image("Car").resizable().scaledToFit()
            HStack {
                Circle().fill(obd.link == .on ? .green : (obd.link == .off ? .red : .orange)).frame(width: 10)
                Text(obd.link == .on ? "vLinker conectat" : (obd.link == .off ? "Deconectat" : "Se conectează..."))
                Spacer()
                Button(obd.link == .on ? "Deconectează" : (obd.link == .off ? "Conectează" : "Oprește")) {
                    if obd.link == .off { obd.connect() } else { obd.disconnect() }
                }
                .buttonStyle(.borderedProminent).tint(obd.link == .off ? .green : .red)
            }
            .padding(.horizontal)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                ForEach(obd.values.metrics) { m in
                    VStack(alignment: .leading) {
                        Label(m.id, systemImage: m.icon).font(.caption).foregroundStyle(.secondary)
                        Text(m.text).font(.largeTitle.bold()).foregroundStyle(m.color ?? .primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding().background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
                }
            }
            .padding(.horizontal)
        }
    }
}

struct Modules: View {
    @ObservedObject var obd: OBD
    var body: some View {
        NavigationStack {
            List {
                if let p = obd.progress {
                    ProgressView(value: p)
                    Button("Oprește") { obd.cancelScan() }
                } else {
                    Button("Identifică mașina") { Task { await obd.scan() } }.disabled(obd.link != .on)
                }
                Section("Calculatoare găsite: \(obd.found.count)") {
                    ForEach(obd.found, id: \.self) { a in
                        NavigationLink(names[a].map { "\($0) (\(a))" } ?? "Modul \(a)") {
                            Faults(obd: obd, address: a)
                        }
                    }
                }
            }
            .navigationTitle("Module")
        }
    }
}

struct Faults: View {
    @ObservedObject var obd: OBD
    let address: String
    @State private var text = "Citesc..."
    var body: some View {
        ScrollView {
            Text(text).font(.body.monospaced()).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading).padding()
        }
        .navigationTitle(names[address] ?? "Modul \(address)")
        .task { text = await obd.faults(address) }
    }
}

struct LogView: View {
    @ObservedObject var obd: OBD
    var body: some View {
        NavigationStack {
            ScrollView {
                Text(obd.log).font(.caption2.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .navigationTitle("Jurnal")
            .toolbar { ShareLink(item: obd.log) }
        }
    }
}
