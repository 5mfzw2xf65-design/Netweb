import SwiftUI
import UIKit
import WebKit
import SafariServices
import PhotosUI
import Vision
import ImageIO

// MARK: - Design system

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255.0, green: CGFloat((hex >> 8) & 0xFF) / 255.0, blue: CGFloat(hex & 0xFF) / 255.0, alpha: 1)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255.0, green: Double((hex >> 8) & 0xFF) / 255.0, blue: Double(hex & 0xFF) / 255.0)
    }
    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { t in t.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

enum Theme {
    static let bg = Color.dyn(0xF3F6FD, 0x0B1020)
    static let card = Color.dyn(0xFFFFFF, 0x131A33)
    static let field = Color.dyn(0xEAF0FB, 0x1B2442)
    static let stroke = Color.dyn(0xDCE5F5, 0x263055)
    static let text = Color.dyn(0x101A33, 0xF1F5FF)
    static let sub = Color.dyn(0x5C6A8A, 0x9CA8C9)
    static let accent = Color.dyn(0x2F7BFF, 0x7DB4FF)
    static let blue = Color(hex: 0x2F8CFF)
    static let violet = Color(hex: 0x7C4DFF)
    static var gradient: LinearGradient {
        LinearGradient(colors: [blue, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.bg
            LinearGradient(colors: [Theme.accent.opacity(0.16), Theme.accent.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 280)
        }
        .ignoresSafeArea()
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.06), radius: 14, x: 0, y: 6)
    }
}

struct InputStyle: ViewModifier {
    var h: CGFloat = 13
    var v: CGFloat = 11
    func body(content: Content) -> some View {
        content
            .foregroundColor(Theme.text)
            .padding(.horizontal, h)
            .padding(.vertical, v)
            .background(Theme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
    }
}

struct TonalPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Theme.accent.opacity(0.14), in: Capsule())
    }
}

extension View {
    func cardStyle() -> some View { modifier(CardStyle()) }
    func inputStyle() -> some View { modifier(InputStyle()) }
    func editorStyle() -> some View { modifier(InputStyle(h: 6, v: 6)) }
    func tonalPill() -> some View { modifier(TonalPill()) }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        PrimaryBody(configuration: configuration, fill: fill)
    }
    private struct PrimaryBody: View {
        let configuration: ButtonStyleConfiguration
        let fill: Bool
        @Environment(\.isEnabled) private var isEnabled
        var body: some View {
            let pressed: Bool = configuration.isPressed
            return configuration.label
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .frame(maxWidth: fill ? CGFloat.infinity : nil, minHeight: 48)
                .padding(.horizontal, 20)
                .background(
                    ZStack {
                        Theme.gradient
                        LinearGradient(colors: [Color.white.opacity(0.24), Color.white.opacity(0)], startPoint: .top, endPoint: .center)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                )
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                .shadow(color: Theme.violet.opacity(isEnabled ? (pressed ? 0.18 : 0.38) : 0), radius: pressed ? 5 : 14, x: 0, y: pressed ? 2 : 8)
                .saturation(isEnabled ? 1 : 0.2)
                .opacity(isEnabled ? 1 : 0.55)
                .scaleEffect(pressed ? 0.98 : 1)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: pressed)
        }
    }
}

struct TonalButtonStyle: ButtonStyle {
    var fill: Bool = false
    var tint: Color? = nil
    func makeBody(configuration: Configuration) -> some View {
        TonalBody(configuration: configuration, fill: fill, tint: tint)
    }
    private struct TonalBody: View {
        let configuration: ButtonStyleConfiguration
        let fill: Bool
        let tint: Color?
        @Environment(\.isEnabled) private var isEnabled
        var body: some View {
            let c: Color = tint ?? Theme.accent
            let pressed: Bool = configuration.isPressed
            return configuration.label
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(c)
                .frame(maxWidth: fill ? CGFloat.infinity : nil, minHeight: 44)
                .padding(.horizontal, 16)
                .background(c.opacity(pressed ? 0.26 : 0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(pressed ? 0.98 : 1)
                .animation(.easeOut(duration: 0.12), value: pressed)
        }
    }
}

struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        GhostBody(configuration: configuration)
    }
    private struct GhostBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled
        var body: some View {
            let pressed: Bool = configuration.isPressed
            return configuration.label
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(Theme.text)
                .frame(minHeight: 40)
                .padding(.horizontal, 14)
                .background(pressed ? Theme.field : Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(pressed ? 0.98 : 1)
                .animation(.easeOut(duration: 0.12), value: pressed)
        }
    }
}

struct IconButtonStyle: ButtonStyle {
    var tint: Color? = nil
    func makeBody(configuration: Configuration) -> some View {
        IconBody(configuration: configuration, tint: tint)
    }
    private struct IconBody: View {
        let configuration: ButtonStyleConfiguration
        let tint: Color?
        @Environment(\.isEnabled) private var isEnabled
        var body: some View {
            let c: Color = tint ?? Theme.accent
            let pressed: Bool = configuration.isPressed
            return configuration.label
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(c)
                .frame(width: 44, height: 44)
                .background(c.opacity(pressed ? 0.26 : 0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .opacity(isEnabled ? 1 : 0.45)
                .scaleEffect(pressed ? 0.95 : 1)
                .animation(.easeOut(duration: 0.12), value: pressed)
        }
    }
}

struct Chip: View {
    let text: String
    let on: Bool
    var wide: Bool = true
    var body: some View {
        HStack(spacing: 5) {
            if on { Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)) }
            Text(text)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
        }
        .foregroundColor(on ? Color.white : Theme.text)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(maxWidth: wide ? CGFloat.infinity : nil)
        .background(
            ZStack {
                if on {
                    Theme.gradient
                } else {
                    Theme.field
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        )
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(on ? Color.white.opacity(0.25) : Theme.stroke, lineWidth: 1))
        .shadow(color: on ? Theme.violet.opacity(0.30) : Color.clear, radius: 7, x: 0, y: 3)
        .animation(.easeOut(duration: 0.15), value: on)
    }
}

struct SegPick<T: Hashable>: View {
    let options: [T]
    let label: (T) -> String
    @Binding var selection: T
    @Namespace private var ns
    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { o in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = o }
                } label: {
                    Text(label(o))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(selection == o ? Theme.text : Theme.sub)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            ZStack {
                                if selection == o {
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(Theme.card)
                                        .shadow(color: Color.black.opacity(0.12), radius: 3, x: 0, y: 1)
                                        .matchedGeometryEffect(id: "thumb", in: ns)
                                }
                            }
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}


// MARK: - AI plumbing

enum AIError: Error { case bad(String) }

struct AIOut {
    let text: String
    let via: String
}

struct GResp: Decodable {
    struct Part: Decodable { let text: String? }
    struct Content: Decodable { let parts: [Part]? }
    struct Cand: Decodable { let content: Content?; let finishReason: String? }
    struct Err: Decodable { let message: String? }
    struct PF: Decodable { let blockReason: String? }
    let candidates: [Cand]?
    let error: Err?
    let promptFeedback: PF?
}

enum GemErr: Error {
    case retry(String)
    case skip(String)
    case fatal(String)
}

func geminiOnce(_ name: String, _ body: Data, _ key: String) async throws -> String {
    guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(name):generateContent") else {
        throw GemErr.skip("Model adı geçersiz: \(name)")
    }
    var r = URLRequest(url: url)
    r.httpMethod = "POST"
    r.timeoutInterval = 45
    r.setValue(key, forHTTPHeaderField: "x-goog-api-key")
    r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    r.httpBody = body
    let result: (Data, URLResponse)
    do {
        result = try await URLSession.shared.data(for: r)
    } catch {
        throw GemErr.retry("Bağlantı hatası. İnternetini kontrol et.")
    }
    let d: Data = result.0
    let g = try? JSONDecoder().decode(GResp.self, from: d)
    if let h = result.1 as? HTTPURLResponse, h.statusCode != 200 {
        let raw: String = g?.error?.message ?? "Servis hatası (\(h.statusCode))."
        let msg: String = String(raw.prefix(220))
        switch h.statusCode {
        case 500, 502, 503, 504: throw GemErr.retry(msg)
        case 404, 429: throw GemErr.skip(msg)
        default: throw GemErr.fatal(msg)
        }
    }
    let parts: [GResp.Part] = g?.candidates?.first?.content?.parts ?? []
    let text: String = parts.compactMap { $0.text }.joined().trimmingCharacters(in: .whitespacesAndNewlines)
    if text.isEmpty {
        let reason: String = g?.promptFeedback?.blockReason ?? g?.candidates?.first?.finishReason ?? "bilinmiyor"
        throw GemErr.fatal("Boş cevap geldi (neden: \(reason)). İstek servis tarafından engellenmiş olabilir.")
    }
    return text
}

func askGemini(system: String, user: String, imageB64: String? = nil, key: String, model: String) async throws -> AIOut {
    var userParts: [[String: Any]] = [["text": user]]
    if let b = imageB64 {
        userParts.append(["inline_data": ["mime_type": "image/jpeg", "data": b]])
    }
    let payload: [String: Any] = [
        "systemInstruction": ["parts": [["text": system]]],
        "contents": [["role": "user", "parts": userParts]]
    ]
    let body: Data = try JSONSerialization.data(withJSONObject: payload)
    let cleanKey: String = key.trimmingCharacters(in: .whitespacesAndNewlines)
    let first: String = model.trimmingCharacters(in: .whitespacesAndNewlines)
    var names: [String] = []
    for n in [first, "gemini-flash-latest", "gemini-flash-lite-latest"] {
        if !n.isEmpty && !names.contains(n) { names.append(n) }
    }
    var last: String = "Gemini şu an yanıt vermiyor. Biraz sonra tekrar dene."
    for name in names {
        var attempt = 0
        while attempt < 2 {
            attempt += 1
            do {
                let t: String = try await geminiOnce(name, body, cleanKey)
                return AIOut(text: t, via: "Gemini · " + name)
            } catch GemErr.retry(let m) {
                last = m
                if attempt < 2 { try? await Task.sleep(nanoseconds: 2_500_000_000) }
            } catch GemErr.skip(let m) {
                last = m
                attempt = 2
            } catch GemErr.fatal(let m) {
                throw AIError.bad(m)
            }
        }
    }
    let low: String = last.lowercased()
    if low.contains("high demand") || low.contains("overloaded") || low.contains("unavailable") {
        last = "Gemini şu an çok yoğun. \(names.count) modelle denendi ama yanıt gelmedi. Birkaç dakika sonra tekrar dene."
    } else if low.contains("quota") || low.contains("exhausted") {
        last = "Ücretsiz kota dolmuş olabilir. Biraz bekle ya da yarın tekrar dene."
    }
    throw AIError.bad(last)
}

struct OAResp: Decodable {
    struct Msg: Decodable { let content: String? }
    struct Choice: Decodable { let message: Msg? }
    struct Err: Decodable { let message: String? }
    let choices: [Choice]?
    let error: Err?
    let model: String?
}

