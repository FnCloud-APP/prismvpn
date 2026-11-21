import AppKit

let image = NSImage(size: NSSize(width: 800, height: 520))
image.lockFocus()
NSGradient(starting: NSColor(calibratedRed: 0.92, green: 0.97, blue: 0.98, alpha: 1), ending: .white)!.draw(in: NSRect(x: 0, y: 0, width: 800, height: 520), angle: -90)
func label(_ text: String, _ y: CGFloat, _ size: CGFloat) {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    (text as NSString).draw(in: NSRect(x: 0, y: y, width: 800, height: 60), withAttributes: [.font: NSFont.systemFont(ofSize: size), .foregroundColor: NSColor.darkGray, .paragraphStyle: style])
}
label("Install PrismVPN", 420, 36)
label("安装 PrismVPN 棱镜", 380, 23)
label("Drag the icon onto Applications to install", 335, 19)
label("把图标拖到右侧「应用程序」文件夹即可完成安装", 300, 16)
label("① Drag 拖动                              ② Drop here 放到这里", 35, 20)
let arrow = NSBezierPath()
arrow.move(to: NSPoint(x: 325, y: 210))
arrow.line(to: NSPoint(x: 455, y: 210))
arrow.line(to: NSPoint(x: 455, y: 235))
arrow.line(to: NSPoint(x: 505, y: 195))
arrow.line(to: NSPoint(x: 455, y: 155))
arrow.line(to: NSPoint(x: 455, y: 180))
arrow.line(to: NSPoint(x: 325, y: 180))
arrow.close()
NSColor.systemTeal.setFill()
arrow.fill()
image.unlockFocus()
let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
