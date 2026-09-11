import AppKit
let output = CommandLine.arguments[1]
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let t = AffineTransform(scale: CGFloat(pixels)/1024)
        (t as NSAffineTransform).concat()
        let bg = NSBezierPath(roundedRect: NSRect(x: 60,y: 60,width: 904,height: 904), xRadius: 210,yRadius: 210)
        NSGradient(starting: NSColor(red:0.03,green:0.12,blue:0.23,alpha:1), ending:NSColor(red:0.06,green:0.48,blue:0.51,alpha:1))!.draw(in:bg,angle:50)
        let screen = NSBezierPath()
        screen.move(to:NSPoint(x:220,y:300)); screen.line(to:NSPoint(x:804,y:300))
        screen.line(to:NSPoint(x:710,y:725)); screen.line(to:NSPoint(x:314,y:725));screen.close()
        NSColor.white.withAlphaComponent(0.18).setFill();screen.fill()
        NSColor(red:0.58,green:0.96,blue:0.87,alpha:1).setStroke();screen.lineWidth=22;screen.stroke()
        let hinge=NSBezierPath(roundedRect:NSRect(x:180,y:230,width:664,height:35),xRadius:17,yRadius:17)
        NSColor.white.setFill();hinge.fill()
        let line=NSBezierPath();line.move(to:NSPoint(x:358,y:490));line.curve(to:NSPoint(x:672,y:530),controlPoint1:NSPoint(x:455,y:620),controlPoint2:NSPoint(x:565,y:405));line.lineWidth=30;line.lineCapStyle = .round;NSColor.white.setStroke();line.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let name="icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:output).appendingPathComponent(name))
    }
}
