import SwiftUI
import UIKit
import WebKit
import SafariServices
import PhotosUI
import Vision
import ImageIO
import AVFoundation
import AVKit
import UniformTypeIdentifiers
import Security
@preconcurrency import CoreLocation


// MARK: - Secure credential storage

enum CredentialVault {
    private static let service = "com.netarama.app.credentials"

    static func read(_ account: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else { return "" }
        return value
    }

    @discardableResult
    static func write(_ value: String, for account: String) -> Bool {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        if value.isEmpty {
            let status = SecItemDelete(base as CFDictionary)
            return status == errSecSuccess || status == errSecItemNotFound
        }
        let data = Data(value.utf8)
        let update: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let status = SecItemUpdate(base as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var insert = base
            update.forEach { insert[$0.key] = $0.value }
            return SecItemAdd(insert as CFDictionary, nil) == errSecSuccess
        }
        return status == errSecSuccess
    }

    static func migrateLegacy(_ account: String) -> String {
        let existing = read(account)
        if !existing.isEmpty { return existing }
        guard let legacy = UserDefaults.standard.string(forKey: account), !legacy.isEmpty else { return "" }
        if write(legacy, for: account) {
            UserDefaults.standard.removeObject(forKey: account)
            return legacy
        }
        return legacy
    }
}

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
    static let bg = Color.dyn(0xF5F7FA, 0x090D14)
    static let card = Color.dyn(0xFFFFFF, 0x121A24)
    static let field = Color.dyn(0xEDF2F7, 0x1A2633)
    static let stroke = Color.dyn(0xDCE4EC, 0x293947)
    static let text = Color.dyn(0x14202B, 0xF1F6FA)
    static let sub = Color.dyn(0x667789, 0x9BAFBE)
    static let accent = Color.dyn(0x087F8C, 0x55D6C2)
    static let blue = Color(hex: 0x087F8C)
    static let violet = Color(hex: 0x42B7A5)
    static var gradient: LinearGradient {
        LinearGradient(colors: [blue, violet], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.bg
            LinearGradient(colors: [Theme.accent.opacity(0.16), Theme.accent.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 340)
        }
        .ignoresSafeArea()
    }
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).strokeBorder(Theme.stroke.opacity(0.82), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.10), radius: 20, x: 0, y: 9)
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