func askOpenAI(base: String, key: String, model: String, system: String, user: String, imageB64: String?) async throws -> AIOut {
    var b: String = base.trimmingCharacters(in: .whitespacesAndNewlines)
    if b.isEmpty { throw AIError.bad("Adres boş. Örnek: http://192.168.1.20:3001/v1") }
    if !b.lowercased().hasPrefix("http") { b = "http://" + b }
    while b.hasSuffix("/") { b.removeLast() }
    if let u0 = URL(string: b), u0.path.isEmpty { b += "/v1" }
    guard let url = URL(string: b + "/chat/completions") else {
        throw AIError.bad("Adres geçersiz. Örnek: http://192.168.1.20:3001/v1")
    }
    let m: String = model.trimmingCharacters(in: .whitespacesAndNewlines)
    var userContent: Any = user
    if let img = imageB64 {
        let parts: [[String: Any]] = [
            ["type": "text", "text": user],
            ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64," + img]]
        ]
        userContent = parts
    }
    let messages: [[String: Any]] = [
        ["role": "system", "content": system],
        ["role": "user", "content": userContent]
    ]
    let payload: [String: Any] = ["model": m.isEmpty ? "auto" : m, "messages": messages]
    var r = URLRequest(url: url)
    r.httpMethod = "POST"
    r.timeoutInterval = 90
    r.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let k: String = key.trimmingCharacters(in: .whitespacesAndNewlines)
    if !k.isEmpty { r.setValue("Bearer " + k, forHTTPHeaderField: "Authorization") }
    r.httpBody = try JSONSerialization.data(withJSONObject: payload)
    var last: String = "Sunucu yanıt vermedi."
    for attempt in 0..<3 {
        let result: (Data, URLResponse)
        do {
            result = try await URLSession.shared.data(for: r)
        } catch {
            last = "Sunucuya ulaşılamadı. Adresi ve bağlantını kontrol et (yerel ağdaysa aynı Wi-Fi’da olmalısın)."
            if attempt < 2 { try? await Task.sleep(nanoseconds: 2_000_000_000) }
            continue
        }
        let g = try? JSONDecoder().decode(OAResp.self, from: result.0)
        if let h = result.1 as? HTTPURLResponse, h.statusCode != 200 {
            let msg: String = String((g?.error?.message ?? "Servis hatası (\(h.statusCode)).").prefix(220))
            if h.statusCode == 429 || h.statusCode >= 500 {
                last = msg
                if attempt < 2 { try? await Task.sleep(nanoseconds: 2_500_000_000) }
                continue
            }
            throw AIError.bad(msg)
        }
        let text: String = (g?.choices?.first?.message?.content ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { throw AIError.bad("Boş cevap geldi. Modeli değiştirip tekrar dene.") }
        let host: String = url.host ?? ""
        var label: String = "OpenAI uyumlu"
        if host.contains("openrouter") { label = "OpenRouter" } else if host.contains("groq") { label = "Groq" }
        let used: String = g?.model ?? (m.isEmpty ? "auto" : m)
        return AIOut(text: text, via: label + " · " + used)
    }
    throw AIError.bad(last)
}

func askAI(provider: String, system: String, user: String, imageB64: String?, gKey: String, gModel: String, oaBase: String, oaKey: String, oaModel: String) async throws -> AIOut {
    if provider == "openai" {
        return try await askOpenAI(base: oaBase, key: oaKey, model: oaModel, system: system, user: user, imageB64: imageB64)
    }
    return try await askGemini(system: system, user: user, imageB64: imageB64, key: gKey, model: gModel)
}


// MARK: - Image & web utilities

func jpegBase64(_ img: UIImage) -> String {
    let m: CGFloat = 1400
    let sc = min(1, m / max(img.size.width, img.size.height))
    let size = CGSize(width: img.size.width * sc, height: img.size.height * sc)
    let f = UIGraphicsImageRendererFormat()
    f.scale = 1
    let out = UIGraphicsImageRenderer(size: size, format: f).image { _ in
        img.draw(in: CGRect(origin: .zero, size: size))
    }
    return (out.jpegData(compressionQuality: 0.8) ?? Data()).base64EncodedString()
}

struct PhotoPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var c = PHPickerConfiguration()
        c.filter = .images
        c.selectionLimit = 1
        let p = PHPickerViewController(configuration: c)
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ u: PHPickerViewController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(onPick) }
    final class Coord: NSObject, PHPickerViewControllerDelegate {
        let onPick: (UIImage) -> Void
        init(_ f: @escaping (UIImage) -> Void) { onPick = f }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let p = results.first?.itemProvider, p.canLoadObject(ofClass: UIImage.self) else { return }
            p.loadObject(ofClass: UIImage.self) { o, _ in
                if let i = o as? UIImage { DispatchQueue.main.async { self.onPick(i) } }
            }
        }
    }
}

enum Reverse: String, CaseIterable, Identifiable {
    case lens = "Google Lens"
    case tineye = "TinEye"
    case bing = "Bing"
    var id: String { rawValue }
    func page(_ b64: String) -> (html: String, base: String) {
        let head = "<!doctype html><meta name=viewport content='width=device-width'><body style='font-family:-apple-system;text-align:center;padding:40px'>Görsel gönderiliyor…"
        switch self {
        case .lens: return (head + fileForm("https://lens.google.com/v3/upload", "encoded_image", b64), "https://lens.google.com")
        case .tineye: return (head + fileForm("https://tineye.com/search", "image", b64), "https://tineye.com")
        case .bing:
            let f = "<form id=f method=POST action='https://www.bing.com/images/search?view=detailv2&iss=sbiupload&FORM=IRSBIQ'><input type=hidden name=imageBin value='\(b64)'></form><script>document.getElementById('f').submit()</script>"
            return (head + f, "https://www.bing.com")
        }
    }
    private func fileForm(_ action: String, _ field: String, _ b64: String) -> String {
        return """
        <form id=f method=POST enctype=multipart/form-data action='\(action)'><input type=file id=i name='\(field)'></form>
        <script>
        const b=atob('\(b64)');const a=new Uint8Array(b.length);for(let k=0;k<b.length;k++)a[k]=b.charCodeAt(k);
        const d=new DataTransfer();d.items.add(new File([a],'image.jpg',{type:'image/jpeg'}));
        document.getElementById('i').files=d.files;document.getElementById('f').submit();
        </script>
        """
    }
}

@MainActor
final class Browser: ObservableObject {
    let web: WKWebView
    init() {
        let c = WKWebViewConfiguration()
        c.allowsInlineMediaPlayback = true
        let w = WKWebView(frame: .zero, configuration: c)
        w.allowsBackForwardNavigationGestures = true
        w.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        web = w
    }
    func loadHTML(_ h: String, base: String) {
        web.loadHTMLString(h, baseURL: URL(string: base))
    }
}

struct WebView: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context: Context) -> WKWebView { web }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

@MainActor
struct WebSheet: View {
    @ObservedObject var br: Browser
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 20) {
                Button { br.web.goBack() } label: { Image(systemName: "chevron.left") }
                Button { br.web.goForward() } label: { Image(systemName: "chevron.right") }
                Button { br.web.reload() } label: { Image(systemName: "arrow.clockwise") }
                Spacer()
                Button("Kapat") { dismiss() }
            }
            .padding(12)
            WebView(web: br.web)
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ u: SFSafariViewController, context: Context) {}
}

struct ActivityView: UIViewControllerRepresentable {
    let text: String
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }
    func updateUIViewController(_ u: UIActivityViewController, context: Context) {}
}


// MARK: - Models

struct Dummy: Decodable {}

struct Flex: Decodable {
    let value: String
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) {
            value = s
        } else if let i = try? c.decode(Int.self) {
            value = String(i)
        } else if let d = try? c.decode(Double.self) {
            value = String(d)
        } else {
            value = ""
        }
    }
}

struct Lossy<T: Decodable>: Decodable {
    let items: [T]
    init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        var out: [T] = []
        while !c.isAtEnd {
            if let v = try? c.decode(T.self) {
                out.append(v)
            } else {
                _ = try? c.decode(Dummy.self)
            }
        }
        items = out
    }
}

struct Hit: Decodable { var title: String?; var link: String?; var snippet: String?; var date: String? }
struct Pic: Decodable { var title: String?; var imageUrl: String?; var thumbnailUrl: String?; var link: String?; var source: String? }
struct NewsItem: Decodable { var title: String?; var link: String?; var snippet: String?; var date: String?; var source: String?; var imageUrl: String? }
struct VideoItem: Decodable { var title: String?; var link: String?; var snippet: String?; var date: String?; var source: String?; var channel: String?; var imageUrl: String?; var duration: Flex? }
struct ShopItem: Decodable { var title: String?; var link: String?; var source: String?; var price: Flex?; var imageUrl: String?; var rating: Flex?; var ratingCount: Flex? }
struct PlaceItem: Decodable { var title: String?; var address: String?; var category: String?; var phoneNumber: String?; var website: String?; var rating: Flex?; var ratingCount: Flex?; var latitude: Flex?; var longitude: Flex? }
struct AnswerBox: Decodable { var title: String?; var answer: String?; var snippet: String?; var link: String? }
struct PAA: Decodable { var question: String?; var snippet: String?; var title: String?; var link: String? }
struct Rel: Decodable { var query: String? }

struct KG: Decodable {
    var title: String?
    var type: String?
    var description: String?
    var imageUrl: String?
    var website: String?
    var attributes: [String: String]?
    enum CodingKeys: String, CodingKey { case title, type, description, imageUrl, website, attributes }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try? c.decode(String.self, forKey: .title)
        type = try? c.decode(String.self, forKey: .type)
        description = try? c.decode(String.self, forKey: .description)
        imageUrl = try? c.decode(String.self, forKey: .imageUrl)
        website = try? c.decode(String.self, forKey: .website)
        attributes = try? c.decode([String: String].self, forKey: .attributes)
    }
}

struct SerperResp: Decodable {
    var organic: Lossy<Hit>?
    var images: Lossy<Pic>?
    var news: Lossy<NewsItem>?
    var videos: Lossy<VideoItem>?
    var shopping: Lossy<ShopItem>?
    var places: Lossy<PlaceItem>?
    var peopleAlsoAsk: Lossy<PAA>?
    var relatedSearches: Lossy<Rel>?
    var answerBox: AnswerBox?
    var knowledgeGraph: KG?
    enum CodingKeys: String, CodingKey { case organic, images, news, videos, shopping, places, peopleAlsoAsk, relatedSearches, answerBox, knowledgeGraph }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        organic = try? c.decode(Lossy<Hit>.self, forKey: .organic)
        images = try? c.decode(Lossy<Pic>.self, forKey: .images)
        news = try? c.decode(Lossy<NewsItem>.self, forKey: .news)
        videos = try? c.decode(Lossy<VideoItem>.self, forKey: .videos)
        shopping = try? c.decode(Lossy<ShopItem>.self, forKey: .shopping)
        places = try? c.decode(Lossy<PlaceItem>.self, forKey: .places)
        peopleAlsoAsk = try? c.decode(Lossy<PAA>.self, forKey: .peopleAlsoAsk)
        relatedSearches = try? c.decode(Lossy<Rel>.self, forKey: .relatedSearches)
        answerBox = try? c.decode(AnswerBox.self, forKey: .answerBox)
        knowledgeGraph = try? c.decode(KG.self, forKey: .knowledgeGraph)
    }
}

enum SearchKind: String, CaseIterable, Identifiable {
    case web = "Web"
    case images = "Görseller"
    case news = "Haberler"
    case videos = "Videolar"
    case shopping = "Alışveriş"
    case places = "Yerler"
    var id: String { rawValue }
    var endpoint: String {
        switch self {
        case .web: return "search"
        case .images: return "images"
        case .news: return "news"
        case .videos: return "videos"
        case .shopping: return "shopping"
        case .places: return "places"
        }
    }
    var icon: String {
        switch self {
        case .web: return "globe"
        case .images: return "photo"
        case .news: return "newspaper"
        case .videos: return "play.rectangle"
        case .shopping: return "bag"
        case .places: return "mappin.and.ellipse"
        }
    }
}

