import CoreText
import SwiftUI
import UIKit

extension Color {
    /// Açık ve koyu görünüm için ayrı değer taşıyan renk.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}

/// Koyu temanın nötr renkleri: zemin, yüzeyler, ayırıcı ve yazı.
struct DarkPalette {
    var bg: UInt32
    /// Kart ve sayfa yüzeyi.
    var surface: UInt32
    /// Çip ve yükseltilmiş yüzey.
    var surface2: UInt32
    var tabBar: UInt32
    var line: UInt32
    var ink: UInt32
    var muted: UInt32

    /// Sıcak grafit: seçili palet.
    static let warmGraphite = DarkPalette(bg: 0x161514, surface: 0x22201E, surface2: 0x2E2B28, tabBar: 0x1B1A18,
                                          line: 0x2E2B28, ink: 0xF2F0EC, muted: 0xA29E98)
    /// Nötr koyu gri: şu an kullanılmıyor. Dönmek için `Theme.dark = .neutralGray` yazmak yeterli.
    static let neutralGray = DarkPalette(bg: 0x121214, surface: 0x1C1C1E, surface2: 0x2C2C2E, tabBar: 0x18181A,
                                         line: 0x2C2C2E, ink: 0xF2F2F2, muted: 0x9A9A9E)
}

/// "Ferah" tasarımının renkleri.
enum Theme {
    /// Koyu temada kullanılan palet. Tek satırla değiştirilir.
    static let dark: DarkPalette = .warmGraphite

    static let bg = Color(light: 0xF4F8F8, dark: dark.bg)
    static let surface = Color(light: 0xFFFFFF, dark: dark.surface)
    static let surface2 = Color(light: 0xEAF2F2, dark: dark.surface2)
    static let tabBar = Color(light: 0xFFFFFF, dark: dark.tabBar)
    static let ink = Color(light: 0x0F2A2E, dark: dark.ink)
    static let muted = Color(light: 0x4F6A6E, dark: dark.muted)
    static let line = Color(light: 0xD6E4E5, dark: dark.line)

    /// Ana renk: düğme ve seçili öğe dolgusu. İki temada da aynı lacivert ailesinde kalır ve
    /// üstündeki yazı hep beyazdır; koyu temada yalnızca zeminden ayrışacak kadar açılır.
    /// (Beyaz yazıyla kontrast: açık 10,6:1, koyu 5,3:1; koyu zeminle dolgu kontrastı 3,2:1.)
    static let primary = Color(light: 0x1B3A8C, dark: 0x3D63D6)
    static let onPrimary = Color(light: 0xFFFFFF, dark: 0xFFFFFF)
    /// Ana rengin metin, ikon ve bağlantılarda kullanılan tonu; koyu temada okunur kalması için açılır.
    static let primaryText = Color(light: 0x1B3A8C, dark: 0xA9C2FF)

    static let good = Color(light: 0x17855A, dark: 0x46C98A)
    static let onGood = Color(light: 0xFFFFFF, dark: 0x04210F)
    static let mid = Color(light: 0xF0B429, dark: 0xF5C451)
    static let onMid = Color(light: 0x2B1D00, dark: 0x2B1D00)
    static let bad = Color(light: 0xC8382F, dark: 0xFF7A6E)
    static let onBad = Color(light: 0xFFFFFF, dark: 0x2A0300)
    static let badSoft = Color(light: 0xF8CBC6, dark: 0xFFD0CA)
    static let onBadSoft = Color(light: 0x7A1D16, dark: 0x5C120C)
    static let goodSoft = Color(light: 0xBDEACF, dark: 0xBFF0D6)
    static let onGoodSoft = Color(light: 0x0B4F33, dark: 0x06391F)

    static let warnBg = Color(light: 0xFDE8C8, dark: 0x3D2A0C)
    static let warnInk = Color(light: 0x7A4300, dark: 0xFFD38A)
    static let okBg = Color(light: 0xD7F1EA, dark: 0x0F3B33)
    static let okInk = Color(light: 0x0B5D4A, dark: 0x8FE3CC)
    /// `okInk` dolgunun üstündeki yazı.
    static let onOkInk = Color(light: 0xFFFFFF, dark: 0x04241C)

    /// Çizimlerin (avatar, madalya, zincir) dış çizgisi; temadan bağımsızdır.
    static let artInk = Color(light: 0x1D3438, dark: 0x1D3438)
    /// Sifon zincirinin halkaları ve tutamağı.
    static let chainLink = Color(light: 0x8A9EA0, dark: 0x8A9EA0)
    static let chainHandle = Color(light: 0x1B3A8C, dark: 0x3D63D6)
    /// Yenilemede kartların arkasında akan su.
    static let waterBack = Color(light: 0x7CC6DC, dark: 0x7CC6DC)
    static let waterFront = Color(light: 0x4FB3CF, dark: 0x4FB3CF)

    /// Harita pinlerinin çerçevesi.
    static let pinBorder = Color(light: 0xFFFFFF, dark: dark.surface)

    static let shadow = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor.black.withAlphaComponent(0.45)
            : UIColor(hex: 0x0F2A2E, alpha: 0.10)
    })
}

extension ScoreLevel {
    var fill: Color {
        switch self {
        case .good: return Theme.good
        case .mid: return Theme.mid
        case .bad: return Theme.bad
        }
    }

    var ink: Color {
        switch self {
        case .good: return Theme.onGood
        case .mid: return Theme.onMid
        case .bad: return Theme.onBad
        }
    }
}

extension StatusKind {
    var background: Color { self == .ok ? Theme.okBg : Theme.warnBg }
    var ink: Color { self == .ok ? Theme.okInk : Theme.warnInk }
}

// MARK: Yazı tipi

enum AppFont {
    enum Weight {
        case regular, medium, semibold, bold, extraBold

        var fontName: String {
            switch self {
            case .regular: return "Figtree-Regular"
            case .medium: return "Figtree-Medium"
            case .semibold: return "Figtree-SemiBold"
            case .bold: return "Figtree-Bold"
            case .extraBold: return "Figtree-ExtraBold"
            }
        }
    }

    /// Pakete eklenen Figtree dosyalarını sisteme tanıtır.
    static func registerAll() {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Font {
    /// Figtree; Dinamik Yazı Tipi ayarıyla birlikte ölçeklenir.
    static func app(_ size: CGFloat, _ weight: AppFont.Weight = .regular) -> Font {
        .custom(weight.fontName, size: size, relativeTo: size >= 24 ? .title2 : .body)
    }
}