func askGemini(system: String, user: String, imageB64: String? = nil, extraImages: [String] = [], key: String, model: String) async throws -> AIOut {
    var userParts: [[String: Any]] = [["text": user]]
    if let b = imageB64 {
        userParts.append(["inline_data": ["mime_type": "image/jpeg", "data": b]])
    }
    for e in extraImages {
        userParts.append(["inline_data": ["mime_type": "image/jpeg", "data": e]])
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

func askOpenAI(base: String, key: String, model: String, system: String, user: String, imageB64: String?, extraImages: [String] = []) async throws -> AIOut {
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
    if imageB64 != nil || !extraImages.isEmpty {
        var parts: [[String: Any]] = [["type": "text", "text": user]]
        if let img = imageB64 {
            parts.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64," + img]])
        }
        for e in extraImages {
            parts.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64," + e]])
        }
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

func askAI(provider: String, system: String, user: String, imageB64: String?, gKey: String, gModel: String, oaBase: String, oaKey: String, oaModel: String, extraImages: [String] = []) async throws -> AIOut {
    if provider == "openai" {
        return try await askOpenAI(base: oaBase, key: oaKey, model: oaModel, system: system, user: user, imageB64: imageB64, extraImages: extraImages)
    }
    return try await askGemini(system: system, user: user, imageB64: imageB64, extraImages: extraImages, key: gKey, model: gModel)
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
struct Pic: Decodable { var title: String?; var imageUrl: String?; var thumbnailUrl: String?; var link: String?; var source: String?; var imageWidth: Flex?; var imageHeight: Flex? }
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
    var nsfwEnabled: Bool = false
    var imageMotion: String = "all"
    var location: String? = nil
}

struct SmartSearchTarget {
    let kind: SearchKind
    let query: String
}

func smartSearchTargets(_ raw: String) -> [SmartSearchTarget] {
    let q = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return [] }
    let lower = q.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    var targets: [SmartSearchTarget] = []
    func add(_ kind: SearchKind, _ query: String) {
        let value = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !targets.contains(where: { $0.kind == kind && $0.query.caseInsensitiveCompare(value) == .orderedSame }) else { return }
        targets.append(SmartSearchTarget(kind: kind, query: value))
    }

    // Detect intent from broad Turkish and English phrase families, not named people.
    let clothingTerms = [
        "crop top", "crop-top", "kıyafet", "elbise", "kombin", "giydiği", "giyerken",
        "giydi", "üzerinde", "üstünde", "ne giy", "kıyafetli", "bluz", "tişört",
        "etek", "şort", "pantolon", "ceket", "kazak", "dress", "outfit", "wearing",
        "wears", "clothing", "fashion", "street style", "look"
    ]
    let sceneTerms = [
        "sahne", "skeç", "bolum", "bölüm", "dakika", "timestamp", "timecode",
        "replik", "karakter", "geçtiği an", "göründüğü an", "hangi bölüm",
        "hangi sahne", "full scene", "scene", "episode", "clip", "moment", "sketch"
    ]
    let personTerms = [
        "kimdir", "biyografi", "hakkında", "fotoğrafı", "fotoğrafları", "resimleri",
        "röportaj", "interview", "appearances", "appearance", "filmography",
        "oynadığı yapımlar", "kim"
    ]
    let isVisual = clothingTerms.contains(where: lower.contains)
    let isScene = sceneTerms.contains(where: lower.contains)
    let isPerson = personTerms.contains(where: lower.contains)

    // Add each detected intent independently so mixed requests such as
    // "actor wearing a crop top in a specific scene" keep both visual and scene paths.
    if isScene {
        add(.videos, q)
        add(.videos, q + " official clip")
        add(.videos, "site:youtube.com " + q)
        add(.web, q + " episode")
        add(.web, q + " transcript")
        add(.images, q + " scene still")
    }

    if isVisual {
        add(.images, q)
        add(.images, q + " outfit")
        add(.web, q + " wearing")
        add(.web, "site:instagram.com " + q)
        add(.videos, q + " video")
        add(.videos, "site:youtube.com " + q)
        add(.news, q + " event")
    }

    if isPerson {
        add(.web, q)
        add(.images, q + " photos")
        add(.videos, q + " interview")
        add(.news, q + " latest")
        add(.web, "site:instagram.com " + q)
    }

    if !isVisual && !isScene && !isPerson {
        // Keep broad queries cross-media so names and topics can return visual material too.
        add(.web, q)
        add(.images, q)
        add(.videos, q)
        add(.news, q)
        add(.web, q + " explained")
        add(.videos, "site:youtube.com " + q)
    }
    return Array(targets.prefix(8))
}

// MARK: - Privacy-first nearby search location

@MainActor
final class NearbySearchLocation: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var completion: ((String?) -> Void)?
    private var cachedLocation: String?

    func resolve(_ completion: @escaping (String?) -> Void) {
        if let cachedLocation = cachedLocation {
            completion(cachedLocation)
            return
        }
        guard self.completion == nil else {
            completion(nil)
            return
        }
        self.completion = completion
        manager.delegate = self
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            finish(nil)
        @unknown default:
            finish(nil)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            if completion != nil { manager.requestLocation() }
        case .denied, .restricted:
            finish(nil)
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            finish(nil)
            return
        }
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, _ in
            Task { @MainActor in
                guard let self = self else { return }
                let place = placemarks?.first
                let parts = [place?.locality, place?.subAdministrativeArea, place?.administrativeArea, place?.country]
                    .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                var unique: [String] = []
                for part in parts where !unique.contains(part) { unique.append(part) }
                self.finish(unique.isEmpty ? nil : unique.joined(separator: ", "))
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func finish(_ value: String?) {
        if let value = value { cachedLocation = value }
        let callback = completion
        completion = nil
        callback?(value)
    }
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
    func url(_ q: String, _ kind: SearchKind, imageMotion: String = "all") -> String {
        let query = kind == .images && imageMotion == "normal" ? q + " -filetype:gif" : q
        let e = encodeQuery(query)
        let gifFilter = kind == .images && imageMotion == "gif" ? "&tbs=itp:animated" : ""
        let maps = "https://www.google.com/maps/search/?api=1&query=" + e
        switch self {
        case .google:
            switch kind {
            case .web: return "https://www.google.com/search?q=" + e
            case .images: return "https://www.google.com/search?tbm=isch" + gifFilter + "&q=" + e
            case .news: return "https://www.google.com/search?tbm=nws&q=" + e
            case .videos: return "https://www.google.com/search?tbm=vid&q=" + e
            case .shopping: return "https://www.google.com/search?tbm=shop&q=" + e
            case .places: return maps
            }
        case .bing:
            switch kind {
            case .web: return "https://www.bing.com/search?q=" + e
            case .images: return "https://www.bing.com/images/search" + (imageMotion == "gif" ? "?qft=+filterui:photo-animatedgif&q=" : "?q=") + e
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
            case .images: return "https://yandex.com/images/search?text=" + e + (imageMotion == "gif" ? "&itype=gif" : "")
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
    func ask(system: String, user: String, imageB64: String?, extraImages: [String] = []) async throws -> AIOut {
        var order: [String] = []
        if configured(provider) { order.append(provider) }
        let other: String = provider == "openai" ? "gemini" : "openai"
        if configured(other) { order.append(other) }
        if order.isEmpty { throw AIError.bad("Önce ⚙️ Ayarlar’dan Gemini ya da OpenAI uyumlu bir sağlayıcı bağla.") }
        var errs: [String] = []
        for p in order {
            do {
                return try await askAI(provider: p, system: system, user: user, imageB64: imageB64, gKey: gKey, gModel: gModel, oaBase: oaBase, oaKey: oaKey, oaModel: oaModel, extraImages: extraImages)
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
    var zoomable: Bool = false
    var onTap: () -> Void = {}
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
                if zoomable {
                    ZoomScrollView(image: img, onTap: onTap)
                } else if fill {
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
                    .padding(.top, zoomable ? 76 : 8)
            }
        }
        .task(id: taskKey) { await load() }
    }
}


// MARK: - Image helpers

extension UIImage {
    func upright() -> UIImage {
        if imageOrientation == .up { return self }
        let f = UIGraphicsImageRendererFormat()
        f.scale = scale
        return UIGraphicsImageRenderer(size: size, format: f).image { _ in
            self.draw(in: CGRect(origin: .zero, size: self.size))
        }
    }

    func rotated90() -> UIImage {
        let up = upright()
        let newSize = CGSize(width: up.size.height, height: up.size.width)
        let f = UIGraphicsImageRendererFormat()
        f.scale = up.scale
        return UIGraphicsImageRenderer(size: newSize, format: f).image { ctx in
            ctx.cgContext.translateBy(x: newSize.width / 2, y: newSize.height / 2)
            ctx.cgContext.rotate(by: .pi / 2)
            up.draw(in: CGRect(x: -up.size.width / 2, y: -up.size.height / 2, width: up.size.width, height: up.size.height))
        }
    }
}

let labelTR: [String: String] = [
    "animal": "hayvan", "baby": "bebek", "bag": "çanta", "balloon": "balon",
    "basket": "sepet", "beach": "plaj", "bed": "yatak", "bicycle": "bisiklet",
    "bird": "kuş", "boat": "tekne", "book": "kitap", "bottle": "şişe",
    "bridge": "köprü", "building": "bina", "bus": "otobüs", "cake": "pasta",
    "camera": "kamera", "car": "araba", "cat": "kedi", "chair": "sandalye",
    "child": "çocuk", "city": "şehir", "clock": "saat", "cloud": "bulut",
    "coffee": "kahve", "computer": "bilgisayar", "cow": "inek", "crowd": "kalabalık",
    "desk": "masa", "dog": "köpek", "door": "kapı", "drink": "içecek",
    "fish": "balık", "flower": "çiçek", "food": "yemek", "forest": "orman",
    "fruit": "meyve", "furniture": "mobilya", "garden": "bahçe", "glasses": "gözlük",
    "grass": "çimen", "guitar": "gitar", "hat": "şapka", "horse": "at",
    "house": "ev", "ice": "buz", "jacket": "ceket", "kitchen": "mutfak",
    "lake": "göl", "laptop": "dizüstü bilgisayar", "light": "ışık", "monitor": "monitör",
    "motorcycle": "motosiklet", "mountain": "dağ", "mushroom": "mantar", "musical instrument": "müzik aleti",
    "night": "gece", "ocean": "okyanus", "pizza": "pizza", "plant": "bitki",
    "restaurant": "restoran", "river": "nehir", "road": "yol", "rock": "kaya",
    "sand": "kum", "screenshot": "ekran görüntüsü", "shoe": "ayakkabı", "sky": "gökyüzü",
    "snow": "kar", "sofa": "kanepe", "street": "sokak", "sunset": "gün batımı",
    "table": "masa", "tree": "ağaç", "truck": "kamyon", "umbrella": "şemsiye",
    "vegetable": "sebze", "water": "su", "wine": "şarap", "winter": "kış",
    "text": "yazı", "document": "belge", "face": "yüz", "sport": "spor",
    "soccer": "futbol", "basketball": "basketbol", "tennis": "tenis", "swimming": "yüzme",
    "airplane": "uçak", "aircraft": "uçak", "train": "tren", "ship": "gemi",
    "bear": "ayı", "lion": "aslan", "tiger": "kaplan", "elephant": "fil",
    "monkey": "maymun", "rabbit": "tavşan", "sheep": "koyun", "duck": "ördek",
    "butterfly": "kelebek", "insect": "böcek", "spider": "örümcek", "snake": "yılan",
    "turtle": "kaplumbağa", "frog": "kurbağa", "rose": "gül", "sunflower": "ayçiçeği",
    "tulip": "lale", "apple": "elma", "banana": "muz", "orange": "portakal",
    "strawberry": "çilek", "grape": "üzüm", "lemon": "limon", "bread": "ekmek",
    "cheese": "peynir", "egg": "yumurta", "meat": "et", "chicken": "tavuk",
    "rice": "pirinç", "pasta": "makarna", "salad": "salata", "soup": "çorba",
    "dessert": "tatlı", "chocolate": "çikolata", "ice cream": "dondurma", "tea": "çay",
    "beer": "bira", "castle": "kale", "church": "kilise", "mosque": "cami",
    "tower": "kule", "statue": "heykel", "monument": "anıt", "museum": "müze",
    "airport": "havalimanı", "stadium": "stadyum", "park": "park", "playground": "oyun parkı",
    "farm": "çiftlik", "desert": "çöl", "waterfall": "şelale", "island": "ada",
    "volcano": "yanardağ", "sunrise": "gün doğumu", "rain": "yağmur", "fog": "sis",
    "rainbow": "gökkuşağı", "moon": "ay", "star": "yıldız", "fire": "ateş",
    "painting": "resim", "art": "sanat", "toy": "oyuncak", "jewelry": "mücevher",
    "ring": "yüzük", "necklace": "kolye", "watch": "kol saati", "shirt": "gömlek",
    "dress": "elbise", "pants": "pantolon", "sweater": "kazak", "boot": "bot",
    "helmet": "kask", "piano": "piyano", "drum": "davul", "violin": "keman",
    "microphone": "mikrofon", "headphones": "kulaklık", "television": "televizyon", "phone": "telefon",
    "mobile phone": "cep telefonu", "tablet": "tablet", "keyboard": "klavye", "mouse": "fare",
    "printer": "yazıcı", "tool": "alet", "hammer": "çekiç", "key": "anahtar",
    "map": "harita", "flag": "bayrak", "sign": "tabela", "logo": "logo",
    "candle": "mum", "lamp": "lamba", "mirror": "ayna", "curtain": "perde",
    "carpet": "halı", "bathroom": "banyo", "bedroom": "yatak odası", "living room": "oturma odası",
    "office": "ofis", "classroom": "sınıf", "library": "kütüphane", "hospital": "hastane",
    "school": "okul", "market": "market", "shop": "dükkan", "bakery": "fırın",
    "tent": "çadır", "fireworks": "havai fişek", "wedding": "düğün", "party": "parti",
    "concert": "konser", "festival": "festival"
]

func trLabel(_ en: String) -> String {
    labelTR[en.lowercased()] ?? en
}

// MARK: - Zoomable image

final class ZoomView: UIScrollView, UIScrollViewDelegate {
    let imageView = UIImageView()
    var onTap: () -> Void = {}

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        minimumZoomScale = 1
        maximumZoomScale = 5
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        bouncesZoom = true
        contentInsetAdjustmentBehavior = .never
        backgroundColor = .clear
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)
        let dbl = UITapGestureRecognizer(target: self, action: #selector(doubleTap(_:)))
        dbl.numberOfTapsRequired = 2
        addGestureRecognizer(dbl)
        let one = UITapGestureRecognizer(target: self, action: #selector(singleTap))
        one.require(toFail: dbl)
        addGestureRecognizer(one)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    override func layoutSubviews() {
        super.layoutSubviews()
        if zoomScale <= 1.001 {
            imageView.frame = bounds
            contentSize = bounds.size
        }
    }

    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        var f = imageView.frame
        f.origin.x = f.width < bounds.width ? (bounds.width - f.width) / 2 : 0
        f.origin.y = f.height < bounds.height ? (bounds.height - f.height) / 2 : 0
        imageView.frame = f
    }

    @objc private func singleTap() { onTap() }

    @objc private func doubleTap(_ g: UITapGestureRecognizer) {
        if zoomScale > 1.01 {
            setZoomScale(1, animated: true)
        } else {
            let pt = g.location(in: imageView)
            let w = bounds.width / 2.5
            let h = bounds.height / 2.5
            zoom(to: CGRect(x: pt.x - w / 2, y: pt.y - h / 2, width: w, height: h), animated: true)
        }
    }
}

struct ZoomScrollView: UIViewRepresentable {
    let image: UIImage
    var onTap: () -> Void

    func makeUIView(context: Context) -> ZoomView {
        let v = ZoomView(frame: .zero)
        v.imageView.image = image
        v.onTap = onTap
        return v
    }

    func updateUIView(_ v: ZoomView, context: Context) {
        v.onTap = onTap
        if v.imageView.image !== image {
            v.imageView.image = image
            v.zoomScale = 1
        }
    }
}

// MARK: - Video moment engine

struct VideoPicker: UIViewControllerRepresentable {
    var onPick: (URL) -> Void
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var c = PHPickerConfiguration()
        c.filter = .videos
        c.selectionLimit = 1
        c.preferredAssetRepresentationMode = .current
        let p = PHPickerViewController(configuration: c)
        p.delegate = context.coordinator
        return p
    }
    func updateUIViewController(_ u: PHPickerViewController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(onPick) }
    final class Coord: NSObject, PHPickerViewControllerDelegate {
        let onPick: (URL) -> Void
        init(_ f: @escaping (URL) -> Void) { onPick = f }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let p = results.first?.itemProvider else { return }
            p.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier) { url, _ in
                guard let url = url else { return }
                let ext: String = url.pathExtension.isEmpty ? "mov" : url.pathExtension
                let dest = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + ext)
                do {
                    try FileManager.default.copyItem(at: url, to: dest)
                    DispatchQueue.main.async { self.onPick(dest) }
                } catch {
                    return
                }
            }
        }
    }
}

struct Moment: Identifiable {
    let id = UUID()
    let time: Double
    let image: UIImage
    let note: String
}

func timeString(_ t: Double) -> String {
    let s: Int = max(0, Int(t.rounded()))
    let h: Int = s / 3600
    let m: Int = (s % 3600) / 60
    let sec: Int = s % 60
    if h > 0 { return String(format: "%d:%02d:%02d", h, m, sec) }
    return String(format: "%d:%02d", m, sec)
}

func sampleTimes(start: Double, end: Double, maxFrames: Int) -> [Double] {
    let span: Double = max(0.5, end - start)
    let n: Int = max(1, min(maxFrames, Int(span.rounded(.down))))
    let step: Double = span / Double(n)
    return (0..<n).map { start + step * (Double($0) + 0.5) }
}

func makeGenerator(_ url: URL, maxSide: CGFloat) -> AVAssetImageGenerator {
    let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
    g.appliesPreferredTrackTransform = true
    g.maximumSize = CGSize(width: maxSide, height: maxSide)
    g.requestedTimeToleranceBefore = CMTime(seconds: 0.5, preferredTimescale: 600)
    g.requestedTimeToleranceAfter = CMTime(seconds: 0.5, preferredTimescale: 600)
    return g
}

func grabFrame(_ g: AVAssetImageGenerator, _ t: Double) -> UIImage? {
    let time = CMTime(seconds: t, preferredTimescale: 600)
    guard let cg = try? g.copyCGImage(at: time, actualTime: nil) else { return nil }
    return UIImage(cgImage: cg)
}

func recognizeText(_ img: UIImage) -> String {
    guard let cg = img.cgImage else { return "" }
    let h = VNImageRequestHandler(cgImage: cg, orientation: .up, options: [:])
    let r = VNRecognizeTextRequest()
    r.recognitionLevel = .accurate
    r.usesLanguageCorrection = false
    try? h.perform([r])
    return (r.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
}

func featurePrint(_ img: UIImage) -> VNFeaturePrintObservation? {
    guard let cg = img.cgImage else { return nil }
    let h = VNImageRequestHandler(cgImage: cg, orientation: cgOrientation(img.imageOrientation), options: [:])
    let r = VNGenerateImageFeaturePrintRequest()
    try? h.perform([r])
    return r.results?.first
}

func featureDistance(_ a: VNFeaturePrintObservation, _ b: VNFeaturePrintObservation) -> Float? {
    var d: Float = 0
    do {
        try a.computeDistance(&d, to: b)
        return d
    } catch {
        return nil
    }
}

func normForSearch(_ s: String) -> String {
    s.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "tr_TR"))
}

func jpegSmallBase64(_ img: UIImage, maxSide: CGFloat, quality: CGFloat) -> String {
    let sc: CGFloat = min(1, maxSide / max(img.size.width, img.size.height))
    let size = CGSize(width: img.size.width * sc, height: img.size.height * sc)
    let f = UIGraphicsImageRendererFormat()
    f.scale = 1
    let out = UIGraphicsImageRenderer(size: size, format: f).image { _ in
        img.draw(in: CGRect(origin: .zero, size: size))
    }
    return (out.jpegData(compressionQuality: quality) ?? Data()).base64EncodedString()
}

@MainActor
final class VideoScanner: ObservableObject {
    @Published var busy = false
    @Published var progress: Double = 0
    @Published var status = ""
    @Published var moments: [Moment] = []
    @Published var error: String?
    private var task: Task<Void, Never>?

    func cancel() {
        task?.cancel()
        busy = false
        status = "Durduruldu"
    }

    func run(mode: Int, url: URL, start: Double, end: Double, query: String, reference: UIImage?, ai: AIConfig) {
        task?.cancel()
        busy = true
        progress = 0
        moments = []
        error = nil
        status = "Kareler çıkarılıyor…"
        task = Task {
            do {
                switch mode {
                case 0:
                    try await scanText(url, start, end, query)
                case 1:
                    guard let ref = reference else { throw AIError.bad("Önce aranacak bir görsel seç.") }
                    try await scanSimilar(url, start, end, ref)
                default:
                    try await scanAI(url, start, end, query, ai)
                }
                if !Task.isCancelled {
                    status = moments.isEmpty ? "Eşleşme bulunamadı." : "\(moments.count) an bulundu."
                }
            } catch AIError.bad(let m) {
                error = m
                status = ""
            } catch {
                self.error = "Tarama sırasında bir sorun oluştu."
                status = ""
            }
            busy = false
            progress = 1
        }
    }

    private func scanText(_ url: URL, _ start: Double, _ end: Double, _ query: String) async throws {
        let q: String = normForSearch(query.trimmingCharacters(in: .whitespacesAndNewlines))
        if q.isEmpty { throw AIError.bad("Aranacak yazıyı gir.") }
        let times: [Double] = sampleTimes(start: start, end: end, maxFrames: 120)
        let gen = makeGenerator(url, maxSide: 960)
        var found: [Moment] = []
        for (i, t) in times.enumerated() {
            if Task.isCancelled { return }
            status = "Taranıyor: " + timeString(t)
            let item: (UIImage, String)? = await Task.detached(priority: .userInitiated) { () -> (UIImage, String)? in
                guard let img = grabFrame(gen, t) else { return nil }
                return (img, recognizeText(img))
            }.value
            progress = Double(i + 1) / Double(times.count)
            if let (img, text) = item, normForSearch(text).contains(q) {
                found.append(Moment(time: t, image: img, note: "Yazı bu karede görünüyor"))
                moments = found
                if found.count >= 40 { break }
            }
        }
    }

    private func scanSimilar(_ url: URL, _ start: Double, _ end: Double, _ ref: UIImage) async throws {
        let refPrint: VNFeaturePrintObservation? = await Task.detached(priority: .userInitiated) { () -> VNFeaturePrintObservation? in
            return featurePrint(ref)
        }.value
        guard let rp = refPrint else { throw AIError.bad("Görsel okunamadı.") }
        let times: [Double] = sampleTimes(start: start, end: end, maxFrames: 150)
        let step: Double = max(0.5, end - start) / Double(times.count)
        let gen = makeGenerator(url, maxSide: 512)
        var scored: [(Float, Double, UIImage)] = []
        for (i, t) in times.enumerated() {
            if Task.isCancelled { return }
            status = "Karşılaştırılıyor: " + timeString(t)
            let r: (Float, UIImage)? = await Task.detached(priority: .userInitiated) { () -> (Float, UIImage)? in
                guard let img = grabFrame(gen, t), let fp = featurePrint(img), let d = featureDistance(rp, fp) else { return nil }
                return (d, img)
            }.value
            progress = Double(i + 1) / Double(times.count)
            if let r = r { scored.append((r.0, t, r.1)) }
        }
        scored.sort { $0.0 < $1.0 }
        var picked: [(Float, Double, UIImage)] = []
        for s in scored {
            if picked.count >= 6 { break }
            if picked.contains(where: { abs($0.1 - s.1) < step * 1.5 }) { continue }
            picked.append(s)
        }
        var out: [Moment] = []
        for (rank, p) in picked.enumerated() {
            out.append(Moment(time: p.1, image: p.2, note: "Benzerlik sırası: \(rank + 1)"))
        }
        moments = out
    }

    private func scanAI(_ url: URL, _ start: Double, _ end: Double, _ query: String, _ ai: AIConfig) async throws {
        let q: String = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { throw AIError.bad("Aranan anı kısaca tarif et.") }
        if !ai.ready { throw AIError.bad("Bu mod için ⚙️ Ayarlar’dan Gemini ya da OpenAI uyumlu bir sağlayıcı bağla.") }
        let times: [Double] = sampleTimes(start: start, end: end, maxFrames: 28)
        let gen = makeGenerator(url, maxSide: 640)
        var frames: [(Double, UIImage, String)] = []
        for (i, t) in times.enumerated() {
            if Task.isCancelled { return }
            status = "Kareler hazırlanıyor \(i + 1)/\(times.count)"
            let f: (UIImage, String)? = await Task.detached(priority: .userInitiated) { () -> (UIImage, String)? in
                guard let img = grabFrame(gen, t) else { return nil }
                return (img, jpegSmallBase64(img, maxSide: 448, quality: 0.6))
            }.value
            progress = 0.6 * Double(i + 1) / Double(times.count)
            if let f = f { frames.append((t, f.0, f.1)) }
        }
        if frames.isEmpty { throw AIError.bad("Videodan kare alınamadı.") }
        status = "Yapay zekâ kareleri inceliyor…"
        var list: String = ""
        for (i, f) in frames.enumerated() {
            list += "Frame \(i + 1) = \(timeString(f.0))\n"
        }
        let user: String = "These are \(frames.count) frames sampled in order from a video (the images follow in the same order).\n\(list)\nFind the frame(s) that best match this moment: \"\(q)\".\nReply with at most 4 lines, each exactly: <frame number> | <short reason in Turkish>. Best match first. If nothing matches, reply NONE."
        let sys: String = "You are a precise video frame analyst. Only use what is visible in the frames. Never identify real people by name."
        let b64s: [String] = frames.map { $0.2 }
        let r = try await ai.ask(system: sys, user: user, imageB64: nil, extraImages: b64s)
        progress = 1
        var out: [Moment] = []
        for line in r.text.components(separatedBy: "\n") {
            let parts: [String] = line.split(separator: "|", maxSplits: 1).map { String($0).trimmingCharacters(in: .whitespaces) }
            guard let first = parts.first else { continue }
            let digits: String = first.filter { $0.isNumber }
            if let n = Int(digits), n >= 1, n <= frames.count {
                let fr = frames[n - 1]
                if out.contains(where: { $0.time == fr.0 }) { continue }
                out.append(Moment(time: fr.0, image: fr.1, note: parts.count > 1 ? parts[1] : ""))
            }
        }
        if out.isEmpty && !r.text.uppercased().contains("NONE") {
            throw AIError.bad("Yapay zekâ beklenmeyen bir yanıt verdi: " + String(r.text.prefix(120)))
        }
        moments = out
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

    func loadSmart(_ query: String, _ cfg: SearchCfg) async {
        let targets = smartSearchTargets(query)
        guard !targets.isEmpty else { return }
        gen += 1
        let myGen = gen
        clear()
        sig = query + "|smart|" + cfg.gl + "|" + cfg.hl + "|" + cfg.tbs
        q = query
        loading = true
        error = nil
        defer { if myGen == gen { loading = false; loadingMore = false } }

        var completed = 0
        for target in targets {
            if Task.isCancelled || myGen != gen { return }
            do {
                let response = try await call(target.kind, target.query, cfg, 1)
                if myGen != gen { return }
                let alreadyLoaded = loadedKinds.contains(target.kind)
                apply(response, target.kind, alreadyLoaded ? 2 : 1)
                pages[target.kind] = 1
                loadedKinds.insert(target.kind)
                completed += 1
            } catch {
                continue
            }
        }
        if myGen == gen && completed == 0 {
            error = "Akıllı arama sonuç alamadı. Sorguyu kısaltıp tekrar dene."
        }
    }

    // returns true when a network request was made
    func load(_ query: String, _ kind: SearchKind, _ cfg: SearchCfg, loadMore: Bool = false) async -> Bool {
        let newSig = query + "|" + cfg.gl + "|" + cfg.hl + "|" + cfg.tbs + "|" + (cfg.location ?? "")
        if newSig != sig {
            // Invalidate any in-flight request for the previous query/filter/location.
            // Its response must never overwrite the newest search results.
            gen += 1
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

    private func relevance(_ title: String?, _ detail: String?, query: String) -> Int {
        let normalizedQuery = query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let terms = normalizedQuery.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count > 1 }
        let titleText = (title ?? "").folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let detailText = (detail ?? "").folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        var score = 0
        if !normalizedQuery.isEmpty && titleText.contains(normalizedQuery) { score += 8 }
        if !normalizedQuery.isEmpty && detailText.contains(normalizedQuery) { score += 3 }
        for term in terms {
            if titleText.contains(term) { score += 3 }
            if detailText.contains(term) { score += 1 }
        }
        return score
    }

    private func mergeRanked<T>(
        _ existing: [T],
        _ incoming: [T],
        page: Int,
        key: (T) -> String?,
        title: (T) -> String?,
        detail: (T) -> String?
    ) -> [T] {
        let source = (page == 1 ? [] : existing) + incoming
        var seen = Set<String>()
        let unique = source.filter { item in
            let raw = (key(item) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let identity = raw.isEmpty ? (title(item) ?? "").trimmingCharacters(in: .whitespacesAndNewlines) : raw
            guard !identity.isEmpty else { return true }
            return seen.insert(identity.lowercased()).inserted
        }
        return unique.enumerated().sorted { left, right in
            let a = relevance(title(left.element), detail(left.element), query: q)
            let b = relevance(title(right.element), detail(right.element), query: q)
            return a == b ? left.offset < right.offset : a > b
        }.map { $0.element }
    }

    private func apply(_ r: SerperResp, _ kind: SearchKind, _ pg: Int) {
        switch kind {
        case .web:
            let items: [Hit] = r.organic?.items ?? []
            web = mergeRanked(web, items, page: pg, key: { $0.link }, title: { $0.title }, detail: { $0.snippet })
            if pg == 1 {
                answer = r.answerBox
                kg = r.knowledgeGraph
                paa = r.peopleAlsoAsk?.items ?? []
                related = (r.relatedSearches?.items ?? []).compactMap { $0.query }
            }
        case .images:
            let items: [Pic] = r.images?.items ?? []
            pics = mergeRanked(pics, items, page: pg, key: { $0.imageUrl ?? $0.link }, title: { $0.title }, detail: { $0.source })
        case .news:
            let items: [NewsItem] = r.news?.items ?? []
            news = mergeRanked(news, items, page: pg, key: { $0.link }, title: { $0.title }, detail: { $0.snippet })
        case .videos:
            let items: [VideoItem] = r.videos?.items ?? []
            videos = mergeRanked(videos, items, page: pg, key: { $0.link }, title: { $0.title }, detail: { $0.snippet })
        case .shopping:
            let items: [ShopItem] = r.shopping?.items ?? []
            shop = mergeRanked(shop, items, page: pg, key: { $0.link }, title: { $0.title }, detail: { $0.source })
        case .places:
            let items: [PlaceItem] = r.places?.items ?? []
            places = mergeRanked(places, items, page: pg, key: { $0.website }, title: { $0.title }, detail: { $0.address })
        }
    }

    private func call(_ kind: SearchKind, _ query: String, _ cfg: SearchCfg, _ pg: Int) async throws -> SerperResp {
        var r = URLRequest(url: URL(string: "https://google.serper.dev/" + kind.endpoint)!)
        r.httpMethod = "POST"
        r.timeoutInterval = 30
        r.setValue(cfg.key.trimmingCharacters(in: .whitespacesAndNewlines), forHTTPHeaderField: "X-API-KEY")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var searchQuery = query
        if kind == .images && cfg.imageMotion == "normal" { searchQuery += " -filetype:gif" }
        var body: [String: Any] = ["q": searchQuery, "gl": cfg.gl, "hl": cfg.hl, "page": pg]
        if !cfg.tbs.isEmpty { body["tbs"] = cfg.tbs }
        // Keep explicit-content filtering enabled by default; only disable it for supported search types when the user opts in.
        if kind != .places && kind != .shopping {
            body["safe"] = cfg.nsfwEnabled ? "off" : "active"
        }
        if kind == .places, let location = cfg.location, !location.isEmpty { body["location"] = location }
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
    var isGIF: Bool = false
    let onTap: () -> Void
    var body: some View {
        Button(action: onTap) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay(RemoteImage(urls: [pic.thumbnailUrl ?? "", pic.imageUrl ?? ""], referer: pic.link, maxPixel: 400, fill: true))
                .overlay(alignment: .topTrailing) {
                    if isGIF {
                        Text("GIF")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.76), in: Capsule())
                            .padding(7)
                    }
                }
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

// MARK: - Image viewer

struct AnimatedGIFView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView(frame: .zero)
        view.isOpaque = false
        view.backgroundColor = .black
        view.scrollView.backgroundColor = .black
        view.scrollView.isScrollEnabled = false
        view.scrollView.bounces = false
        view.load(URLRequest(url: url))
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        if uiView.url?.absoluteString != url.absoluteString {
            uiView.load(URLRequest(url: url))
        }
    }
}

struct ViewerItem: Identifiable {
    let index: Int
    var id: Int { index }
}

struct ImageViewer: View {
    let pics: [Pic]
    @State var index: Int
    var isGIFMode: Bool = false
    let onSaveLink: (Pic) -> Void
    @State private var vsheet: VSheet?
    @State private var note = ""
    @State private var showUI = true
    @Environment(\.dismiss) private var dismiss

    private var current: Pic {
        pics.indices.contains(index) ? pics[index] : Pic()
    }
    private var currentImageURL: String {
        current.imageUrl ?? current.thumbnailUrl ?? ""
    }
    private var infoLine: String {
        let w: String = current.imageWidth?.value ?? ""
        let h: String = current.imageHeight?.value ?? ""
        let dims: String = (w.isEmpty || h.isEmpty) ? "" : w + " × " + h
        return joinNonEmpty([hostOf(current.link), dims], " · ")
    }

    private func toast(_ t: String) {
        note = t
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if note == t { note = "" }
        }
    }

    private func saveToPhotos() {
        if URL(string: currentImageURL) == nil { return }
        toast("İndiriliyor…")
        let ref: String? = current.link
        let u: String = currentImageURL
        Task {
            if let img = try? await fetchImage(u, referer: ref, maxPixel: 4000) {
                UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                toast("Fotoğraflara kaydedildi")
            } else {
                toast("Görsel indirilemedi")
            }
        }
    }

    private func iconBtn(_ name: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: name)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 48, height: 42)
        }
        .accessibilityLabel(label)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.18), in: Circle())
            }
            .accessibilityLabel("Kapat")
            VStack(alignment: .leading, spacing: 2) {
                Text(current.title ?? "")
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                Text(infoLine)
                    .font(.caption2)
                    .foregroundColor(Color.white.opacity(0.7))
                    .lineLimit(1)
            }
            Spacer()
            Text("\(index + 1)/\(pics.count)")
                .font(.caption)
                .foregroundColor(Color.white.opacity(0.8))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            LinearGradient(colors: [Color.black.opacity(0.7), Color.black.opacity(0)], startPoint: .top, endPoint: .bottom)
        )
    }

    private var bottomBar: some View {
        VStack(spacing: 8) {
            if !note.isEmpty {
                Text(note)
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.7), in: Capsule())
            }
            HStack(spacing: 2) {
                iconBtn("arrow.up.right", "Kaynağı aç") {
                    if let u = URL(string: current.link ?? "") { vsheet = .safari(u) }
                }
                iconBtn("square.and.arrow.up", "Paylaş") {
                    vsheet = .share(current.link ?? currentImageURL)
                }
                iconBtn("arrow.down.to.line", "Fotoğraflara kaydet") { saveToPhotos() }
                iconBtn("bookmark", "Kütüphaneye kaydet") {
                    onSaveLink(current)
                    toast("Kütüphaneye kaydedildi")
                }
                Menu {
                    ForEach(URLReverse.allCases) { r in
                        Button(r.rawValue + " ile ara") {
                            if let u = r.url(currentImageURL) { vsheet = .safari(u) }
                        }
                    }
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 42)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color.black.opacity(0.62), in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        }
        .padding(.bottom, 12)
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $index) {
                ForEach(pics.indices, id: \.self) { i in
                    Group {
                        if abs(i - index) <= 1 {
                            if isGIFMode, let raw = pics[i].imageUrl ?? pics[i].thumbnailUrl,
                               let gifURL = URL(string: raw), gifURL.scheme?.hasPrefix("http") == true {
                                AnimatedGIFView(url: gifURL)
                                    .onTapGesture { showUI.toggle() }
                            } else {
                                RemoteImage(
                                    urls: [pics[i].imageUrl ?? "", pics[i].thumbnailUrl ?? ""],
                                    referer: pics[i].link,
                                    maxPixel: 2400,
                                    fill: false,
                                    showRetry: true,
                                    onDark: true,
                                    zoomable: true,
                                    onTap: { showUI.toggle() }
                                )
                            }
                        } else {
                            Color.clear
                        }
                    }
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            if showUI {
                VStack(spacing: 0) {
                    topBar
                    Spacer()
                    bottomBar
                }
                .transition(.opacity)
            }
        }
        .statusBar(hidden: !showUI)
        .animation(.easeInOut(duration: 0.2), value: showUI)
        .sheet(item: $vsheet) { s in
            switch s {
            case .safari(let u): SafariView(url: u).ignoresSafeArea()
            case .share(let t): ActivityView(text: t)
            }
        }
    }
}