struct SavedLink: Codable, Identifiable {
    var id = UUID()
    var title: String
    var url: String
    var sub: String
}

struct IdentURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

struct SearchCfg {
    var key: String
    var gl: String
    var hl: String
    var tbs: String
}

// MARK: - Helpers

func hostOf(_ s: String?) -> String {
    let h: String = URL(string: s ?? "")?.host ?? ""
    return h.hasPrefix("www.") ? String(h.dropFirst(4)) : h
}

func encodeQuery(_ s: String) -> String {
    let ok = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "&+=#?"))
    return s.addingPercentEncoding(withAllowedCharacters: ok) ?? s
}

enum Engine: String, CaseIterable, Identifiable {
    case google = "Google"
    case bing = "Bing"
    case ddg = "DuckDuckGo"
    case yandex = "Yandex"
    var id: String { rawValue }
    func url(_ q: String, _ kind: SearchKind) -> String {
        let e = encodeQuery(q)
        let maps = "https://www.google.com/maps/search/?api=1&query=" + e
        switch self {
        case .google:
            switch kind {
            case .web: return "https://www.google.com/search?q=" + e
            case .images: return "https://www.google.com/search?tbm=isch&q=" + e
            case .news: return "https://www.google.com/search?tbm=nws&q=" + e
            case .videos: return "https://www.google.com/search?tbm=vid&q=" + e
            case .shopping: return "https://www.google.com/search?tbm=shop&q=" + e
            case .places: return maps
            }
        case .bing:
            switch kind {
            case .web: return "https://www.bing.com/search?q=" + e
            case .images: return "https://www.bing.com/images/search?q=" + e
            case .news: return "https://www.bing.com/news/search?q=" + e
            case .videos: return "https://www.bing.com/videos/search?q=" + e
            case .shopping: return "https://www.bing.com/shop?q=" + e
            case .places: return "https://www.bing.com/maps?q=" + e
            }
        case .ddg:
            switch kind {
            case .web, .shopping: return "https://duckduckgo.com/?q=" + e
            case .images: return "https://duckduckgo.com/?iax=images&ia=images&q=" + e
            case .news: return "https://duckduckgo.com/?iar=news&ia=news&q=" + e
            case .videos: return "https://duckduckgo.com/?iax=videos&ia=videos&q=" + e
            case .places: return maps
            }
        case .yandex:
            switch kind {
            case .images: return "https://yandex.com/images/search?text=" + e
            case .videos: return "https://yandex.com/video/search?text=" + e
            case .places: return maps
            default: return "https://yandex.com/search/?text=" + e
            }
        }
    }
}

enum URLReverse: String, CaseIterable, Identifiable {
    case lens = "Google Lens"
    case bing = "Bing"
    case yandex = "Yandex"
    case tineye = "TinEye"
    var id: String { rawValue }
    func url(_ img: String) -> URL? {
        let e = encodeQuery(img)
        switch self {
        case .lens: return URL(string: "https://lens.google.com/uploadbyurl?url=" + e)
        case .bing: return URL(string: "https://www.bing.com/images/search?view=detailv2&iss=sbi&q=imgurl:" + e)
        case .yandex: return URL(string: "https://yandex.com/images/search?rpt=imageview&url=" + e)
        case .tineye: return URL(string: "https://tineye.com/search?url=" + e)
        }
    }
}

func cgOrientation(_ o: UIImage.Orientation) -> CGImagePropertyOrientation {
    switch o {
    case .up: return .up
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    @unknown default: return .up
    }
}

struct VisionInfo {
    var labels: [String]
    var texts: [String]
    var codes: [String]
}

func analyzeImage(_ img: UIImage, done: @escaping (VisionInfo) -> Void) {
    guard let cg = img.cgImage else {
        done(VisionInfo(labels: [], texts: [], codes: []))
        return
    }
    let ori = cgOrientation(img.imageOrientation)
    DispatchQueue.global(qos: .userInitiated).async {
        let h = VNImageRequestHandler(cgImage: cg, orientation: ori, options: [:])
        let cls = VNClassifyImageRequest()
        let txt = VNRecognizeTextRequest()
        txt.recognitionLevel = .accurate
        txt.usesLanguageCorrection = true
        let bar = VNDetectBarcodesRequest()
        try? h.perform([cls, txt, bar])
        let skip: Set<String> = ["structure", "outdoor", "indoor", "people", "adult", "material", "sky"]
        let labels: [String] = (cls.results ?? [])
            .filter { $0.confidence > 0.3 && !skip.contains($0.identifier) }
            .prefix(5)
            .map { $0.identifier.replacingOccurrences(of: "_", with: " ") }
        let lines: [String] = (txt.results ?? [])
            .compactMap { $0.topCandidates(1).first?.string }
            .filter { $0.count > 3 }
        let codes: [String] = (bar.results ?? []).compactMap { $0.payloadStringValue }
        let info = VisionInfo(labels: labels, texts: Array(lines.prefix(8)), codes: Array(codes.prefix(3)))
        DispatchQueue.main.async { done(info) }
    }
}

func fetchSuggestions(_ text: String, hl: String) async -> [String] {
    guard let url = URL(string: "https://suggestqueries.google.com/complete/search?client=firefox&hl=" + hl + "&q=" + encodeQuery(text)) else { return [] }
    do {
        let (d, _) = try await URLSession.shared.data(from: url)
        guard let arr = try JSONSerialization.jsonObject(with: d) as? [Any], arr.count > 1, let list = arr[1] as? [String] else { return [] }
        return Array(list.prefix(6))
    } catch {
        return []
    }
}

func buildAdvanced(base: String, exact: String, anyOf: String, none: String, site: String, filetype: String, intitle: String) -> String {
    var parts: [String] = []
    let b = base.trimmingCharacters(in: .whitespacesAndNewlines)
    if !b.isEmpty { parts.append(b) }
    let e = exact.trimmingCharacters(in: .whitespacesAndNewlines)
    if !e.isEmpty { parts.append("\"" + e + "\"") }
    let anys: [String] = anyOf.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    if anys.count == 1 { parts.append(anys[0]) }
    if anys.count > 1 { parts.append("(" + anys.joined(separator: " OR ") + ")") }
    let nots: [String] = none.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    for n in nots { parts.append("-" + n) }
    let s = site.trimmingCharacters(in: .whitespaces)
    if !s.isEmpty { parts.append("site:" + s) }
    let f = filetype.trimmingCharacters(in: .whitespaces)
    if !f.isEmpty { parts.append("filetype:" + f) }
    let t = intitle.trimmingCharacters(in: .whitespacesAndNewlines)
    if !t.isEmpty { parts.append(t.contains(" ") ? "intitle:\"" + t + "\"" : "intitle:" + t) }
    return parts.joined(separator: " ")
}

struct CameraPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = .camera
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ u: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(self) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ p: CameraPicker) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let i = info[.originalImage] as? UIImage { parent.onPick(i) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct AIConfig {
    var provider: String
    var gKey: String
    var gModel: String
    var oaBase: String
    var oaKey: String
    var oaModel: String

    func configured(_ p: String) -> Bool {
        if p == "openai" { return !oaBase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return !gKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    var ready: Bool {
        configured("gemini") || configured("openai")
    }
    func ask(system: String, user: String, imageB64: String?) async throws -> AIOut {
        var order: [String] = []
        if configured(provider) { order.append(provider) }
        let other: String = provider == "openai" ? "gemini" : "openai"
        if configured(other) { order.append(other) }
        if order.isEmpty { throw AIError.bad("Önce ⚙️ Ayarlar’dan Gemini ya da OpenAI uyumlu bir sağlayıcı bağla.") }
        var errs: [String] = []
        for p in order {
            do {
                return try await askAI(provider: p, system: system, user: user, imageB64: imageB64, gKey: gKey, gModel: gModel, oaBase: oaBase, oaKey: oaKey, oaModel: oaModel)
            } catch AIError.bad(let m) {
                errs.append(m)
            }
        }
        throw AIError.bad(errs.joined(separator: "\n"))
    }
}

// MARK: - Robust remote images

final class ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()
    private init() {
        cache.countLimit = 400
        cache.totalCostLimit = 150 * 1024 * 1024
    }
    func get(_ k: String) -> UIImage? { cache.object(forKey: k as NSString) }
    func set(_ k: String, _ img: UIImage) {
        let cost: Int = Int(img.size.width * img.size.height * 4)
        cache.setObject(img, forKey: k as NSString, cost: cost)
    }
}

enum ImgErr: Error { case bad }

func downsampleImage(_ data: Data, _ maxPixel: CGFloat) -> UIImage? {
    let srcOpts: [CFString: Any] = [kCGImageSourceShouldCache: false]
    guard let src = CGImageSourceCreateWithData(data as CFData, srcOpts as CFDictionary) else { return nil }
    let opts: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: maxPixel
    ]
    guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else { return nil }
    return UIImage(cgImage: cg)
}

func fetchImage(_ urlString: String, referer: String?, maxPixel: CGFloat) async throws -> UIImage {
    if let c = ImageCache.shared.get(urlString) { return c }
    guard let url = URL(string: urlString) else { throw ImgErr.bad }
    var req = URLRequest(url: url)
    req.timeoutInterval = 25
    req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
    req.setValue("image/avif,image/webp,image/apng,image/*,*/*;q=0.8", forHTTPHeaderField: "Accept")
    if let r = referer, let ru = URL(string: r), let scheme = ru.scheme, let host = ru.host {
        req.setValue(scheme + "://" + host + "/", forHTTPHeaderField: "Referer")
    }
    let (d, resp) = try await URLSession.shared.data(for: req)
    if let h = resp as? HTTPURLResponse, !(200...299).contains(h.statusCode) { throw ImgErr.bad }
    guard let img = downsampleImage(d, maxPixel) ?? UIImage(data: d) else { throw ImgErr.bad }
    ImageCache.shared.set(urlString, img)
    return img
}

struct RemoteImage: View {
    let urls: [String]
    var referer: String? = nil
    var maxPixel: CGFloat = 800
    var fill: Bool = false
    var showRetry: Bool = false
    var onDark: Bool = false
    @State private var image: UIImage?
    @State private var failed = false
    @State private var usedFallback = false
    @State private var attempt = 0

    private var chain: [(String, Bool)] {
        var out: [(String, Bool)] = []
        var seen = Set<String>()
        for (idx, u) in urls.enumerated() where !u.isEmpty {
            var variants: [String] = [u]
            if u.hasPrefix("http://") { variants.append("https://" + String(u.dropFirst(7))) }
            for v in variants where !seen.contains(v) {
                seen.insert(v)
                out.append((v, idx == 0))
            }
        }
        return out
    }

    private var taskKey: String { urls.joined(separator: "|") + "#" + String(attempt) }

    private func load() async {
        let c = chain
        if c.isEmpty {
            failed = true
            return
        }
        var shownFallback = false
        for (u, primary) in c {
            if let cached = ImageCache.shared.get(u) {
                image = cached
                failed = false
                usedFallback = !primary
                if primary { return }
                shownFallback = true
                break
            }
        }
        if !shownFallback {
            image = nil
            failed = false
            usedFallback = false
        }
        for (u, primary) in c {
            if shownFallback && !primary { break }
            if Task.isCancelled { return }
            do {
                let img = try await fetchImage(u, referer: referer, maxPixel: maxPixel)
                if Task.isCancelled { return }
                image = img
                failed = false
                usedFallback = !primary
                return
            } catch {
                if Task.isCancelled { return }
                if let e = error as? URLError, e.code == .cancelled { return }
            }
        }
        if image == nil && !Task.isCancelled { failed = true }
    }

    var body: some View {
        ZStack {
            if let img = image {
                if fill {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    Image(uiImage: img).resizable().scaledToFit()
                }
            } else if failed {
                VStack(spacing: 8) {
                    Image(systemName: "photo")
                        .font(.system(size: 24))
                        .foregroundColor(onDark ? Color.white.opacity(0.7) : Theme.sub)
                    if showRetry {
                        Text("Görsel yüklenemedi")
                            .font(.caption)
                            .foregroundColor(onDark ? Color.white : Theme.sub)
                        Button("Tekrar dene") {
                            failed = false
                            attempt += 1
                        }
                        .buttonStyle(TonalButtonStyle())
                    }
                }
            } else if showRetry {
                ProgressView().tint(onDark ? Color.white : Theme.accent)
            } else {
                Theme.field
            }
        }
        .overlay(alignment: .top) {
            if usedFallback && image != nil && showRetry {
                Text("Tam boyutlu görsel açılamadı, önizleme gösteriliyor")
                    .font(.caption2)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.black.opacity(0.6), in: Capsule())
                    .padding(.top, 8)
            }
        }
        .task(id: taskKey) { await load() }
    }
}

