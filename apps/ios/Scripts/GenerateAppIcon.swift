#!/usr/bin/env swift
// Draws the app icon: a white "M" on the site's green.
//
// Usage: swift Scripts/GenerateAppIcon.swift <output.png>

import AppKit
import CoreText

let arguments = CommandLine.arguments
guard arguments.count == 2 else {
    FileHandle.standardError.write("usage: swift GenerateAppIcon.swift <output.png>\n".data(using: .utf8)!)
    exit(1)
}
let outputPath = arguments[1]
let size = 1024

func fail(_ message: String) -> Never {
    FileHandle.standardError.write("\(message)\n".data(using: .utf8)!)
    exit(1)
}

// App Store icons must be opaque, so the context has no alpha channel.
guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let context = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
      ) else {
    fail("could not create \(size)x\(size) bitmap")
}

// Header green from client/src/components/Navbar.jsx (#03C988).
context.setFillColor(red: 3 / 255, green: 201 / 255, blue: 136 / 255, alpha: 1)
context.fill(CGRect(x: 0, y: 0, width: size, height: size))

let font = CTFontCreateWithName("MenloBold" as CFString, 600, nil)
let letter = NSAttributedString(string: "M", attributes: [
    NSAttributedString.Key(kCTFontAttributeName as String): font,
    NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(red: 1, green: 1, blue: 1, alpha: 1),
])
let line = CTLineCreateWithAttributedString(letter)
// Centre the glyph's own bounds rather than its line box, which has room for a descender.
let glyphBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
context.textPosition = CGPoint(
    x: (CGFloat(size) - glyphBounds.width) / 2 - glyphBounds.minX,
    y: (CGFloat(size) - glyphBounds.height) / 2 - glyphBounds.minY
)
CTLineDraw(line, context)

guard let image = context.makeImage(),
      let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
    fail("could not encode PNG")
}
do {
    try png.write(to: URL(fileURLWithPath: outputPath))
} catch {
    fail("\(error)")
}