// MARK: - Crop

struct CropMask: Shape {
    let hole: CGRect
    func path(in rect: CGRect) -> Path {
        var p = Path(rect)
        p.addRect(hole)
        return p
    }
}

struct CropSheet: View {
    let image: UIImage
    let onDone: (UIImage) -> Void
    @State private var rect: CGRect = .zero
    @State private var area: CGRect = .zero
    @State private var base: CGRect? = nil
    @Environment(\.dismiss) private var dismiss

    private func fittedRect(_ size: CGSize, in box: CGSize) -> CGRect {
        let s: CGFloat = min(box.width / size.width, box.height / size.height)
        let w: CGFloat = size.width * s
        let h: CGFloat = size.height * s
        return CGRect(x: (box.width - w) / 2, y: (box.height - h) / 2, width: w, height: h)
    }

    private func clampMove(_ r: CGRect) -> CGRect {
        let x: CGFloat = min(max(r.origin.x, area.minX), area.maxX - r.width)
        let y: CGFloat = min(max(r.origin.y, area.minY), area.maxY - r.height)
        return CGRect(x: x, y: y, width: r.width, height: r.height)
    }

    private func resize(_ corner: Int, _ b: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect {
        let minSize: CGFloat = 60
        var minX: CGFloat = b.minX
        var maxX: CGFloat = b.maxX
        var minY: CGFloat = b.minY
        var maxY: CGFloat = b.maxY
        if corner == 0 || corner == 2 {
            minX = min(max(b.minX + dx, area.minX), b.maxX - minSize)
        } else {
            maxX = max(min(b.maxX + dx, area.maxX), b.minX + minSize)
        }
        if corner == 0 || corner == 1 {
            minY = min(max(b.minY + dy, area.minY), b.maxY - minSize)
        } else {
            maxY = max(min(b.maxY + dy, area.maxY), b.minY + minSize)
        }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    private func handle(_ corner: Int, _ p: CGPoint) -> some View {
        Circle()
            .fill(Color.white)
            .frame(width: 28, height: 28)
            .overlay(Circle().strokeBorder(Theme.accent, lineWidth: 3))
            .position(p)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        if base == nil { base = rect }
                        if let b = base { rect = resize(corner, b, v.translation.width, v.translation.height) }
                    }
                    .onEnded { _ in base = nil }
            )
    }