// MARK: - Store

@MainActor
final class Store: ObservableObject {
    @Published var q = ""
    @Published var loading = false
    @Published var loadingMore = false
    @Published var error: String?
    @Published var web: [Hit] = []
    @Published var pics: [Pic] = []
    @Published var news: [NewsItem] = []
    @Published var videos: [VideoItem] = []
    @Published var shop: [ShopItem] = []
    @Published var places: [PlaceItem] = []
    @Published var answer: AnswerBox?
    @Published var kg: KG?
    @Published var paa: [PAA] = []
    @Published var related: [String] = []
    @Published var suggestions: [String] = []
    private var pages: [SearchKind: Int] = [:]
    private var loadedKinds: Set<SearchKind> = []
    private var sig = ""
    private var suggestTask: Task<Void, Never>?
    private var gen = 0

    func reset() {
        gen += 1
        clear()
        q = ""
        suggestions = []
        sig = ""
        loading = false
        loadingMore = false
        suggestTask?.cancel()
    }

    func clear() {
        web = []
        pics = []
        news = []
        videos = []
        shop = []
        places = []
        answer = nil
        kg = nil
        paa = []
        related = []
        pages = [:]
        loadedKinds = []
        error = nil
    }

    func has(_ k: SearchKind) -> Bool {
        switch k {
        case .web: return !web.isEmpty
        case .images: return !pics.isEmpty
        case .news: return !news.isEmpty
        case .videos: return !videos.isEmpty
        case .shopping: return !shop.isEmpty
        case .places: return !places.isEmpty
        }
    }

    func isLoaded(_ k: SearchKind) -> Bool { loadedKinds.contains(k) }

    func suggest(_ text: String, hl: String) {
        suggestTask?.cancel()
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.count < 2 {
            suggestions = []
            return
        }
        suggestTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            if Task.isCancelled { return }
            let r = await fetchSuggestions(t, hl: hl)
            if !Task.isCancelled { suggestions = r }
        }
    }

    // returns true when a network request was made
    func load(_ query: String, _ kind: SearchKind, _ cfg: SearchCfg, loadMore: Bool = false) async -> Bool {
        let newSig = query + "|" + cfg.gl + "|" + cfg.hl + "|" + cfg.tbs
        if newSig != sig {
            clear()
            sig = newSig
            q = query
        }
        if !loadMore && loadedKinds.contains(kind) { return false }
        let pg: Int = loadMore ? (pages[kind] ?? 1) + 1 : 1
        if loadMore { loadingMore = true } else { loading = true }
        error = nil
        let myGen = gen
        defer {
            if myGen == gen {
                loading = false
                loadingMore = false
            }
        }
        do {
            let r = try await call(kind, query, cfg, pg)
            if myGen != gen { return false }
            apply(r, kind, pg)
            pages[kind] = pg
            loadedKinds.insert(kind)
        } catch let e as NSError {
            if e.domain == "api" {
                switch e.code {
                case 400, 401, 403: error = "API anahtarı geçersiz ya da kredi bitti."
                case 429: error = "Çok sık istek gönderildi, biraz bekle."
                case 502, 503: error = "Arama servisi geçici olarak yanıt vermiyor, tekrar dene."
                default: error = "Servis hatası (\(e.code))."
                }
            } else if e.domain == NSURLErrorDomain {
                error = "Bağlantı hatası. İnternetini kontrol et."
            } else {
                error = "Sonuçlar okunamadı."
            }
        }
        return true
    }

    private func apply(_ r: SerperResp, _ kind: SearchKind, _ pg: Int) {
        switch kind {
        case .web:
            let items: [Hit] = r.organic?.items ?? []
            web = pg == 1 ? items : web + items
            if pg == 1 {
                answer = r.answerBox
                kg = r.knowledgeGraph
                paa = r.peopleAlsoAsk?.items ?? []
                related = (r.relatedSearches?.items ?? []).compactMap { $0.query }
            }
        case .images:
            let items: [Pic] = r.images?.items ?? []
            pics = pg == 1 ? items : pics + items
        case .news:
            let items: [NewsItem] = r.news?.items ?? []
            news = pg == 1 ? items : news + items
        case .videos:
            let items: [VideoItem] = r.videos?.items ?? []
            videos = pg == 1 ? items : videos + items
        case .shopping:
            let items: [ShopItem] = r.shopping?.items ?? []
            shop = pg == 1 ? items : shop + items
        case .places:
            let items: [PlaceItem] = r.places?.items ?? []
            places = pg == 1 ? items : places + items
        }
    }

    private func call(_ kind: SearchKind, _ query: String, _ cfg: SearchCfg, _ pg: Int) async throws -> SerperResp {
        var r = URLRequest(url: URL(string: "https://google.serper.dev/" + kind.endpoint)!)
        r.httpMethod = "POST"
        r.timeoutInterval = 30
        r.setValue(cfg.key.trimmingCharacters(in: .whitespacesAndNewlines), forHTTPHeaderField: "X-API-KEY")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = ["q": query, "gl": cfg.gl, "hl": cfg.hl, "page": pg]
        if !cfg.tbs.isEmpty { body["tbs"] = cfg.tbs }
        r.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (d, resp) = try await URLSession.shared.data(for: r)
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
            throw NSError(domain: "api", code: h.statusCode)
        }
        return try JSONDecoder().decode(SerperResp.self, from: d)
    }
}

// MARK: - Result rows

func joinNonEmpty(_ parts: [String], _ sep: String) -> String {
    parts.filter { !$0.isEmpty }.joined(separator: sep)
}

struct FaviconView: View {
    let host: String
    var body: some View {
        AsyncImage(url: URL(string: "https://www.google.com/s2/favicons?domain=" + host + "&sz=64")) { ph in
            if let i = ph.image {
                i.resizable().scaledToFit()
            } else {
                Image(systemName: "globe").foregroundColor(Theme.sub)
            }
        }
        .frame(width: 18, height: 18)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }
}

struct WebRow: View {
    let hit: Hit
    let saved: Bool
    let onOpen: () -> Void
    let onSave: () -> Void
    let onShare: () -> Void
    var body: some View {
        let host: String = hostOf(hit.link)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                FaviconView(host: host)
                Text(host).font(.caption).foregroundColor(Theme.sub).lineLimit(1)
                Spacer()
                Button(action: onSave) {
                    Image(systemName: saved ? "bookmark.fill" : "bookmark")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(.plain)
                .foregroundColor(Theme.accent)
            }
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(hit.title ?? "")
                        .font(.system(.headline, design: .rounded))
                        .foregroundColor(Theme.accent)
                        .multilineTextAlignment(.leading)
                    if let d = hit.date, !d.isEmpty {
                        Text(d).font(.caption2).foregroundColor(Theme.sub)
                    }
                    Text(hit.snippet ?? "")
                        .font(.subheadline)
                        .foregroundColor(Theme.text)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .contextMenu {
            Button("Paylaş") { onShare() }
            Button("Bağlantıyı kopyala") { UIPasteboard.general.string = hit.link ?? "" }
        }
    }
}

struct NewsRow: View {
    let item: NewsItem
    let onOpen: () -> Void
    let onSave: () -> Void
    let onShare: () -> Void
    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: 12) {
                if let u = item.imageUrl, !u.isEmpty {
                    RemoteImage(urls: [u], referer: item.link, maxPixel: 300, fill: true)
                        .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title ?? "")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Theme.text)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                    Text(joinNonEmpty([item.source ?? "", item.date ?? ""], " · "))
                        .font(.caption)
                        .foregroundColor(Theme.accent)
                    Text(item.snippet ?? "")
                        .font(.caption)
                        .foregroundColor(Theme.sub)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .cardStyle()
        .contextMenu {
            Button("Kaydet") { onSave() }
            Button("Paylaş") { onShare() }
            Button("Bağlantıyı kopyala") { UIPasteboard.general.string = item.link ?? "" }
        }
    }
}

struct VideoRow: View {
    let item: VideoItem
    let onOpen: () -> Void
    let onSave: () -> Void
    let onShare: () -> Void
    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    RemoteImage(urls: [item.imageUrl ?? ""], referer: item.link, maxPixel: 400, fill: true)
                        .frame(width: 128, height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    if let d = item.duration?.value, !d.isEmpty {
                        Text(d)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .padding(5)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title ?? "")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Theme.text)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                    Text(joinNonEmpty([item.channel ?? item.source ?? "", item.date ?? ""], " · "))
                        .font(.caption)
                        .foregroundColor(Theme.sub)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .cardStyle()
        .contextMenu {
            Button("Kaydet") { onSave() }
            Button("Paylaş") { onShare() }
            Button("Bağlantıyı kopyala") { UIPasteboard.general.string = item.link ?? "" }
        }
    }
}

