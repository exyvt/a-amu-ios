//
//  Fonts.swift
//  a-amusement
//

import Combine
import CoreText
import SwiftUI
import UniformTypeIdentifiers

/// A font choice: a built-in option or a custom font PostScript name.
struct FontChoice: Hashable, RawRepresentable {
    var rawValue: String

    init?(rawValue: String) {
        self.rawValue = rawValue
    }

    init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    static let system = FontChoice("system")
    static let rounded = FontChoice("rounded")
    static let serif = FontChoice("serif")
    static let monospaced = FontChoice("monospaced")

    var displayName: String {
        if let opt = AppFontOption(rawValue: rawValue) { return opt.displayName }
        return CustomFontStore.shared.displayName(for: rawValue) ?? rawValue
    }

    var builtIn: AppFontOption? { AppFontOption(rawValue: rawValue) }

    func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch rawValue {
        case "system":
            return .system(size: size, weight: weight)
        case "rounded":
            return .system(size: size, weight: weight, design: .rounded)
        case "serif":
            return .system(size: size, weight: weight, design: .serif)
        case "monospaced":
            return .system(size: size, weight: weight, design: .monospaced)
        default:
            return .custom(rawValue, size: size).weight(weight)
        }
    }
}

struct CustomFont: Codable, Identifiable, Hashable {
    let postScriptName: String
    let fileName: String
    let displayName: String
    var id: String { postScriptName }
}

@MainActor
final class CustomFontStore: ObservableObject {
    static let shared = CustomFontStore()

    @Published private(set) var fonts: [CustomFont] = []
    private let key = "customFonts"

    private var folder: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Fonts", isDirectory: true)
    }

    init() {
        load()
        registerAll()
    }

    func reload() {
        load()
        registerAll()
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let list = try? JSONDecoder().decode([CustomFont].self, from: data) {
            fonts = list
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(fonts) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func registerAll() {
        for f in fonts {
            let url = folder.appendingPathComponent(f.fileName)
            if FileManager.default.fileExists(atPath: url.path) {
                CTFontManagerRegisterFontsForURL(url as CFURL, .persistent, nil)
            }
        }
    }

    func displayName(for raw: String) -> String? {
        fonts.first { $0.postScriptName == raw }?.displayName
    }

    func install(from url: URL) throws -> CustomFont {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dest = folder.appendingPathComponent(url.lastPathComponent)
        if FileManager.default.fileExists(atPath: dest.path) {
            try? FileManager.default.removeItem(at: dest)
        }
        try FileManager.default.copyItem(at: url, to: dest)

        var error: Unmanaged<CFError>?
        CTFontManagerRegisterFontsForURL(dest as CFURL, .persistent, &error)

        let descriptors = CTFontManagerCreateFontDescriptorsFromURL(dest as CFURL) as? [CTFontDescriptor] ?? []
        guard let desc = descriptors.first,
              let ps = CTFontDescriptorCopyAttribute(desc, kCTFontNameAttribute) as? String else {
            if let e = error?.takeRetainedValue() { throw e }
            throw NSError(domain: "Fonts", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not read the font file."])
        }

        let display = (CTFontDescriptorCopyAttribute(desc, kCTFontDisplayNameAttribute) as? String)
            ?? url.deletingPathExtension().lastPathComponent

        fonts.removeAll { $0.postScriptName == ps }
        let font = CustomFont(postScriptName: ps, fileName: dest.lastPathComponent, displayName: display)
        fonts.append(font)
        persist()
        return font
    }

    func remove(_ font: CustomFont) {
        let url = folder.appendingPathComponent(font.fileName)
        CTFontManagerUnregisterFontsForURL(url as CFURL, .persistent, nil)
        try? FileManager.default.removeItem(at: url)
        fonts.removeAll { $0.postScriptName == font.postScriptName }
        persist()
    }
}

extension UTType {
    static var ttfFont: UTType { UTType(filenameExtension: "ttf") ?? .font }
    static var otfFont: UTType { UTType(filenameExtension: "otf") ?? .font }
}