    private var moveGesture: some Gesture {
        DragGesture()
            .onChanged { v in
                if base == nil { base = rect }
                if let b = base {
                    rect = clampMove(CGRect(x: b.origin.x + v.translation.width, y: b.origin.y + v.translation.height, width: b.width, height: b.height))
                }
            }
            .onEnded { _ in base = nil }
    }

    private func apply() {
        let up = image.upright()
        guard let cg = up.cgImage, area.width > 0, area.height > 0 else {
            dismiss()
            return
        }
        let nx: CGFloat = (rect.minX - area.minX) / area.width
        let ny: CGFloat = (rect.minY - area.minY) / area.height
        let nw: CGFloat = rect.width / area.width
        let nh: CGFloat = rect.height / area.height
        let w: CGFloat = CGFloat(cg.width)
        let h: CGFloat = CGFloat(cg.height)
        let crop = CGRect(x: nx * w, y: ny * h, width: nw * w, height: nh * h).integral
        if let out = cg.cropping(to: crop) {
            onDone(UIImage(cgImage: out, scale: 1, orientation: .up))
        }
        dismiss()
    }

    var body: some View {
        NavigationView {
            GeometryReader { geo in
                ZStack {
                    Color.black
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(width: geo.size.width, height: geo.size.height)
                    CropMask(hole: rect)
                        .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
                    Rectangle()
                        .strokeBorder(Color.white, lineWidth: 2)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .gesture(moveGesture)
                    handle(0, CGPoint(x: rect.minX, y: rect.minY))
                    handle(1, CGPoint(x: rect.maxX, y: rect.minY))
                    handle(2, CGPoint(x: rect.minX, y: rect.maxY))
                    handle(3, CGPoint(x: rect.maxX, y: rect.maxY))
                }
                .onAppear {
                    area = fittedRect(image.size, in: geo.size)
                    if rect == .zero { rect = area.insetBy(dx: area.width * 0.08, dy: area.height * 0.08) }
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Kırp")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Uygula") { apply() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Image search

enum ISheet: Identifiable {
    case photo
    case camera
    case web
    case crop
    case safari(URL)
    var id: String {
        switch self {
        case .photo: return "p"
        case .camera: return "c"
        case .web: return "w"
        case .crop: return "k"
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
    @State private var notice = ""
    @StateObject private var br = Browser()
    @Environment(\.dismiss) private var dismiss

    private func setImage(_ img: UIImage) {
        let up = img.upright()
        image = up
        info = VisionInfo(labels: [], texts: [], codes: [])
        aiText = ""
        aiQueries = []
        aiErr = nil
        notice = ""
        analyzeImage(up) { r in info = r }
    }

    private func clearAll() {
        image = nil
        info = VisionInfo(labels: [], texts: [], codes: [])
        aiText = ""
        aiQueries = []
        aiErr = nil
        aiBusy = false
        notice = ""
    }

    private func paste() {
        if let i = UIPasteboard.general.image {
            setImage(i)
        } else {
            notice = "Panoda görsel yok. Önce bir görseli kopyala."
        }
    }

    private func rotate() {
        if let img = image { setImage(img.rotated90()) }
    }

    private func reverse() {
        guard let img = image else { return }
        let r = rev.page(jpegBase64(img))
        br.loadHTML(r.html, base: r.base)
        isheet = .web
    }

    private func translateText() {
        let t: String = info.texts.joined(separator: " ")
        if t.isEmpty { return }
        if let u = URL(string: "https://translate.google.com/?sl=auto&tl=tr&op=translate&text=" + encodeQuery(t)) {
            isheet = .safari(u)
        }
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
                    .frame(maxHeight: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                HStack(spacing: 8) {
                    Button { isheet = .crop } label: { Label("Kırp", systemImage: "crop") }
                        .buttonStyle(GhostButtonStyle())
                    Button { rotate() } label: { Label("Döndür", systemImage: "rotate.right") }
                        .buttonStyle(GhostButtonStyle())
                }
            } else {
                Text("Bir görsel seç, fotoğraf çek ya da panodan yapıştır. Telefon görseldeki nesneleri, yazıları ve QR kodlarını okur. Sonra web’de eşleşenleri arayabilir, görselin bir bölümünü kırpabilirsin.")
                    .font(.footnote)
                    .foregroundColor(Theme.sub)
            }
            HStack(spacing: 8) {
                Button { isheet = .photo } label: { Label("Galeri", systemImage: "photo.on.rectangle") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
                Button { isheet = .camera } label: { Label("Kamera", systemImage: "camera") }
                    .buttonStyle(TonalButtonStyle(fill: true))
                    .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                Button { paste() } label: { Label("Pano", systemImage: "doc.on.clipboard") }
                    .buttonStyle(TonalButtonStyle(fill: true))
            }
            if !notice.isEmpty {
                Text(notice).font(.caption).foregroundColor(Theme.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func group(_ title: String, _ items: [String], translate: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption).foregroundColor(Theme.sub)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(items.indices, id: \.self) { i in
                    let raw: String = items[i]
                    let shown: String = translate ? trLabel(raw) : raw
                    Button {
                        if let u = URL(string: raw), u.scheme?.hasPrefix("http") == true {
                            isheet = .safari(u)
                        } else {
                            onSearch(shown)
                            dismiss()
                        }
                    } label: {
                        Chip(text: shown, on: false)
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
                Text("Henüz bir şey algılanmadı. Görsel net değilse kırpıp tekrar dene.").font(.footnote).foregroundColor(Theme.sub)
            }
            if !info.codes.isEmpty { group("QR / barkod", info.codes) }
            if !info.texts.isEmpty { group("Görseldeki yazılar", info.texts) }
            if !info.labels.isEmpty { group("Nesneler", info.labels, translate: true) }
            if !info.texts.isEmpty {
                HStack(spacing: 8) {
                    Button("Yazıları kopyala") { UIPasteboard.general.string = info.texts.joined(separator: "\n") }
                        .buttonStyle(GhostButtonStyle())
                    Button("Çevir") { translateText() }
                        .buttonStyle(GhostButtonStyle())
                }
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
            Text("Görsel seçtiğin serviste açılır, sonuçlar o sitede görünür. Görselin yalnızca bir bölümünü aramak için önce kırp.")
                .font(.caption)
                .foregroundColor(Theme.sub)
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
                            reverseCard
                            detectedCard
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
            case .crop: CropSheet(image: image ?? UIImage(), onDone: { img in setImage(img) })
            case .safari(let u): SafariView(url: u).ignoresSafeArea()
            }
        }
    }
}

// MARK: - Video moment search

enum PSheet: Identifiable {
    case video
    case reference
    var id: String {
        switch self {
        case .video: return "video"
        case .reference: return "reference"
        }
    }
}

@MainActor
struct VideoMomentSheet: View {
    let ai: AIConfig
    @State private var videoURL: URL?
    @State private var duration: Double = 0
    @State private var player = AVPlayer()
    @State private var mode = 0
    @State private var query = ""
    @State private var reference: UIImage?
    @State private var start: Double = 0
    @State private var end: Double = 0
    @State private var psheet: PSheet?
    @State private var toast = ""
    @StateObject private var scanner = VideoScanner()
    @Environment(\.dismiss) private var dismiss

    private var videoBtnTitle: String { videoURL == nil ? "Video seç" : "Başka video seç" }

    private var canScan: Bool {
        if videoURL == nil { return false }
        if mode == 1 { return reference != nil }
        return !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func setVideo(_ url: URL) {
        videoURL = url
        scanner.moments = []
        scanner.status = ""
        scanner.error = nil
        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        Task {
            let d: Double = ((try? await AVURLAsset(url: url).load(.duration))?.seconds) ?? 0
            duration = d.isFinite ? d : 0
            start = 0
            end = duration
        }
    }

    private func seek(_ t: Double) {
        let time = CMTime(seconds: t, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
        player.play()
    }

    private func startScan() {
        guard let url = videoURL else { return }
        let e: Double = max(end, start + 1)
        scanner.run(mode: mode, url: url, start: start, end: e, query: query, reference: reference, ai: ai)
    }

    private func showToast(_ t: String) {
        toast = t
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if toast == t { toast = "" }
        }
    }

    private var pickCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if videoURL == nil {
                Text("Galerinden bir video seç. Telefon videodaki kareleri tarar, aradığın anı bulup o saniyeden oynatır.")
                    .font(.footnote)
                    .foregroundColor(Theme.sub)
            } else {
                Text("Süre: " + timeString(duration)).font(.caption).foregroundColor(Theme.sub)
            }
            Button { psheet = .video } label: { Label(videoBtnTitle, systemImage: "video") }
                .buttonStyle(PrimaryButtonStyle(fill: true))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Nasıl arayacaksın?").font(.system(.headline, design: .rounded))
            SegPick(options: [0, 1, 2], label: { $0 == 0 ? "Yazı" : ($0 == 1 ? "Benzer kare" : "AI tarifi") }, selection: $mode)
            if mode == 0 {
                TextField("Videoda geçen yazı", text: $query)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .inputStyle()
                Text("Ekranda ya da tabelada görünen yazıyı bulur. Cihazda çalışır, internet gerekmez.")
                    .font(.caption)
                    .foregroundColor(Theme.sub)
            } else if mode == 1 {
                if let r = reference {
                    Image(uiImage: r)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 140)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                Button { psheet = .reference } label: { Label(reference == nil ? "Aranacak görseli seç" : "Başka görsel seç", systemImage: "photo") }
                    .buttonStyle(TonalButtonStyle(fill: true))
                Text("Seçtiğin görsele en çok benzeyen kareleri bulur. Cihazda çalışır.")
                    .font(.caption)
                    .foregroundColor(Theme.sub)
            } else {
                TextField("Anı tarif et (ör. kırmızı arabanın döndüğü an)", text: $query)
                    .inputStyle()
                Text(ai.ready ? "Seçilen kareler yapay zekâ servisine gönderilir. Tarifi ne kadar net yazarsan sonuç o kadar iyi olur." : "Bunun için ⚙️ Ayarlar’dan bir yapay zekâ sağlayıcısı (Gemini ya da görsel destekleyen bir model) bağlamalısın.")
                    .font(.caption)
                    .foregroundColor(Theme.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var rangeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Taranacak aralık").font(.system(.headline, design: .rounded))
            HStack {
                Text("Başlangıç").font(.footnote).foregroundColor(Theme.sub)
                Spacer()
                Text(timeString(start)).font(.footnote.weight(.semibold)).foregroundColor(Theme.text)
            }
            Slider(value: $start, in: 0...max(duration, 1))
            HStack {
                Text("Bitiş").font(.footnote).foregroundColor(Theme.sub)
                Spacer()
                Text(timeString(end)).font(.footnote.weight(.semibold)).foregroundColor(Theme.text)
            }
            Slider(value: $end, in: 0...max(duration, 1))
            Text("Aralığı daraltırsan arama hem hızlanır hem daha isabetli olur.")
                .font(.caption)
                .foregroundColor(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .onChange(of: start) { v in
            if end < v + 1 { end = min(duration, v + 1) }
        }
        .onChange(of: end) { v in
            if v < start + 1 { start = max(0, v - 1) }
        }
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if scanner.busy {
                ProgressView(value: scanner.progress).tint(Theme.accent)
                Text(scanner.status).font(.footnote).foregroundColor(Theme.sub)
                Button("Durdur") { scanner.cancel() }
                    .buttonStyle(TonalButtonStyle(fill: true, tint: Color.red))
            } else {
                Button { startScan() } label: { Label("Anı ara", systemImage: "magnifyingglass") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
                    .disabled(!canScan)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func momentRow(_ m: Moment) -> some View {
        Button { seek(m.time) } label: {
            HStack(spacing: 12) {
                Image(uiImage: m.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 112, height: 64)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(timeString(m.time)).font(.system(.headline, design: .rounded)).foregroundColor(Theme.text)
                    if !m.note.isEmpty {
                        Text(m.note).font(.caption).foregroundColor(Theme.sub).lineLimit(2).multilineTextAlignment(.leading)
                    }
                }
                Spacer()
                Image(systemName: "play.fill").foregroundColor(Theme.accent)
            }
        }
        .buttonStyle(.plain)
        .padding(10)
        .background(Theme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contextMenu {
            Button("Kareyi Fotoğraflara kaydet") {
                UIImageWriteToSavedPhotosAlbum(m.image, nil, nil, nil)
                showToast("Kare kaydedildi")
            }
            Button("Zamanı kopyala") { UIPasteboard.general.string = timeString(m.time) }
        }
    }

    private var resultsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Bulunan anlar").font(.system(.headline, design: .rounded))
            if let e = scanner.error {
                Text(e).font(.footnote).foregroundColor(.red)
            } else if !scanner.status.isEmpty && !scanner.busy {
                Text(scanner.status).font(.footnote).foregroundColor(Theme.sub)
            }
            ForEach(scanner.moments) { m in
                momentRow(m)
            }
            if !scanner.moments.isEmpty {
                Text("Bir ana dokununca video o saniyeden oynar. Uzun basarak kareyi kaydedebilirsin.")
                    .font(.caption)
                    .foregroundColor(Theme.sub)
            }
            if !toast.isEmpty {
                Text(toast).font(.caption).foregroundColor(Theme.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                VStack(spacing: 10) {
                    if videoURL != nil {
                        VideoPlayer(player: player)
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .padding(.horizontal, 12)
                    }
                    ScrollView {
                        VStack(spacing: 14) {
                            pickCard
                            if videoURL != nil {
                                modeCard
                                if duration > 2 { rangeCard }
                                scanCard
                                if !scanner.moments.isEmpty || !scanner.status.isEmpty || scanner.error != nil {
                                    resultsCard
                                }
                            }
                        }
                        .padding(12)
                    }
                }
            }
            .navigationTitle("Videoda an ara")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Bitti") { dismiss() } }
        }
        .sheet(item: $psheet) { s in
            switch s {
            case .video: VideoPicker { url in setVideo(url) }
            case .reference: PhotoPicker { img in reference = img }
            }
        }
        .onDisappear {
            player.pause()
            scanner.cancel()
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
    @Binding var nsfwEnabled: Bool
    let reqCount: Int
    let onClear: () -> Void
    let onResetAll: () -> Void
    let onTest: () async -> String
    @State private var testing = false
    @State private var result = ""
    @State private var confirmReset = false
    @State private var confirmNSFW = false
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
                            VStack(alignment: .leading, spacing: 7) {
                                Text("NETWEB PREFERENCES").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.4).foregroundColor(Theme.accent)
                                Text("Arama deneyimini kendine göre ayarla.").font(.system(size: 21, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
                                Text("Arama motorları, bölge, yapay zekâ bağlantısı ve gizlilik kontrolleri.")
                                    .font(.system(size: 12)).foregroundColor(Theme.sub)
                            }
                        }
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
                                Text("İçerik filtresi").font(.system(.headline, design: .rounded))
                                Toggle(isOn: Binding(
                                    get: { nsfwEnabled },
                                    set: { value in
                                        if value { confirmNSFW = true }
                                        else { nsfwEnabled = false }
                                    }
                                )) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("NSFW sonuçlarına izin ver (18+)")
                                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                                        Text("Açıldığında desteklenen web, görsel, haber ve video aramalarında yetişkin içerik filtresi kapatılır.")
                                            .font(.caption).foregroundColor(Theme.sub)
                                    }
                                }
                                .tint(Theme.accent)
                                Text("Varsayılan olarak güvenli arama açıktır. Bu ayar yalnızca arama motorunun filtresini değiştirir; her sonucun yetişkin içeriği doğru etiketleyeceğini garanti etmez.")
                                    .font(.caption).foregroundColor(Theme.sub)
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
            .alert("18+ içerik filtresi kapatılsın mı?", isPresented: $confirmNSFW) {
                Button("18 yaşından büyüğüm, etkinleştir") { nsfwEnabled = true }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Yetişkinlere yönelik arama sonuçları görünebilir. Bu ayarı yalnızca 18 yaşından büyüksen etkinleştir.")
            }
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
    case video
    case safari(URL)
    case share(String)
    var id: String {
        switch self {
        case .settings: return "settings"
        case .library: return "library"
        case .advanced: return "advanced"
        case .imageSearch: return "imageSearch"
        case .video: return "video"
        case .safari(let u): return "safari" + u.absoluteString
        case .share(let t): return "share" + String(t.hashValue)
        }
    }
}

@MainActor
struct ContentView: View {
    @State private var key = ""
    @AppStorage("region") private var region = "tr"
    @AppStorage("engine") private var engine = Engine.google
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("nsfwEnabled") private var nsfwEnabled = false
    @AppStorage("provider") private var provider = "gemini"
    @State private var gKey = ""
    @AppStorage("gModel") private var gModel = "gemini-flash-latest"
    @AppStorage("oaBase") private var oaBase = ""
    @State private var oaKey = ""
    @AppStorage("oaModel") private var oaModel = "auto"
    @AppStorage("hist") private var histJSON = "[]"
    @AppStorage("links") private var linksJSON = "[]"
    @AppStorage("reqCount") private var reqCount = 0
    @StateObject private var store = Store()
    @StateObject private var nearbyLocation = NearbySearchLocation()
    @State private var selectedTab = 0
    @State private var q = ""
    @State private var kind = SearchKind.web
    @State private var tbs = ""
    @State private var imgSize = ""
    @State private var imgType = ""
    @State private var imgMotion = "all"
    @State private var imgColor = ""
    @State private var viewer: ViewerItem?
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
    private var fullTbs: String {
        var parts: [String] = []
        if !tbs.isEmpty { parts.append(tbs) }
        if kind == .images {
            if !imgSize.isEmpty { parts.append("isz:" + imgSize) }
            if !imgType.isEmpty && imgMotion != "gif" { parts.append("itp:" + imgType) }
            if imgMotion == "gif" { parts.append("itp:animated") }
            if !imgColor.isEmpty {
                parts.append("ic:specific")
                parts.append("isc:" + imgColor)
            }
        }
        return parts.joined(separator: ",")
    }
    private var cfg: SearchCfg { SearchCfg(key: key, gl: region, hl: hl, tbs: fullTbs, nsfwEnabled: nsfwEnabled, imageMotion: imgMotion) }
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
        imgSize = ""
        imgType = ""
        imgMotion = "all"
        imgColor = ""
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
        nsfwEnabled = false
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
            var requestConfig = c
            if k == .places {
                let resolvedLocation: String? = await withCheckedContinuation { continuation in
                    nearbyLocation.resolve { continuation.resume(returning: $0) }
                }
                requestConfig.location = resolvedLocation
            }
            let did = await store.load(t, k, requestConfig, loadMore: more)
            if did { reqCount += (k == .places ? 2 : 1) }
        }
    }

    private func runSmartSearch() {
        let text = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        guard hasKey else { search(text); return }
        let normalized = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        if ["crop top", "crop-top", "kıyafet", "kombin", "outfit", "wearing"].contains(where: normalized.contains) {
            kind = .images
        } else if ["sahne", "skeç", "bölüm", "bolum", "dakika", "replik", "scene", "episode"].contains(where: normalized.contains) {
            kind = .videos
        } else {
            kind = .web
        }
        focused = false
        store.suggestions = []
        addHistory(text)
        aiText = ""
        aiErr = nil
        Task {
            await store.loadSmart(text, cfg)
            reqCount += 1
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
        } else if let u = URL(string: engine.url(t, kind, imageMotion: imgMotion)) {
            present(.safari(u))
        }
    }

    private func reloadImages() {
        guard !store.q.isEmpty && kind == .images else { return }
        if hasKey {
            runLoad(store.q, more: false)
        } else if let url = URL(string: engine.url(store.q, .images, imageMotion: imgMotion)) {
            present(.safari(url))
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

    // MARK: premium navigation

    private var netHero: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 13, weight: .bold))
                Text("NETWEB  •  SMART DISCOVERY")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.4)
                Spacer()
                Text(hasKey ? "PRO SEARCH" : "QUICK SEARCH")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Theme.accent.opacity(0.14), in: Capsule())
            }
            .foregroundColor(Theme.accent)
            Text(selectedTab == 1 ? "Keşfetmeye başla." : "Merak ettiğin her şey, tek yerde.")
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundColor(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Text("Web, görsel, haber, video ve alışveriş sonuçlarını tek bir akışta keşfet.")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 4)
    }

    private var exploreHub: some View {
        VStack(alignment: .leading, spacing: 14) {
            netHero
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                exploreTile("Görseller", detail: "Fotoğraf ve çizimler", icon: "photo.on.rectangle.angled", tint: Theme.accent) { selectedTab = 0; search(q.isEmpty ? "ilham veren tasarım" : q, kindOverride: .images) }
                exploreTile("Haberler", detail: "Güncel başlıklar", icon: "newspaper", tint: Theme.blue) { selectedTab = 0; search(q.isEmpty ? "son dakika haberleri" : q, kindOverride: .news) }
                exploreTile("Videolar", detail: "İzlenecek içerikler", icon: "play.rectangle", tint: Theme.violet) { selectedTab = 0; search(q.isEmpty ? "popüler videolar" : q, kindOverride: .videos) }
                exploreTile("Alışveriş", detail: "Ürün ve fiyatlar", icon: "bag", tint: Theme.accent) { selectedTab = 0; search(q.isEmpty ? "popüler teknoloji ürünleri" : q, kindOverride: .shopping) }
                exploreTile("Yakınımda", detail: "Konum izniyle yakındaki yerler", icon: "location", tint: Theme.blue) { selectedTab = 0; search(q.isEmpty ? "yakınımdaki popüler yerler" : q, kindOverride: .places) }
                exploreTile("Görselle ara", detail: "Kameranı kullan", icon: "camera.viewfinder", tint: Theme.violet) { selectedTab = 0; sheet = .imageSearch }
            }
            VStack(alignment: .leading, spacing: 9) {
                Text("AKILLI ARAÇLAR").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.4).foregroundColor(Theme.sub)
                Button { sheet = .advanced } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.accent)
                            .frame(width: 42, height: 42).background(Theme.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Gelişmiş arama").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Theme.text)
                            Text("Sorgunu filtrelerle hassaslaştır").font(.system(size: 12)).foregroundColor(Theme.sub)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundColor(Theme.sub)
                    }.padding(13).background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                }.buttonStyle(.plain)
                Button { sheet = .video } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "film.stack").font(.system(size: 18, weight: .semibold)).foregroundColor(Theme.violet)
                            .frame(width: 42, height: 42).background(Theme.violet.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Videoda an bul").font(.system(size: 15, weight: .semibold, design: .rounded)).foregroundColor(Theme.text)
                            Text("Metin veya görsel ipucuyla kare ara").font(.system(size: 12)).foregroundColor(Theme.sub)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundColor(Theme.sub)
                    }.padding(13).background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                }.buttonStyle(.plain)
            }.padding(16).background(Theme.card, in: RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.stroke, lineWidth: 1))
        }.padding(.horizontal, 14).padding(.bottom, 18)
    }

    private func exploreTile(_ title: String, detail: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundColor(tint)
                    .frame(width: 44, height: 44).background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 15))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
                    Text(detail).font(.system(size: 11, weight: .medium)).foregroundColor(Theme.sub).lineLimit(2)
                }
                HStack { Text("KEŞFET").font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1); Spacer(); Image(systemName: "arrow.up.right").font(.system(size: 10, weight: .bold)) }
                    .foregroundColor(tint)
            }
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
            .padding(14).background(Theme.card, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous).stroke(Theme.stroke, lineWidth: 1))
        }.buttonStyle(.plain)
    }

    private var libraryHub: some View {
        VStack(alignment: .leading, spacing: 14) {
            netHero
            VStack(alignment: .leading, spacing: 8) {
                Text("KÜTÜPHANEN").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.4).foregroundColor(Theme.sub)
                Text("Aramalarını ve bağlantılarını sakla.").font(.system(size: 17, weight: .semibold, design: .rounded)).foregroundColor(Theme.text)
                HStack(spacing: 10) {
                    statCard("GEÇMİŞ", "\(history.count)", "clock.arrow.circlepath")
                    statCard("KAYITLI", "\(links.count)", "bookmark")
                }
                Button { sheet = .library } label: { Label("Kütüphaneyi aç", systemImage: "arrow.right") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
            }.cardStyle()
        }.padding(.horizontal, 14)
    }

    private var settingsHub: some View {
        VStack(alignment: .leading, spacing: 14) {
            netHero
            VStack(alignment: .leading, spacing: 10) {
                Text("KİŞİSELLEŞTİR").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(1.4).foregroundColor(Theme.sub)
                Text("Arama deneyimini yönet.").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
                HStack { Label(hasKey ? "Serper bağlı" : "Serper bağlı değil", systemImage: hasKey ? "checkmark.circle.fill" : "circle").foregroundColor(hasKey ? Theme.accent : Theme.sub); Spacer() }
                HStack { Label("Bölge: \(region == "tr" ? "Türkiye" : region.uppercased())", systemImage: "globe"); Spacer() }
                    .foregroundColor(Theme.sub)
                Button { sheet = .settings } label: { Label("Tüm ayarları aç", systemImage: "gearshape.fill") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
            }.cardStyle()
        }.padding(.horizontal, 14)
    }

    private func statCard(_ title: String, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Image(systemName: icon).foregroundColor(Theme.accent)
            Text(value).font(.system(size: 22, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
            Text(title).font(.system(size: 9, weight: .bold, design: .rounded)).tracking(1).foregroundColor(Theme.sub)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(13).background(Theme.field, in: RoundedRectangle(cornerRadius: 16))
    }

    private var bottomNavigation: some View {
        HStack(spacing: 0) {
            tabButton("Ara", icon: "magnifyingglass", index: 0)
            tabButton("Keşfet", icon: "safari", index: 1)
            tabButton("Kütüphane", icon: "bookmark", index: 2)
            tabButton("Ayarlar", icon: "slider.horizontal.3", index: 3)
        }
        .padding(.top, 8).padding(.bottom, 8)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea(edges: .bottom)
        }
        .overlay(alignment: .top) { Rectangle().fill(Theme.stroke.opacity(0.8)).frame(height: 0.7) }
        .contentShape(Rectangle())
        .allowsHitTesting(true)
    }

    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button {
            tap()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { selectedTab = index }
            if index == 0 { focused = false }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 17, weight: selectedTab == index ? .bold : .medium))
                Text(title).font(.system(size: 9, weight: selectedTab == index ? .bold : .medium, design: .rounded))
            }
            .foregroundColor(selectedTab == index ? Theme.accent : Theme.sub)
            .frame(maxWidth: .infinity).frame(minHeight: 48)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppBackground()
                VStack(spacing: 8) {
                    if selectedTab == 0 { header }
                    ScrollView {
                        Group {
                            switch selectedTab {
                            case 0: content
                            case 1: exploreHub
                            case 2: libraryHub
                            default: settingsHub
                            }
                        }
                        .padding(.bottom, 18)
                    }
                }
            }
            // Keep the custom tab bar inside the NavigationView's safe-area layout.
            // This prevents it from overlapping the bottom-most scroll content or
            // competing with the iPhone home-indicator region for touch events.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomNavigation
                    .zIndex(100)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { titleView }
                ToolbarItemGroup(placement: .navigationBarLeading) {
                    if selectedTab == 0 {
                        Button { resetSearch() } label: { Image(systemName: "arrow.counterclockwise") }
                            .disabled(q.isEmpty && store.q.isEmpty)
                            .accessibilityLabel("Sıfırla")
                    }
                    if selectedTab == 2 {
                        Button { sheet = .library } label: { Image(systemName: "clock.arrow.circlepath") }
                            .accessibilityLabel("Geçmiş ve kayıtlılar")
                    }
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
        .fullScreenCover(item: $viewer) { v in
            ImageViewer(pics: store.pics, index: v.index, isGIFMode: imgMotion == "gif", onSaveLink: { p in
                saveLink(title: p.title ?? "Görsel", url: p.link ?? p.imageUrl ?? "", sub: p.source ?? "")
            })
            .preferredColorScheme(.dark)
        }
        .onAppear {
            key = CredentialVault.migrateLegacy("serperKey")
            gKey = CredentialVault.migrateLegacy("gKey")
            oaKey = CredentialVault.migrateLegacy("oaKey")
        }
        .onChange(of: key) { _ = CredentialVault.write($0, for: "serperKey") }
        .onChange(of: gKey) { _ = CredentialVault.write($0, for: "gKey") }
        .onChange(of: oaKey) { _ = CredentialVault.write($0, for: "oaKey") }
        .onChange(of: q) { new in
            if focused { store.suggest(new, hl: hl) }
        }
        .onChange(of: tbs) { _ in
            if hasKey && !store.q.isEmpty { runLoad(store.q, more: false) }
        }
        .onChange(of: region) { _ in
            if hasKey && !store.q.isEmpty { runLoad(store.q, more: false) }
        }
        .onChange(of: nsfwEnabled) { _ in
            if hasKey && !store.q.isEmpty { runLoad(store.q, more: false) }
        }
        .onChange(of: imgSize) { _ in reloadImages() }
         .onChange(of: imgType) { _ in reloadImages() }
        .onChange(of: imgMotion) { _ in reloadImages() }
        .onChange(of: imgColor) { _ in reloadImages() }
        .preferredColorScheme(schemePref)
    }

    @ViewBuilder
    private func sheetContent(_ s: Sheet) -> some View {
        switch s {
        case .settings:
            SettingsView(key: $key, region: $region, engine: $engine, appearance: $appearance, provider: $provider, gKey: $gKey, gModel: $gModel, oaBase: $oaBase, oaKey: $oaKey, oaModel: $oaModel, nsfwEnabled: $nsfwEnabled, reqCount: reqCount, onClear: {
                history = []
                links = []
            }, onResetAll: { resetAll() }, onTest: { await testAI() })
        case .library:
            LibrarySheet(history: Binding(get: { history }, set: { history = $0 }), links: Binding(get: { links }, set: { links = $0 }), onSearch: { t in search(t) }, onOpen: { u in open(u) })
        case .advanced:
            AdvancedSheet(initial: q, onApply: { t in search(t) })
        case .imageSearch:
            ImageSearchSheet(ai: aiCfg, onSearch: { t in search(t) })
        case .video:
            VideoMomentSheet(ai: aiCfg)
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
                Button { search() } label: {
                    Group {
                        if store.loading {
                            ProgressView().tint(.white)
                        } else {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 16, weight: .bold))
                        }
                    }
                    .frame(width: 22, height: 22)
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(store.loading ? "Arama sürüyor" : "Ara")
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

    private var sizeLabel: String {
        switch imgSize {
        case "l": return "Büyük"
        case "m": return "Orta"
        case "i": return "Simge"
        default: return "Boyut"
        }
    }
    private var imageMotionLabel: String {
        switch imgMotion {
        case "gif": return "GIF"
        case "normal": return "Normal"
        default: return "Görsel biçimi"
        }
    }
    private var typeLabel: String {
        switch imgType {
        case "photo": return "Fotoğraf"
        case "face": return "Yüz"
        case "lineart": return "Çizim"
        case "clipart": return "Küçük resim"
        default: return "Tür"
        }
    }
    private var colorLabel: String {
        let names: [String: String] = ["red": "Kırmızı", "orange": "Turuncu", "yellow": "Sarı", "green": "Yeşil", "teal": "Turkuaz", "blue": "Mavi", "purple": "Mor", "pink": "Pembe", "white": "Beyaz", "gray": "Gri", "black": "Siyah", "brown": "Kahverengi"]
        return names[imgColor] ?? "Renk"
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
                if kind == .images {
                    Menu {
                        Picker("Boyut", selection: $imgSize) {
                            Text("Her boyut").tag("")
                            Text("Büyük").tag("l")
                            Text("Orta").tag("m")
                            Text("Simge").tag("i")
                        }
                    } label: {
                        pill("arrow.up.left.and.arrow.down.right", sizeLabel)
                    }
                    Menu {
                        Picker("Görsel biçimi", selection: $imgMotion) {
                            Text("Tümü").tag("all")
                            Text("Normal görseller").tag("normal")
                            Text("GIF animasyonları").tag("gif")
                        }
                        Divider()
                        Picker("İçerik türü", selection: $imgType) {
                            Text("Her tür").tag("")
                            Text("Fotoğraf").tag("photo")
                            Text("Yüz").tag("face")
                            Text("Çizim").tag("lineart")
                            Text("Küçük resim").tag("clipart")
                        }
                    } label: {
                        pill(imgMotion == "gif" ? "play.rectangle" : "photo.on.rectangle", imageMotionLabel)
                    }
                    Menu {
                        Picker("Renk", selection: $imgColor) {
                            Text("Her renk").tag("")
                            Text("Kırmızı").tag("red")
                            Text("Turuncu").tag("orange")
                            Text("Sarı").tag("yellow")
                            Text("Yeşil").tag("green")
                            Text("Turkuaz").tag("teal")
                            Text("Mavi").tag("blue")
                            Text("Mor").tag("purple")
                            Text("Pembe").tag("pink")
                            Text("Beyaz").tag("white")
                            Text("Gri").tag("gray")
                            Text("Siyah").tag("black")
                            Text("Kahverengi").tag("brown")
                        }
                    } label: {
                        pill("paintpalette", colorLabel)
                    }
                }
                Button { runSmartSearch() } label: { pill("sparkles", "Akıllı ara") }
                    .buttonStyle(.plain)
                Button { sheet = .imageSearch } label: { pill("camera.viewfinder", "Görselle ara") }
                    .buttonStyle(.plain)
                Button { sheet = .video } label: { pill("video", "Videoda an ara") }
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
            netHero
            if !hasKey { keylessCard }
            toolsCard
            if !history.isEmpty { recentCard }
            quickCard
            tipsCard
        }
    }

    private var toolsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Araçlar").font(.system(.headline, design: .rounded))
            HStack(spacing: 8) {
                Button { sheet = .imageSearch } label: { Label("Görselle ara", systemImage: "camera.viewfinder") }
                    .buttonStyle(PrimaryButtonStyle(fill: true))
                Button { sheet = .video } label: { Label("Videoda an ara", systemImage: "video") }
                    .buttonStyle(TonalButtonStyle(fill: true))
            }
            Text("Görselden nesne, yazı ve QR oku, web’de eşleştir. Videoda yazıyla, benzer kareyle ya da tarifle bir anı bul.")
                .font(.caption)
                .foregroundColor(Theme.sub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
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
                    PicCell(pic: store.pics[i], isGIF: imgMotion == "gif", onTap: { viewer = ViewerItem(index: i) })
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
        nav.backgroundColor = UIColor { t in t.userInterfaceStyle == .dark ? UIColor(hex: 0x090D14) : UIColor(hex: 0xF5F7FA) }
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