struct ShopCard: View {
    let item: ShopItem
    let onOpen: () -> Void
    var body: some View {
        let price: String = item.price?.value ?? ""
        let rating: String = item.rating?.value ?? ""
        let count: String = item.ratingCount?.value ?? ""
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 6) {
                Color.clear
                    .frame(height: 120)
                    .overlay(RemoteImage(urls: [item.imageUrl ?? ""], referer: item.link, maxPixel: 400, fill: false))
                Text(item.title ?? "")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundColor(Theme.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if !price.isEmpty {
                    Text(price).font(.system(.subheadline, design: .rounded).weight(.bold)).foregroundColor(Theme.accent)
                }
                Text(item.source ?? "").font(.caption2).foregroundColor(Theme.sub).lineLimit(1)
                if !rating.isEmpty {
                    Text("★ " + rating + (count.isEmpty ? "" : " (" + count + ")")).font(.caption2).foregroundColor(Theme.sub)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .cardStyle()
    }
}

struct PlaceRow: View {
    let item: PlaceItem
    let onWeb: (String) -> Void
    private var ratingLine: String {
        let r: String = item.rating?.value ?? ""
        let c: String = item.ratingCount?.value ?? ""
        if r.isEmpty { return "" }
        return "★ " + r + (c.isEmpty ? "" : " (" + c + ")")
    }
    private func openMaps() {
        var url: String = "http://maps.apple.com/?q=" + encodeQuery(item.title ?? "")
        let la: String = item.latitude?.value ?? ""
        let lo: String = item.longitude?.value ?? ""
        if !la.isEmpty && !lo.isEmpty { url += "&ll=" + la + "," + lo }
        if let u = URL(string: url) { UIApplication.shared.open(u) }
    }
    private func call(_ p: String) {
        let digits: String = p.filter { "+0123456789".contains($0) }
        if let u = URL(string: "tel://" + digits) { UIApplication.shared.open(u) }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.title ?? "").font(.system(.headline, design: .rounded)).foregroundColor(Theme.text)
            if !ratingLine.isEmpty {
                Text(ratingLine).font(.subheadline).foregroundColor(Theme.accent)
            }
            if let c = item.category, !c.isEmpty {
                Text(c).font(.caption).foregroundColor(Theme.sub)
            }
            if let a = item.address, !a.isEmpty {
                Text(a).font(.footnote).foregroundColor(Theme.sub)
            }
            HStack(spacing: 8) {
                Button { openMaps() } label: { Label("Yol tarifi", systemImage: "location.fill") }
                    .buttonStyle(TonalButtonStyle())
                if let p = item.phoneNumber, !p.isEmpty {
                    Button { call(p) } label: { Image(systemName: "phone.fill") }
                        .buttonStyle(IconButtonStyle())
                }
                if let w = item.website, !w.isEmpty {
                    Button { onWeb(w) } label: { Image(systemName: "safari") }
                        .buttonStyle(IconButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct AnswerCard: View {
    let box: AnswerBox
    let onOpen: (String) -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Hızlı cevap", systemImage: "bolt.fill")
                .font(.system(.caption, design: .rounded).weight(.semibold))
                .foregroundColor(Theme.accent)
            if let a = box.answer, !a.isEmpty {
                Text(a).font(.system(.title3, design: .rounded).weight(.semibold)).foregroundColor(Theme.text)
            }
            if let s = box.snippet, !s.isEmpty {
                Text(s).font(.subheadline).foregroundColor(Theme.text)
            }
            if let t = box.title, !t.isEmpty {
                Text(t).font(.caption).foregroundColor(Theme.sub)
            }
            if let l = box.link, !l.isEmpty {
                Button { onOpen(l) } label: { Label(hostOf(l), systemImage: "arrow.up.right") }
                    .buttonStyle(TonalButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct KGCard: View {
    let kg: KG
    let onOpen: (String) -> Void
    var body: some View {
        let attrs: [(String, String)] = (kg.attributes ?? [:]).sorted { $0.key < $1.key }.prefix(6).map { ($0.key, $0.value) }
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                if let u = kg.imageUrl, !u.isEmpty {
                    RemoteImage(urls: [u], referer: kg.website, maxPixel: 300, fill: true)
                        .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(kg.title ?? "").font(.system(.title3, design: .rounded).weight(.bold)).foregroundColor(Theme.text)
                    if let t = kg.type, !t.isEmpty {
                        Text(t).font(.caption).foregroundColor(Theme.sub)
                    }
                }
            }
            if let d = kg.description, !d.isEmpty {
                Text(d).font(.subheadline).foregroundColor(Theme.text).lineLimit(6)
            }
            ForEach(attrs.indices, id: \.self) { i in
                HStack(alignment: .top, spacing: 6) {
                    Text(attrs[i].0 + ":").font(.caption).foregroundColor(Theme.sub)
                    Text(attrs[i].1).font(.caption).foregroundColor(Theme.text)
                }
            }
            if let w = kg.website, !w.isEmpty {
                Button { onOpen(w) } label: { Label(hostOf(w), systemImage: "safari") }
                    .buttonStyle(TonalButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

struct PicCell: View {
    let pic: Pic
    let onTap: () -> Void
    var body: some View {
        Button(action: onTap) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay(RemoteImage(urls: [pic.thumbnailUrl ?? "", pic.imageUrl ?? ""], referer: pic.link, maxPixel: 400, fill: true))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Sheets

enum VSheet: Identifiable {
    case safari(URL)
    case share(String)
    var id: String {
        switch self {
        case .safari(let u): return "s" + u.absoluteString
        case .share(let t): return "t" + t
        }
    }
}

struct ImageViewer: View {
    let pics: [Pic]
    @State var index: Int
    @State private var vsheet: VSheet?
    @State private var note = ""
    @Environment(\.dismiss) private var dismiss

    private var current: Pic {
        pics.indices.contains(index) ? pics[index] : Pic()
    }
    private var currentImageURL: String {
        current.imageUrl ?? current.thumbnailUrl ?? ""
    }

    private func saveToPhotos() {
        guard let u = URL(string: currentImageURL) else { return }
        note = "İndiriliyor…"
        Task {
            if let (d, _) = try? await URLSession.shared.data(from: u), let img = UIImage(data: d) {
                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                note = "Fotoğraflara kaydedildi"
            } else {
                note = "Görsel indirilemedi"
            }
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(current.title ?? "").font(.system(.subheadline, design: .rounded).weight(.semibold)).foregroundColor(Theme.text).lineLimit(2)
            Text(joinNonEmpty([current.source ?? "", hostOf(current.link)], " · ")).font(.caption).foregroundColor(Theme.sub)
            HStack(spacing: 8) {
                Button {
                    if let u = URL(string: current.link ?? "") { vsheet = .safari(u) }
                } label: {
                    Label("Kaynağı aç", systemImage: "arrow.up.right")
                }
                .buttonStyle(PrimaryButtonStyle(fill: true))
                Button { vsheet = .share(current.link ?? currentImageURL) } label: { Image(systemName: "square.and.arrow.up") }
                    .buttonStyle(IconButtonStyle())
                Button { saveToPhotos() } label: { Image(systemName: "arrow.down.to.line") }
                    .buttonStyle(IconButtonStyle())
            }
            Menu {
                ForEach(URLReverse.allCases) { r in
                    Button(r.rawValue) {
                        if let u = r.url(currentImageURL) { vsheet = .safari(u) }
                    }
                }
            } label: {
                Label("Bu görselle ara", systemImage: "magnifyingglass")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            if !note.isEmpty {
                Text(note).font(.caption).foregroundColor(Theme.sub)
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
        .padding(12)
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                TabView(selection: $index) {
                    ForEach(pics.indices, id: \.self) { i in
                        Group {
                            if abs(i - index) <= 1 {
                                RemoteImage(urls: [pics[i].imageUrl ?? "", pics[i].thumbnailUrl ?? ""], referer: pics[i].link, maxPixel: 2000, fill: false, showRetry: true, onDark: true)
                            } else {
                                Color.clear
                            }
                        }
                        .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                VStack {
                    Spacer()
                    controls
                }
            }
            .navigationTitle("\(index + 1) / \(pics.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
        }
        .sheet(item: $vsheet) { s in
            switch s {
            case .safari(let u): SafariView(url: u).ignoresSafeArea()
            case .share(let t): ActivityView(text: t)
            }
        }
    }
}

enum ISheet: Identifiable {
    case photo
    case camera
    case web
    case safari(URL)
    var id: String {
        switch self {
        case .photo: return "p"
        case .camera: return "c"
        case .web: return "w"
        case .safari(let u): return "s" + u.absoluteString
        }
    }
}

@MainActor
struct ImageSearchSheet: View {
    let ai: AIConfig
    let onSearch: (String) -> Void
    @State private var image: UIImage?
    @State private var info = VisionInfo(labels: [], texts: [], codes: [])
    @State private var rev = Reverse.lens
    @State private var isheet: ISheet?
    @State private var aiBusy = false
    @State private var aiText = ""
    @State private var aiQueries: [String] = []
    @State private var aiErr: String?
    @StateObject private var br = Browser()
    @Environment(\.dismiss) private var dismiss

    private func setImage(_ img: UIImage) {
        image = img
        info = VisionInfo(labels: [], texts: [], codes: [])
        aiText = ""
        aiQueries = []
        aiErr = nil
        analyzeImage(img) { r in info = r }
    }

    private func clearAll() {
        image = nil
        info = VisionInfo(labels: [], texts: [], codes: [])
        aiText = ""
        aiQueries = []
        aiErr = nil
        aiBusy = false
    }

    private func reverse() {
        guard let img = image else { return }
        let r = rev.page(jpegBase64(img))
        br.loadHTML(r.html, base: r.base)
        isheet = .web
    }

    private func describe() {
        guard let img = image else { return }
        aiBusy = true
        aiErr = nil
        aiText = ""
        aiQueries = []
        let b64 = jpegBase64(img)
        let cfg = ai
        Task {
            do {
                let sys = "You help people search the web with an image. Describe what is visible in 2-3 sentences (objects, visible text, brands, places, distinctive details; never name real people, only describe them). Then output 4 concise web search queries, one per line, each starting with 'Q: ' (one of them in English). Write the description in Turkish."
                let r = try await cfg.ask(system: sys, user: "Analyze this image.", imageB64: b64)
                var desc: [String] = []
                var qs: [String] = []
                for line in r.text.components(separatedBy: "\n") {
                    let t = line.trimmingCharacters(in: .whitespaces)
                    if t.hasPrefix("Q:") {
                        qs.append(String(t.dropFirst(2)).trimmingCharacters(in: .whitespaces))
                    } else if !t.isEmpty {
                        desc.append(t)
                    }
                }
                aiText = desc.joined(separator: "\n")
                aiQueries = qs.filter { !$0.isEmpty }
            } catch AIError.bad(let m) {
                aiErr = m
            } catch {
                aiErr = "Bağlantı hatası."
            }
            aiBusy = false
        }
    }

    private var pickCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let img = image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 240)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                Text("Bir görsel seç ya da fotoğraf çek. Telefon görseldeki nesneleri, yazıları ve QR kodlarını okur; sonra web’de eşleşenleri arayabilirsin.")
                    .font(.footnote)
                    .foregroundColor(Theme.sub)
            }
            HStack(spacing: 10) {
                Button { isheet = .photo } label: { Label("Galeri", systemImage: "photo.on.rectangle") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
                Button { isheet = .camera } label: { Label("Kamera", systemImage: "camera") }
                    .buttonStyle(TonalButtonStyle(fill: true))
                    .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func group(_ title: String, _ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundColor(Theme.sub)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(items.indices, id: \.self) { i in
                    Button {
                        if let u = URL(string: items[i]), u.scheme?.hasPrefix("http") == true {
                            isheet = .safari(u)
                        } else {
                            onSearch(items[i])
                            dismiss()
                        }
                    } label: {
                        Chip(text: items[i], on: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var detectedCard: some View {
        let empty: Bool = info.labels.isEmpty && info.texts.isEmpty && info.codes.isEmpty
        return VStack(alignment: .leading, spacing: 12) {
            Text("Algılananlar").font(.system(.headline, design: .rounded))
            if empty {
                Text("Henüz bir şey algılanmadı.").font(.footnote).foregroundColor(Theme.sub)
            }
            if !info.codes.isEmpty { group("QR / barkod", info.codes) }
            if !info.texts.isEmpty { group("Görseldeki yazılar", info.texts) }
            if !info.labels.isEmpty { group("Nesneler (İngilizce)", info.labels) }
            if !info.texts.isEmpty {
                Button("Yazıları kopyala") { UIPasteboard.general.string = info.texts.joined(separator: "\n") }
                    .buttonStyle(GhostButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var reverseCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Web’de eşleştir").font(.system(.headline, design: .rounded))
            SegPick(options: Reverse.allCases, label: { $0.rawValue }, selection: $rev)
            Button { reverse() } label: { Label("Eşleştir", systemImage: "magnifyingglass") }
                .buttonStyle(PrimaryButtonStyle(fill: true))
            Text("Görsel seçtiğin serviste açılır, sonuçlar o sitede görünür.").font(.caption).foregroundColor(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("AI ile tanımla").font(.system(.headline, design: .rounded))
            Button { describe() } label: { Label("Görseli tanımla, sorgu öner", systemImage: "sparkles") }
                .buttonStyle(TonalButtonStyle(fill: true))
                .disabled(aiBusy)
            if aiBusy {
                HStack {
                    ProgressView()
                    Text("İnceleniyor…").font(.footnote).foregroundColor(Theme.sub)
                }
            }
            if let e = aiErr {
                Text(e).font(.footnote).foregroundColor(.red)
            }
            if !aiText.isEmpty {
                Text(aiText).font(.subheadline).foregroundColor(Theme.text).textSelection(.enabled)
            }
            if !aiQueries.isEmpty {
                group("Önerilen aramalar", aiQueries)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        pickCard
                        if image != nil {
                            detectedCard
                            reverseCard
                            if ai.ready { aiCard }
                        }
                    }
                    .padding(12)
                }
            }
            .navigationTitle("Görselle ara")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button { clearAll() } label: { Image(systemName: "arrow.counterclockwise") }
                        .disabled(image == nil)
                        .accessibilityLabel("Sıfırla")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Bitti") { dismiss() }
                }
            }
        }
        .sheet(item: $isheet) { s in
            switch s {
            case .photo: PhotoPicker { img in setImage(img) }
            case .camera: CameraPicker { img in setImage(img) }
            case .web: WebSheet(br: br)
            case .safari(let u): SafariView(url: u).ignoresSafeArea()
            }
        }
    }
}

struct AdvancedSheet: View {
    let initial: String
    let onApply: (String) -> Void
    @State private var base = ""
    @State private var exact = ""
    @State private var anyOf = ""
    @State private var none = ""
    @State private var site = ""
    @State private var filetype = ""
    @State private var intitle = ""
    @Environment(\.dismiss) private var dismiss

    private var built: String {
        buildAdvanced(base: base, exact: exact, anyOf: anyOf, none: none, site: site, filetype: filetype, intitle: intitle)
    }

    private func field(_ title: String, _ hint: String, _ text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(.subheadline, design: .rounded).weight(.semibold)).foregroundColor(Theme.text)
            TextField(hint, text: text)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .inputStyle()
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 12) {
                            field("Aranan", "ana kelimeler", $base)
                            field("Tam ifade", "bu cümle aynen geçsin", $exact)
                            field("Şunlardan biri", "kelime1, kelime2 (virgülle)", $anyOf)
                            field("Şunlar olmasın", "kelime1, kelime2 (virgülle)", $none)
                            field("Site", "ör. wikipedia.org", $site)
                            field("Başlıkta geçsin", "ör. rehber", $intitle)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Dosya türü").font(.system(.subheadline, design: .rounded).weight(.semibold)).foregroundColor(Theme.text)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 6)], alignment: .leading, spacing: 6) {
                                    ForEach(["pdf", "doc", "xls", "ppt", "txt"], id: \.self) { f in
                                        Button { filetype = filetype == f ? "" : f } label: {
                                            Chip(text: f, on: filetype == f)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Oluşan arama").font(.system(.headline, design: .rounded))
                            Text(built.isEmpty ? "Henüz bir şey yazmadın." : built)
                                .font(.system(.footnote, design: .monospaced))
                                .foregroundColor(Theme.text)
                                .textSelection(.enabled)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            Button {
                                onApply(built)
                                dismiss()
                            } label: {
                                Label("Ara", systemImage: "magnifyingglass")
                            }
                            .buttonStyle(PrimaryButtonStyle(fill: true))
                            .disabled(built.isEmpty)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                    }
                    .padding(12)
                }
            }
            .navigationTitle("Gelişmiş arama")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
            .onAppear { if base.isEmpty { base = initial } }
        }
    }
}

struct LibrarySheet: View {
    @Binding var history: [String]
    @Binding var links: [SavedLink]
    let onSearch: (String) -> Void
    let onOpen: (String) -> Void
    @State private var tab = 0
    @State private var query = ""
    @Environment(\.dismiss) private var dismiss

    private var filteredHistory: [String] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return q.isEmpty ? history : history.filter { $0.localizedCaseInsensitiveContains(q) }
    }
    private var filteredLinks: [SavedLink] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return links }
        return links.filter { $0.title.localizedCaseInsensitiveContains(q) || $0.url.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 12) {
                        SegPick(options: [0, 1], label: { $0 == 0 ? "Geçmiş" : "Kayıtlı" }, selection: $tab)
                        if tab == 0 {
                            if filteredHistory.isEmpty {
                                Text("Geçmiş boş.").foregroundColor(Theme.sub).padding()
                            }
                            ForEach(filteredHistory.indices, id: \.self) { i in
                                let h: String = filteredHistory[i]
                                HStack(spacing: 10) {
                                    Button {
                                        onSearch(h)
                                        dismiss()
                                    } label: {
                                        HStack {
                                            Image(systemName: "clock").foregroundColor(Theme.sub)
                                            Text(h).foregroundColor(Theme.text).multilineTextAlignment(.leading)
                                            Spacer()
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    Button { history.removeAll { $0 == h } } label: { Image(systemName: "xmark") }
                                        .buttonStyle(IconButtonStyle(tint: Color.red))
                                }
                                .padding(12)
                                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
                            }
                            if !history.isEmpty {
                                Button("Geçmişi temizle") { history = [] }.buttonStyle(TonalButtonStyle(fill: true, tint: Color.red))
                            }
                        } else {
                            if filteredLinks.isEmpty {
                                Text("Kayıtlı bağlantı yok. Sonuçlardaki işaret simgesiyle kaydedebilirsin.")
                                    .font(.footnote).foregroundColor(Theme.sub).padding()
                            }
                            ForEach(filteredLinks) { l in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(l.title).font(.system(.headline, design: .rounded)).foregroundColor(Theme.text)
                                    Text(hostOf(l.url)).font(.caption).foregroundColor(Theme.sub)
                                    if !l.sub.isEmpty {
                                        Text(l.sub).font(.footnote).foregroundColor(Theme.sub).lineLimit(3)
                                    }
                                    HStack {
                                        Button("Aç") {
                                            onOpen(l.url)
                                        }
                                        .buttonStyle(TonalButtonStyle())
                                        Button("Kopyala") { UIPasteboard.general.string = l.url }
                                            .buttonStyle(GhostButtonStyle())
                                        Spacer()
                                        Button { links.removeAll { $0.id == l.id } } label: { Image(systemName: "trash") }
                                            .buttonStyle(IconButtonStyle(tint: Color.red))
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .cardStyle()
                            }
                        }
                    }
                    .padding(12)
                }
            }
            .searchable(text: $query)
            .navigationTitle("Geçmiş ve kayıtlılar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
        }
    }
}

struct SettingsView: View {
    @Binding var key: String
    @Binding var region: String
    @Binding var engine: Engine
    @Binding var appearance: String
    @Binding var provider: String
    @Binding var gKey: String
    @Binding var gModel: String
    @Binding var oaBase: String
    @Binding var oaKey: String
    @Binding var oaModel: String
    let reqCount: Int
    let onClear: () -> Void
    let onResetAll: () -> Void
    let onTest: () async -> String
    @State private var testing = false
    @State private var result = ""
    @State private var confirmReset = false
    @Environment(\.dismiss) private var dismiss

    private func section<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
    }

    private func tf(_ title: String, _ text: Binding<String>) -> some View {
        TextField(title, text: text)
            .textInputAutocapitalization(.never)
            .disableAutocorrection(true)
            .inputStyle()
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 14) {
                        section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Serper arama anahtarı").font(.system(.headline, design: .rounded))
                                tf("Anahtar", $key)
                                Link("serper.dev’den ücretsiz anahtar al", destination: URL(string: "https://serper.dev")!)
                                Text("Anahtarla sonuçlar uygulamanın içinde listelenir. Web, görsel, haber ve video araması 1 kredi, yerler genelde 2 kredi harcar. Anahtar yalnızca bu cihazda saklanır. Anahtar yoksa aramalar Safari penceresinde açılır.")
                                    .font(.caption).foregroundColor(Theme.sub)
                            }
                        }
                        section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Bölge ve motor").font(.system(.headline, design: .rounded))
                                Picker("Bölge", selection: $region) {
                                    Text("Türkiye").tag("tr")
                                    Text("Global (İngilizce)").tag("us")
                                    Text("Almanya").tag("de")
                                    Text("İngiltere").tag("gb")
                                    Text("Fransa").tag("fr")
                                }
                                .pickerStyle(.menu)
                                .tonalPill()
                                Text("Anahtarsız modda kullanılacak motor").font(.caption).foregroundColor(Theme.sub)
                                SegPick(options: Engine.allCases, label: { $0.rawValue }, selection: $engine)
                            }
                        }
                        section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Yapay zekâ (isteğe bağlı)").font(.system(.headline, design: .rounded))
                                SegPick(options: ["gemini", "openai"], label: { $0 == "openai" ? "OpenAI uyumlu" : "Gemini" }, selection: $provider)
                                if provider == "openai" {
                                    tf("Adres (…/v1)", $oaBase)
                                    tf("Anahtar", $oaKey)
                                    tf("Model (ör. openrouter/free)", $oaModel)
                                    Text("OpenRouter için adres https://openrouter.ai/api/v1, model openrouter/free.").font(.caption).foregroundColor(Theme.sub)
                                } else {
                                    tf("Gemini anahtarı", $gKey)
                                    tf("Model", $gModel)
                                    Link("Anahtar al", destination: URL(string: "https://aistudio.google.com/apikey")!)
                                }
                                Text("AI özeti ve görsel tanımlama için kullanılır. Kullandığında arama sonuçları ve seçtiğin görsel seçili servise gönderilir.")
                                    .font(.caption).foregroundColor(Theme.sub)
                                Button(testing ? "Deneniyor…" : "Yapay zekâ bağlantısını test et") {
                                    testing = true
                                    result = ""
                                    Task {
                                        result = await onTest()
                                        testing = false
                                    }
                                }
                                .buttonStyle(TonalButtonStyle(fill: true))
                                .disabled(testing)
                                if !result.isEmpty { Text(result).font(.footnote).foregroundColor(Theme.text) }
                            }
                        }
                        section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Görünüm").font(.system(.headline, design: .rounded))
                                SegPick(options: ["dark", "light", "system"], label: { $0 == "dark" ? "Koyu" : ($0 == "light" ? "Açık" : "Sistem") }, selection: $appearance)
                            }
                        }
                        section {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Kullanım ve veriler").font(.system(.headline, design: .rounded))
                                Text("Bu cihazdan Serper’a gönderilen istek: \(reqCount)").font(.footnote).foregroundColor(Theme.sub)
                                Button("Geçmişi ve kayıtlıları sil") { onClear() }
                                    .buttonStyle(TonalButtonStyle(fill: true, tint: Color.red))
                                Button("Tüm ayarları sıfırla") { confirmReset = true }
                                    .buttonStyle(TonalButtonStyle(fill: true, tint: Color.red))
                            }
                        }
                    }
                    .padding(12)
                }
            }
            .navigationTitle("Ayarlar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
            .confirmationDialog("Tüm ayarlar sıfırlansın mı?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Sıfırla", role: .destructive) { onResetAll() }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("API anahtarları, ayarlar, geçmiş ve kayıtlılar silinir.")
            }
        }
    }
}

// MARK: - Main screen

enum Sheet: Identifiable {
    case settings
    case library
    case advanced
    case imageSearch
    case viewer(Int)
    case safari(URL)
    case share(String)
    var id: String {
        switch self {
        case .settings: return "settings"
        case .library: return "library"
        case .advanced: return "advanced"
        case .imageSearch: return "imageSearch"
        case .viewer(let i): return "viewer\(i)"
        case .safari(let u): return "safari" + u.absoluteString
        case .share(let t): return "share" + String(t.hashValue)
        }
    }
}

@MainActor
struct ContentView: View {
    @AppStorage("serperKey") private var key = ""
    @AppStorage("region") private var region = "tr"
    @AppStorage("engine") private var engine = Engine.google
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("provider") private var provider = "gemini"
    @AppStorage("gKey") private var gKey = ""
    @AppStorage("gModel") private var gModel = "gemini-flash-latest"
    @AppStorage("oaBase") private var oaBase = ""
    @AppStorage("oaKey") private var oaKey = ""
    @AppStorage("oaModel") private var oaModel = "auto"
    @AppStorage("hist") private var histJSON = "[]"
    @AppStorage("links") private var linksJSON = "[]"
    @AppStorage("reqCount") private var reqCount = 0
    @StateObject private var store = Store()
    @State private var q = ""
    @State private var kind = SearchKind.web
    @State private var tbs = ""
    @State private var sheet: Sheet?
    @State private var aiText = ""
    @State private var aiBusy = false
    @State private var aiErr: String?
    @State private var aiToken = 0
    @FocusState private var focused: Bool

    // MARK: state helpers

    private var hasKey: Bool { !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    private var hl: String {
        switch region {
        case "us", "gb": return "en"
        case "de": return "de"
        case "fr": return "fr"
        default: return "tr"
        }
    }
    private var cfg: SearchCfg { SearchCfg(key: key, gl: region, hl: hl, tbs: tbs) }
    private var aiCfg: AIConfig {
        AIConfig(provider: provider, gKey: gKey, gModel: gModel, oaBase: oaBase, oaKey: oaKey, oaModel: oaModel)
    }
    private var schemePref: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "system": return nil
        default: return .dark
        }
    }

    private var history: [String] {
        get { (try? JSONDecoder().decode([String].self, from: Data(histJSON.utf8))) ?? [] }
        nonmutating set {
            if let d = try? JSONEncoder().encode(newValue), let s = String(data: d, encoding: .utf8) { histJSON = s }
        }
    }
    private var links: [SavedLink] {
        get { (try? JSONDecoder().decode([SavedLink].self, from: Data(linksJSON.utf8))) ?? [] }
        nonmutating set {
            if let d = try? JSONEncoder().encode(newValue), let s = String(data: d, encoding: .utf8) { linksJSON = s }
        }
    }

    private func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func resetSearch() {
        tap()
        aiToken += 1
        store.reset()
        q = ""
        kind = .web
        tbs = ""
        aiText = ""
        aiErr = nil
        aiBusy = false
        focused = false
    }

    private func resetAll() {
        resetSearch()
        key = ""
        region = "tr"
        engine = .google
        appearance = "dark"
        provider = "gemini"
        gKey = ""
        gModel = "gemini-flash-latest"
        oaBase = ""
        oaKey = ""
        oaModel = "auto"
        history = []
        links = []
        reqCount = 0
    }

    private func addHistory(_ t: String) {
        var h: [String] = history
        h.removeAll { $0.caseInsensitiveCompare(t) == .orderedSame }
        h.insert(t, at: 0)
        history = Array(h.prefix(40))
    }

    private func saveLink(title: String, url: String, sub: String) {
        if url.isEmpty { return }
        var l: [SavedLink] = links
        if let i = l.firstIndex(where: { $0.url == url }) {
            l.remove(at: i)
        } else {
            l.insert(SavedLink(title: title, url: url, sub: sub), at: 0)
        }
        links = Array(l.prefix(200))
        tap()
    }

    private func present(_ s: Sheet) {
        if sheet == nil {
            sheet = s
        } else {
            sheet = nil
            Task {
                try? await Task.sleep(nanoseconds: 450_000_000)
                sheet = s
            }
        }
    }

    private func open(_ s: String?) {
        if let s = s, let u = URL(string: s), u.scheme?.hasPrefix("http") == true { present(.safari(u)) }
    }

    // MARK: actions

    private func runLoad(_ query: String, more: Bool) {
        let t = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return }
        let k = kind
        let c = cfg
        Task {
            let did = await store.load(t, k, c, loadMore: more)
            if did { reqCount += (k == .places ? 2 : 1) }
        }
    }

