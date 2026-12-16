import SwiftUI
import Foundation

/// Editor avanzado de tamaño fijo: permite corregir bytes sin asumir un layout UnityFS.
struct BinaryPatchEditor: View {
    let source: Data
    @Binding var output: Output?
    @Binding var message: String

    @State private var offsetText = "0x80"
    @State private var replacementText = ""
    @State private var undoStack: [Data] = []

    private var current: Data { output?.data ?? source }

    private var selectedOffset: Int? {
        let raw = offsetText.trimmingCharacters(in: .whitespacesAndNewlines)
        let hex = raw.lowercased().hasPrefix("0x") ? String(raw.dropFirst(2)) : raw
        guard !hex.isEmpty, let offset = Int(hex, radix: 16),
              offset >= 0, offset < current.count else { return nil }
        return offset
    }

    private var preview: String {
        guard let offset = selectedOffset else {
            return "Escribe una posición hexadecimal válida."
        }
        let end = min(current.count, offset + 16)
        return current[offset..<end].map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    private func applyBytes() {
        guard let offset = selectedOffset else {
            message = "La posición hexadecimal no existe en este archivo."
            return
        }
        let cleaned = replacementText.filter { !$0.isWhitespace }
        let allowed = CharacterSet(charactersIn: "0123456789ABCDEFabcdef")
        guard !cleaned.isEmpty, cleaned.count.isMultiple(of: 2),
              cleaned.count <= 1024,
              cleaned.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            message = "Escribe entre 1 y 512 bytes hexadecimales completos, por ejemplo: 00 FF 2A."
            return
        }

        var replacement: [UInt8] = []
        for index in stride(from: 0, to: cleaned.count, by: 2) {
            let start = cleaned.index(cleaned.startIndex, offsetBy: index)
            let end = cleaned.index(start, offsetBy: 2)
            guard let value = UInt8(cleaned[start..<end], radix: 16) else {
                message = "Valor hexadecimal incorrecto."
                return
            }
            replacement.append(value)
        }
        guard replacement.count <= current.count - offset else {
            message = "La modificación sobrepasa el final del archivo."
            return
        }

        undoStack.append(current)
        if undoStack.count > 20 { undoStack.removeFirst() }
        var changed = current
        changed.replaceSubrange(offset..<(offset + replacement.count), with: replacement)
        output = Output(data: changed)
        message = "Se modificaron \(replacement.count) bytes en 0x\(String(offset, radix: 16).uppercased()). Exporta una copia para guardar."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("EDITOR DE ARCHIVO", systemImage: "square.and.pencil")
                .font(.headline)
                .foregroundStyle(.red)
            Text("Modifica bytes en hexadecimal, conservando el tamaño y el archivo original. No altera automáticamente estructuras del juego.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Tamaño: \(ByteCountFormatter.string(fromByteCount: Int64(source.count), countStyle: .file))")
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            TextField("Posición hexadecimal (p. ej., 0x80)", text: $offsetText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .padding(12)
                .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))

            Text("Bytes actuales (hasta 16 desde esa posición):")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(preview)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            TextField("Nuevos bytes: 00 FF 2A", text: $replacementText, axis: .vertical)
                .lineLimit(2...4)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .padding(12)
                .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))

            Button(action: applyBytes) {
                Label("APLICAR CAMBIO", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
                    .padding(12)
                    .background(Color.red, in: RoundedRectangle(cornerRadius: 10))
                    .foregroundStyle(.white)
            }
            HStack {
                Button("Deshacer") {
                    guard let previous = undoStack.popLast() else { return }
                    output = Output(data: previous)
                    message = "Se deshizo la última modificación."
                }
                .disabled(undoStack.isEmpty)
                Spacer()
                Button("Restaurar original") {
                    undoStack.removeAll()
                    output = nil
                    message = "Copia restaurada. El archivo importado no se modificó."
                }
                .disabled(output == nil)
            }
            .font(.subheadline)

            Text("Aviso: cambiar bytes sin conocer el formato puede invalidar el archivo. Guarda y verifica una copia antes de utilizarla.")
                .font(.caption2)
                .foregroundStyle(.orange)
        }
        .padding(16)
        .background(Color(white: 0.065), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.red.opacity(0.6), lineWidth: 1))
    }
}
