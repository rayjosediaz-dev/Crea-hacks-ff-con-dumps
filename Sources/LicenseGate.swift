import SwiftUI
import Foundation

/// No secrets are embedded in the app. Configure the HTTPS endpoint through the
/// PANTHER_LICENSE_URL build setting, exposed in Info.plist.
@MainActor
final class LicenseSession: ObservableObject {
    @Published var isAuthorized = false
    @Published var isChecking = false
    @Published var errorMessage: String?
    @Published var expiresAt: Date?
    @Published var enteredKey = ""
    private let storedKeyName = "panther.license.key"

    private var endpoint: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "PantherLicenseURL") as? String,
              let url = URL(string: raw), url.scheme == "https",
              url.host != nil else { return nil }
        return url
    }

    func restore() async {
        guard let key = UserDefaults.standard.string(forKey: storedKeyName), !key.isEmpty else { return }
        enteredKey = key
        await validate(key)
    }

    func validate(_ input: String) async {
        let key = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { errorMessage = "Introduce tu key."; return }
        guard let endpoint else {
            errorMessage = "El servidor de licencias no está configurado."
            return
        }
        isChecking = true
        isAuthorized = false
        errorMessage = nil
        defer { isChecking = false }

        do {
            var request = URLRequest(url: endpoint)
            request.httpMethod = "POST"
            request.timeoutInterval = 12
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.httpBody = try JSONEncoder().encode(ValidationRequest(key: key))
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw LicenseError.message("No se pudo contactar al servidor.")
            }
            guard (200...299).contains(http.statusCode) else {
                if http.statusCode == 401 || http.statusCode == 403 {
                    throw LicenseError.message("Key inválida, vencida o revocada.")
                }
                throw LicenseError.message("Servidor no disponible (\(http.statusCode)).")
            }
            let answer = try JSONDecoder().decode(ValidationResponse.self, from: data)
            guard answer.valid else {
                throw LicenseError.message(answer.message ?? "Key inválida o vencida.")
            }
            if let expiry = answer.expiresAt, let date = ISO8601DateFormatter().date(from: expiry) {
                guard date > Date() else { throw LicenseError.message("Esta key ha vencido.") }
                expiresAt = date
            } else {
                expiresAt = nil
            }
            UserDefaults.standard.set(key, forKey: storedKeyName)
            enteredKey = key
            isAuthorized = true
        } catch {
            errorMessage = (error as? LicenseError)?.localizedDescription ?? "No se pudo verificar la key. Revisa tu conexión."
            isAuthorized = false
        }
    }

    func signOut() {
        UserDefaults.standard.removeObject(forKey: storedKeyName)
        enteredKey = ""
        expiresAt = nil
        errorMessage = nil
        isAuthorized = false
    }
}

private struct ValidationRequest: Encodable { let key: String }
private struct ValidationResponse: Decodable {
    let valid: Bool
    let expiresAt: String?
    let message: String?
    enum CodingKeys: String, CodingKey {
        case valid, message
        case expiresAt = "expires_at"
    }
}
private enum LicenseError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        if case .message(let value) = self { return value }
        return nil
    }
}

struct LicenseGateView: View {
    @StateObject private var session = LicenseSession()

    var body: some View {
        Group {
            if session.isAuthorized {
                MainView()
                    .safeAreaInset(edge: .top) {
                        HStack {
                            Image(systemName: "checkmark.shield.fill")
                            Text("KEY ACTIVA").font(.caption.bold())
                            Spacer()
                            Button("Cerrar sesión") { session.signOut() }
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.red)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.95))
                    }
            } else {
                LoginScreen(session: session)
            }
        }
        .task { await session.restore() }
    }
}

private struct LoginScreen: View {
    @ObservedObject var session: LicenseSession
    @FocusState private var focused: Bool

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 40)
                    ZStack {
                        Circle().stroke(Color.red.opacity(0.22), lineWidth: 1).frame(width: 132, height: 132)
                        Circle().stroke(Color.red.opacity(0.8), style: StrokeStyle(lineWidth: 2, dash: [10, 6])).frame(width: 110, height: 110)
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 52, weight: .light))
                            .foregroundStyle(.red)
                            .shadow(color: .red.opacity(0.75), radius: 18)
                    }
                    VStack(spacing: 8) {
                        Text("PANTHER ACCESS")
                            .font(.system(size: 29, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                        Text("ACTIVACIÓN CON KEY")
                            .font(.caption.weight(.semibold))
                            .tracking(4)
                            .foregroundStyle(.red)
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        Label("LICENCIA DE ACCESO", systemImage: "key.fill")
                            .font(.caption.bold())
                            .foregroundStyle(.red)
                        HStack {
                            Image(systemName: "key.horizontal").foregroundStyle(.red)
                            TextField("PANTHER-XXXX-XXXX-XXXX", text: $session.enteredKey)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .textContentType(.password)
                                .focused($focused)
                                .foregroundStyle(.white)
                                .font(.system(.body, design: .monospaced))
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.red.opacity(0.65), lineWidth: 1))
                        if let error = session.errorMessage {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                                .font(.footnote)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Button {
                            focused = false
                            Task { await session.validate(session.enteredKey) }
                        } label: {
                            HStack {
                                if session.isChecking { ProgressView().tint(.black) }
                                else { Image(systemName: "lock.open.fill") }
                                Text(session.isChecking ? "VALIDANDO..." : "ACTIVAR ACCESO")
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .foregroundStyle(.black)
                            .background(.red, in: RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(session.isChecking || session.enteredKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(20)
                    .background(Color(white: 0.065), in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.red.opacity(0.55), lineWidth: 1))
                    VStack(spacing: 8) {
                        Label("Acceso protegido mediante validación online", systemImage: "checkmark.shield")
                        Text("Una key válida es necesaria para entrar.")
                    }
                    .font(.caption)
                    .foregroundStyle(.gray)
                    Spacer(minLength: 40)
                    Text("PANTHER  /  SECURE ACCESS")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.gray)
                }
                .padding(24)
                .frame(minHeight: geometry.size.height)
            }
        }
        .background(LinearGradient(colors: [.black, Color.red.opacity(0.16), .black], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea())
    }
}