    private func search(_ text: String? = nil, kindOverride: SearchKind? = nil) {
        let t = (text ?? q).trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return }
        q = t
        if let k = kindOverride { kind = k }
        focused = false
        store.suggestions = []
        addHistory(t)
        aiText = ""
        aiErr = nil
        if hasKey {
            runLoad(t, more: false)
        } else if let u = URL(string: engine.url(t, kind)) {
            present(.safari(u))
        }
    }

    private func setKind(_ k: SearchKind) {
        tap()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { kind = k }
        if hasKey && !store.q.isEmpty && !store.isLoaded(k) {
            runLoad(store.q, more: false)
        }
    }

    private func summarize() {
        let hits: [Hit] = Array(store.web.prefix(8))
        if hits.isEmpty { return }
        aiBusy = true
        aiErr = nil
        aiText = ""
        aiToken += 1
        let tok: Int = aiToken
        var ctx: String = ""
        if let a = store.answer {
            let line: String = joinNonEmpty([a.answer ?? "", a.snippet ?? ""], " ")
            ctx += "Quick answer: \(line)\n"
        }
        if let k = store.kg, let d = k.description {
            let name: String = k.title ?? ""
            ctx += "Knowledge panel: \(name) - \(d)\n"
        }
        for i in hits.indices {
            let t: String = hits[i].title ?? ""
            let s: String = hits[i].snippet ?? ""
            let h: String = hostOf(hits[i].link)
            ctx += "[\(i + 1)] \(t) - \(s) (\(h))\n"
        }
        let query: String = store.q
        let cfgAI = aiCfg
        Task {
            do {
                let sys = "You are a careful research assistant. Answer the user's question using ONLY the numbered search results provided. Be concise (at most about 150 words), write in Turkish, and cite sources inline like [1] or [2]. If the results are insufficient or conflicting, say so plainly. Never invent facts."
                let r = try await cfgAI.ask(system: sys, user: "Question: \(query)\n\nSearch results:\n\(ctx)", imageB64: nil)
                if tok != aiToken { return }
                aiText = r.text
            } catch AIError.bad(let m) {
                if tok != aiToken { return }
                aiErr = m
            } catch {
                if tok != aiToken { return }
                aiErr = "Bağlantı hatası."
            }
            aiBusy = false
        }
    }

    private func testAI() async -> String {
        do {
            let r = try await aiCfg.ask(system: "Reply with the single word OK.", user: "ping", imageB64: nil)
            return "✓ Bağlantı tamam (" + r.via + ")."
        } catch AIError.bad(let m) {
            return "✗ " + m
        } catch {
            return "✗ Bağlantı hatası."
        }
    }

    // MARK: body

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                VStack(spacing: 10) {
                    header
                    ScrollView {
                        content
                            .padding(.horizontal, 12)
                            .padding(.bottom, 24)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { titleView }
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    Button { resetSearch() } label: { Image(systemName: "arrow.counterclockwise") }
                        .disabled(q.isEmpty && store.q.isEmpty)
                        .accessibilityLabel("Sıfırla")
                    Button { sheet = .library } label: { Image(systemName: "clock.arrow.circlepath") }
                        .accessibilityLabel("Geçmiş ve kayıtlılar")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { sheet = .settings } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("Ayarlar")
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(item: $sheet) { s in
            sheetContent(s).preferredColorScheme(schemePref)
        }
        .onChange(of: q) { new in
            if focused { store.suggest(new, hl: hl) }
        }
        .onChange(of: tbs) { _ in
            if hasKey && !store.q.isEmpty { runLoad(store.q, more: false) }
        }
        .onChange(of: region) { _ in
            if hasKey && !store.q.isEmpty { runLoad(store.q, more: false) }
        }
        .preferredColorScheme(schemePref)
    }

    @ViewBuilder
    private func sheetContent(_ s: Sheet) -> some View {
        switch s {
        case .settings:
            SettingsView(key: $key, region: $region, engine: $engine, appearance: $appearance, provider: $provider, gKey: $gKey, gModel: $gModel, oaBase: $oaBase, oaKey: $oaKey, oaModel: $oaModel, reqCount: reqCount, onClear: {
                history = []
                links = []
            }, onResetAll: { resetAll() }, onTest: { await testAI() })
        case .library:
            LibrarySheet(history: Binding(get: { history }, set: { history = $0 }), links: Binding(get: { links }, set: { links = $0 }), onSearch: { t in search(t) }, onOpen: { u in open(u) })
        case .advanced:
            AdvancedSheet(initial: q, onApply: { t in search(t) })
        case .imageSearch:
            ImageSearchSheet(ai: aiCfg, onSearch: { t in search(t) })
        case .viewer(let i):
            ImageViewer(pics: store.pics, index: i)
        case .safari(let u):
            SafariView(url: u).ignoresSafeArea()
        case .share(let t):
            ActivityView(text: t)
        }
    }

    private var titleView: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.gradient)
            Text("Net Arama").font(.system(.headline, design: .rounded))
        }
    }

    // MARK: header

    private var header: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundColor(Theme.sub)
                    TextField("Ne aramak istiyorsun?", text: $q)
                        .foregroundColor(Theme.text)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit { search() }
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                    if !q.isEmpty {
                        Button {
                            q = ""
                            store.suggestions = []
                        } label: {
                            Image(systemName: "xmark.circle.fill").foregroundColor(Theme.sub)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(Theme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(focused ? Theme.accent : Theme.stroke, lineWidth: focused ? 1.5 : 1)
                )
                Button { search() } label: { Image(systemName: "arrow.right") }
                    .buttonStyle(PrimaryButtonStyle())
            }
            if focused && !store.suggestions.isEmpty { suggestionsView }
            kindBar
            filterBar
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private var suggestionsView: some View {
        VStack(spacing: 0) {
            ForEach(store.suggestions.indices, id: \.self) { i in
                let s: String = store.suggestions[i]
                Button { search(s) } label: {
                    HStack {
                        Image(systemName: "magnifyingglass").font(.caption).foregroundColor(Theme.sub)
                        Text(s).foregroundColor(Theme.text)
                        Spacer()
                        Image(systemName: "arrow.up.left").font(.caption).foregroundColor(Theme.sub)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 14)
                }
                .buttonStyle(.plain)
                if i < store.suggestions.count - 1 { Divider() }
            }
        }
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.stroke, lineWidth: 1))
    }

    private var kindBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SearchKind.allCases) { k in
                    Button { setKind(k) } label: {
                        Chip(text: k.rawValue, on: kind == k, wide: false)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func pill(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            Text(text).font(.system(size: 13, weight: .semibold, design: .rounded))
        }
        .foregroundColor(Theme.accent)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.accent.opacity(0.13), in: Capsule())
    }

    private var timeLabel: String {
        switch tbs {
        case "qdr:d": return "Son 24 saat"
        case "qdr:w": return "Son hafta"
        case "qdr:m": return "Son ay"
        case "qdr:y": return "Son yıl"
        default: return "Her zaman"
        }
    }
    private var regionLabel: String {
        switch region {
        case "us": return "Global (EN)"
        case "de": return "Almanya"
        case "gb": return "İngiltere"
        case "fr": return "Fransa"
        default: return "Türkiye"
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Picker("Zaman", selection: $tbs) {
                        Text("Her zaman").tag("")
                        Text("Son 24 saat").tag("qdr:d")
                        Text("Son hafta").tag("qdr:w")
                        Text("Son ay").tag("qdr:m")
                        Text("Son yıl").tag("qdr:y")
                    }
                } label: {
                    pill("clock", timeLabel)
                }
                Menu {
                    Picker("Bölge", selection: $region) {
                        Text("Türkiye").tag("tr")
                        Text("Global (EN)").tag("us")
                        Text("Almanya").tag("de")
                        Text("İngiltere").tag("gb")
                        Text("Fransa").tag("fr")
                    }
                } label: {
                    pill("globe.europe.africa", regionLabel)
                }
                Button { sheet = .advanced } label: { pill("slider.horizontal.3", "Gelişmiş") }
                    .buttonStyle(.plain)
                Button { sheet = .imageSearch } label: { pill("camera.viewfinder", "Görselle ara") }
                    .buttonStyle(.plain)
                if !hasKey {
                    Menu {
                        Picker("Motor", selection: $engine) {
                            ForEach(Engine.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        pill("safari", engine.rawValue)
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }

    // MARK: content

    @ViewBuilder
    private var content: some View {
        if store.q.isEmpty && !store.loading {
            homeCards
        } else if store.loading && !store.has(kind) {
            ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
        } else if let e = store.error, !store.has(kind) {
            errorCard(e)
        } else {
            resultsList
        }
    }

    private var homeCards: some View {
        VStack(spacing: 14) {
            if !hasKey { keylessCard }
            if !history.isEmpty { recentCard }
            quickCard
            tipsCard
        }
    }

    private var keylessCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Anahtarsız mod", systemImage: "info.circle")
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .foregroundColor(Theme.accent)
            Text("Şu an aramalar Safari penceresinde açılıyor. Sonuçların uygulamanın içinde listelenmesi, hızlı cevap, bilgi kartı ve AI özeti için ⚙️ Ayarlar’dan Serper anahtarı ekle. Serper’a kayıtta ücretsiz deneme kredisi veriyor.")
                .font(.footnote)
                .foregroundColor(Theme.sub)
            Button { sheet = .settings } label: { Label("Anahtar ekle", systemImage: "key.fill") }
                .buttonStyle(TonalButtonStyle(fill: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var recentCard: some View {
        let items: [String] = Array(history.prefix(8))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Son aramalar").font(.system(.headline, design: .rounded))
                Spacer()
                Button("Tümü") { sheet = .library }
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundColor(Theme.accent)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(items.indices, id: \.self) { i in
                    Button { search(items[i]) } label: { Chip(text: items[i], on: false) }
                        .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var quickCard: some View {
        let quick: [(String, SearchKind)] = [
            ("Son dakika haberleri", .news),
            ("Yakınımdaki eczane", .places),
            ("iPhone fiyatları", .shopping),
            ("Komik kedi videoları", .videos),
            ("Doğa manzaraları", .images),
            ("Yapay zekâ nedir", .web)
        ]
        return VStack(alignment: .leading, spacing: 10) {
            Text("Hızlı başlangıç").font(.system(.headline, design: .rounded))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(quick.indices, id: \.self) { i in
                    Button {
                        q = quick[i].0
                        search(quick[i].0, kindOverride: quick[i].1)
                    } label: {
                        Chip(text: quick[i].0, on: false)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Daha net sonuç için").font(.system(.headline, design: .rounded))
            Text("Tırnak içine yazdığın ifade aynen aranır. Bir kelimeden önce - koyarsan o kelime sonuçlardan çıkar. site: ile belirli bir siteyi, filetype:pdf ile dosya türünü seçebilirsin. Gelişmiş arama bunları senin için yazar.")
                .font(.footnote)
                .foregroundColor(Theme.sub)
            Button { sheet = .advanced } label: { Label("Gelişmiş arama", systemImage: "slider.horizontal.3") }
                .buttonStyle(TonalButtonStyle(fill: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func errorCard(_ e: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(e).font(.subheadline).foregroundColor(.red)
            Button { runLoad(store.q, more: false) } label: { Label("Tekrar dene", systemImage: "arrow.clockwise") }
                .buttonStyle(TonalButtonStyle(fill: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var emptyCard: some View {
        Text("Sonuç bulunamadı. Farklı bir ifade ya da filtre dene.")
            .font(.subheadline)
            .foregroundColor(Theme.sub)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
    }

    private var moreButton: some View {
        Button { runLoad(store.q, more: true) } label: {
            if store.loadingMore {
                ProgressView()
            } else {
                Label("Daha fazla sonuç", systemImage: "arrow.down.circle")
            }
        }
        .buttonStyle(TonalButtonStyle(fill: true))
        .disabled(store.loadingMore)
    }

    @ViewBuilder
    private var resultsList: some View {
        switch kind {
        case .web: webList
        case .images: imageGrid
        case .news: newsList
        case .videos: videoList
        case .shopping: shopGrid
        case .places: placeList
        }
    }

    private var webList: some View {
        let saved: Set<String> = Set(links.map { $0.url })
        return VStack(spacing: 12) {
            if let a = store.answer, (a.answer ?? a.snippet ?? "") != "" {
                AnswerCard(box: a, onOpen: { open($0) })
            }
            if let k = store.kg, (k.title ?? "") != "" {
                KGCard(kg: k, onOpen: { open($0) })
            }
            aiCard
            ForEach(store.web.indices, id: \.self) { i in
                let h: Hit = store.web[i]
                WebRow(
                    hit: h,
                    saved: saved.contains(h.link ?? ""),
                    onOpen: { open(h.link) },
                    onSave: { saveLink(title: h.title ?? "", url: h.link ?? "", sub: h.snippet ?? "") },
                    onShare: { present(.share(h.link ?? "")) }
                )
            }
            if !store.web.isEmpty { moreButton }
            if !store.paa.isEmpty { paaCard }
            if !store.related.isEmpty { relatedCard }
            if store.web.isEmpty && !store.loading { emptyCard }
        }
    }

    @ViewBuilder
    private var aiCard: some View {
        if aiCfg.ready && !store.web.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("AI özeti", systemImage: "sparkles")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Theme.accent)
                    Spacer()
                    if !aiText.isEmpty {
                        Button { UIPasteboard.general.string = aiText } label: { Image(systemName: "doc.on.doc") }
                            .buttonStyle(.plain)
                            .foregroundColor(Theme.accent)
                    }
                }
                if aiBusy {
                    HStack {
                        ProgressView()
                        Text("Sonuçlar özetleniyor…").font(.footnote).foregroundColor(Theme.sub)
                    }
                } else if let e = aiErr {
                    Text(e).font(.footnote).foregroundColor(.red)
                } else if !aiText.isEmpty {
                    Text(aiText).font(.subheadline).foregroundColor(Theme.text).textSelection(.enabled)
                    sourceChips
                } else {
                    Button { summarize() } label: { Label("İlk sonuçları özetle", systemImage: "text.alignleft") }
                        .buttonStyle(TonalButtonStyle(fill: true))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }

    private var sourceChips: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(0..<min(8, store.web.count), id: \.self) { i in
                Button { open(store.web[i].link) } label: {
                    Chip(text: "[\(i + 1)] " + hostOf(store.web[i].link), on: false)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var paaCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("İnsanlar şunu da sordu").font(.system(.headline, design: .rounded))
            ForEach(store.paa.indices, id: \.self) { i in
                let p: PAA = store.paa[i]
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.snippet ?? "").font(.footnote).foregroundColor(Theme.text)
                        if let l = p.link, !l.isEmpty {
                            Button { open(l) } label: { Label(hostOf(l), systemImage: "arrow.up.right") }
                                .buttonStyle(TonalButtonStyle())
                        }
                    }
                    .padding(.top, 4)
                } label: {
                    Text(p.question ?? "")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .foregroundColor(Theme.text)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var relatedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("İlgili aramalar").font(.system(.headline, design: .rounded))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(store.related.indices, id: \.self) { i in
                    Button { search(store.related[i]) } label: { Chip(text: store.related[i], on: false) }
                        .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var imageGrid: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(store.pics.indices, id: \.self) { i in
                    PicCell(pic: store.pics[i], onTap: { present(.viewer(i)) })
                }
            }
            if !store.pics.isEmpty { moreButton }
            if store.pics.isEmpty && !store.loading { emptyCard }
        }
    }

    private var newsList: some View {
        VStack(spacing: 12) {
            ForEach(store.news.indices, id: \.self) { i in
                let n: NewsItem = store.news[i]
                NewsRow(
                    item: n,
                    onOpen: { open(n.link) },
                    onSave: { saveLink(title: n.title ?? "", url: n.link ?? "", sub: n.source ?? "") },
                    onShare: { present(.share(n.link ?? "")) }
                )
            }
            if !store.news.isEmpty { moreButton }
            if store.news.isEmpty && !store.loading { emptyCard }
        }
    }

    private var videoList: some View {
        VStack(spacing: 12) {
            ForEach(store.videos.indices, id: \.self) { i in
                let v: VideoItem = store.videos[i]
                VideoRow(
                    item: v,
                    onOpen: { open(v.link) },
                    onSave: { saveLink(title: v.title ?? "", url: v.link ?? "", sub: v.channel ?? v.source ?? "") },
                    onShare: { present(.share(v.link ?? "")) }
                )
            }
            if !store.videos.isEmpty { moreButton }
            if store.videos.isEmpty && !store.loading { emptyCard }
        }
    }

    private var shopGrid: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(store.shop.indices, id: \.self) { i in
                    ShopCard(item: store.shop[i], onOpen: { open(store.shop[i].link) })
                }
            }
            if !store.shop.isEmpty { moreButton }
            if store.shop.isEmpty && !store.loading { emptyCard }
        }
    }

    private var placeList: some View {
        VStack(spacing: 12) {
            ForEach(store.places.indices, id: \.self) { i in
                PlaceRow(item: store.places[i], onWeb: { open($0) })
            }
            if !store.places.isEmpty { moreButton }
            if store.places.isEmpty && !store.loading { emptyCard }
        }
    }
}

@MainActor
@main
struct NetAramaApp: App {
    init() {
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor { t in t.userInterfaceStyle == .dark ? UIColor(hex: 0x0B1020) : UIColor(hex: 0xF3F6FD) }
        nav.shadowColor = UIColor.clear
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UITextView.appearance().backgroundColor = UIColor.clear
    }
    var body: some Scene {
        WindowGroup {
            ContentView().tint(Theme.accent)
        }
    }
}
