import AppKit
let set = URL(fileURLWithPath:".build-game/Reading.iconset")
try FileManager.default.createDirectory(at:set,withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size*scale
        let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)!
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
        let panel = NSBezierPath(roundedRect:CGRect(x:64,y:64,width:896,height:896),xRadius:200,yRadius:200)
        NSGradient(starting:NSColor(red:0.03,green:0.32,blue:0.40,alpha:1),ending:NSColor(red:0.12,green:0.80,blue:0.76,alpha:1))!.draw(in:panel,angle:90)
        func polygon(_ pts:[(Int,Int)],_ color:NSColor) {
            let p = NSBezierPath()
            for (i,pt) in pts.enumerated() {
                let a = CGPoint(x:pt.0,y:pt.1)
                if i == 0 { p.move(to:a) } else { p.line(to:a) }
            }
            p.close()
            color.setFill()
            p.fill()
        }
        let cream = NSColor(red:1,green:0.96,blue:0.81,alpha:1)
        let dark = NSColor(red:0.08,green:0.18,blue:0.27,alpha:1)
        let orange = NSColor(red:1,green:0.55,blue:0.09,alpha:1)
        for flip in [false,true] {
            ctx.saveGState()
            if flip { ctx.translateBy(x:1024,y:0);ctx.scaleBy(x:-1,y:1) }
            polygon([(512,350),(205,578),(258,848),(415,725),(512,743)],orange)
            polygon([(263,656),(291,764),(355,702)],dark)
            polygon([(512,350),(205,578),(353,575),(512,444)],cream)
            dark.setFill()
            NSBezierPath(ovalIn:CGRect(x:349,y:580,width:50,height:62)).fill()
            polygon([(512,145),(164,237),(164,496),(512,395)],dark)
            polygon([(506,178),(190,261),(190,530),(425,478),(506,416)],cream)
            polygon([(227,760),(233,742),(251,736),(233,730),(227,712),(221,730),(203,736),(221,742)],cream)
            ctx.restoreGState()
        }
        polygon([(456,480),(568,480),(512,420)],dark)
        NSGraphicsContext.restoreGraphicsState()
        let file = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using:.png,properties:[:])!.write(to:set.appendingPathComponent(file))
    }
}
