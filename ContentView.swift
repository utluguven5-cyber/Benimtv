import SwiftUI
import AVKit

struct Channel: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let category: String
    let url: String
    let info: String
}

struct ContentView: View {
    @State private var selectedTab = "Kanal"
    @State private var selectedCategory = "Ulusal"
    @State private var m3uUrlInput = ""
    @State private var isFullScreen = false
    
    // Test için örnek kanallar (Ayarlardan M3U eklenince güncellenir)
    @State private var channels: [Channel] = [
        Channel(name: "Test Kanal 1", category: "Ulusal", url: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8", info: "Canlı Yayın • HD"),
        Channel(name: "Test Kanal 2", category: "Spor", url: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8", info: "Spor Yayını • 1080p"),
        Channel(name: "Test Kanal 3", category: "Sinema", url: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8", info: "Film Kuşağı • HD")
    ]
    
    @State private var currentChannel: Channel?
    @State private var player = AVPlayer()
    
    var categories: [String] {
        Array(Set(channels.map { $0.category })).sorted()
    }
    
    var filteredChannels: [Channel] {
        channels.filter { $0.category == selectedCategory }
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if isFullScreen, let channel = currentChannel {
                FullScreenPlayerView(
                    player: player,
                    channel: channel,
                    channels: filteredChannels,
                    onSelectChannel: { playChannel($0) },
                    onClose: { isFullScreen = false }
                )
            } else {
                VStack(spacing: 20) {
                    // ÜST MENÜ: Profil | Ayarlar | Kanal
                    HStack(spacing: 40) {
                        Button(action: { selectedTab = "Profil" }) {
                            Label("Profil", systemImage: "person.circle")
                        }
                        Button(action: { selectedTab = "Ayarlar" }) {
                            Label("Ayarlar", systemImage: "gearshape")
                        }
                        Button(action: { selectedTab = "Kanal" }) {
                            Label("Kanal", systemImage: "tv")
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                    
                    Divider().background(Color.gray)
                    
                    // SEKMELERE GÖRE İÇERİK
                    if selectedTab == "Kanal" {
                        HStack(spacing: 30) {
                            // SOL TARAF: Kategori Listesi
                            ScrollView {
                                VStack(alignment: .leading, spacing: 15) {
                                    ForEach(categories, id: \.self) { category in
                                        Button(action: { selectedCategory = category }) {
                                            Text(category)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .padding()
                                                .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                                .cornerRadius(10)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(width: 350)
                            
                            // SAĞ TARAF: Üstte Önizleme, Altta Kanallar
                            VStack(spacing: 20) {
                                // Sağ Üst: Canlı Önizleme Kutusu
                                Button(action: {
                                    if currentChannel != nil { isFullScreen = true }
                                }) {
                                    ZStack {
                                        VideoPlayer(player: player)
                                            .disabled(true)
                                        if currentChannel == nil {
                                            Text("Kanal burda gözükecek")
                                                .foregroundColor(.gray)
                                        }
                                    }
                                    .frame(height: 400)
                                    .background(Color.gray.opacity(0.15))
                                    .cornerRadius(15)
                                }
                                .buttonStyle(.plain)
                                
                                // Sağ Alt: Kanallar Listesi
                                ScrollView {
                                    VStack(spacing: 12) {
                                        ForEach(filteredChannels) { channel in
                                            Button(action: { playChannel(channel) }) {
                                                HStack {
                                                    Text(channel.name)
                                                        .font(.headline)
                                                    Spacer()
                                                    Text(channel.info)
                                                        .font(.caption)
                                                        .foregroundColor(.gray)
                                                }
                                                .padding()
                                                .background(currentChannel == channel ? Color.blue.opacity(0.6) : Color.gray.opacity(0.2))
                                                .cornerRadius(10)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 40)
                    } else if selectedTab == "Ayarlar" {
                        VStack(spacing: 30) {
                            Text("M3U Yayın Listesi Ekle").font(.title2)
                            TextField("https://.../liste.m3u", text: $m3uUrlInput)
                                .frame(width: 800)
                            Button("Listeyi Yükle") {
                                loadM3U(from: m3uUrlInput)
                            }
                            Spacer()
                        }
                        .padding(.top, 50)
                    } else {
                        VStack {
                            Image(systemName: "person.circle.fill").font(.system(size: 80))
                            Text("Kullanıcı Profili").font(.title)
                            Spacer()
                        }
                        .padding(.top, 50)
                    }
                }
            }
        }
        .onAppear {
            if let first = channels.first { playChannel(first) }
        }
    }
    
    func playChannel(_ channel: Channel) {
        currentChannel = channel
        if let url = URL(string: channel.url) {
            player.replaceCurrentItem(with: AVPlayerItem(url: url))
            player.play()
        }
    }
    
    func loadM3U(from urlString: String) {
        guard let url = URL(string: urlString) else { return }
        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data = data, let content = String(data: data, encoding: .utf8) else { return }
            var parsed: [Channel] = []
            let lines = content.components(separatedBy: .newlines)
            var currentName = "Bilinmeyen Kanal"
            for line in lines {
                if line.hasPrefix("#EXTINF") {
                    currentName = line.components(separatedBy: ",").last ?? "Kanal"
                } else if line.hasPrefix("http") {
                    parsed.append(Channel(name: currentName, category: "M3U Listem", url: line.trimmingCharacters(in: .whitespaces), info: "Canlı"))
                }
            }
            DispatchQueue.main.async {
                if !parsed.isEmpty {
                    self.channels = parsed
                    self.selectedCategory = "M3U Listem"
                    self.selectedTab = "Kanal"
                }
            }
        }.resume()
    }
}

// 2. EKRAN: TAM EKRAN OYNATICI
struct FullScreenPlayerView: View {
    let player: AVPlayer
    let channel: Channel
    let channels: [Channel]
    let onSelectChannel: (Channel) -> Void
    let onClose: () -> Void
    
    @State private var isPlaying = true
    
    var body: some View {
        ZStack {
            VideoPlayer(player: player)
                .ignoresSafeArea()
            
            VStack {
                // Üst Kısım: Sol Üst Logo | Sağ Üst Kanal Bilgileri
                HStack {
                    HStack {
                        Image(systemName: "tv.fill").font(.title)
                        Text(channel.name).font(.title3).bold()
                    }
                    .padding()
                    .background(Color.black.opacity(0.6))
                    .cornerRadius(10)
                    
                    Spacer()
                    
                    Text(channel.info)
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(10)
                }
                .padding(40)
                
                Spacer()
                
                // Orta Kısım: <  ||  > Kontrolleri
                HStack(spacing: 60) {
                    Button(action: { switchChannel(offset: -1) }) {
                        Image(systemName: "chevron.left").font(.system(size: 50))
                    }
                    Button(action: {
                        isPlaying.toggle()
                        isPlaying ? player.play() : player.pause()
                    }) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill").font(.system(size: 50))
                    }
                    Button(action: { switchChannel(offset: 1) }) {
                        Image(systemName: "chevron.right").font(.system(size: 50))
                    }
                }
                .padding()
                .background(Color.black.opacity(0.5))
                .cornerRadius(20)
                
                Spacer()
                
                // Alt Kısım: Yatay Kanal Şeridi
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 20) {
                        ForEach(channels) { ch in
                            Button(action: { onSelectChannel(ch) }) {
                                Text(ch.name)
                                    .frame(width: 220, height: 100)
                                    .background(ch == channel ? Color.blue : Color.black.opacity(0.7))
                                    .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.bottom, 30)
                }
            }
        }
        .onExitCommand { onClose() } // Kumandadaki Geri (Menu) tuşuyla çıkış
    }
    
    func switchChannel(offset: Int) {
        guard let idx = channels.firstIndex(of: channel) else { return }
        let nextIdx = (idx + offset + channels.count) % channels.count
        onSelectChannel(channels[nextIdx])
    }
}
