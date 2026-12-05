import Cocoa
import CoreImage

// MARK: - 像素数据：原创黑白极简「马身牛头（牛马）」(每格 2pt，总尺寸 44x36)
struct PixelRect {
    let x: CGFloat
    let y: CGFloat
    let w: CGFloat
    let h: CGFloat
    let isCutout: Bool
    init(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, cutout: Bool = false) {
        self.x = x; self.y = y; self.w = w; self.h = h; self.isCutout = cutout
    }
}

let niumaFrame1: [PixelRect] = [
    PixelRect(26, 0, 2, 4), PixelRect(28, 2, 2, 2),
    PixelRect(38, 0, 2, 4), PixelRect(36, 2, 2, 2),
    PixelRect(24, 5, 2, 2),
    PixelRect(26, 4, 12, 8),
    PixelRect(38, 6, 4, 6),
    PixelRect(41, 11, 2, 2), PixelRect(39, 12, 2, 2),
    PixelRect(22, 9, 6, 6),
    PixelRect(8, 13, 18, 9),
    PixelRect(6, 15, 2, 6),
    PixelRect(4, 13, 3, 2), PixelRect(2, 15, 3, 3), PixelRect(0, 18, 3, 4),
    PixelRect(8, 22, 3, 5), PixelRect(6, 27, 3, 5), PixelRect(4, 32, 3, 4),
    PixelRect(13, 22, 2, 6), PixelRect(14, 28, 3, 4),
    PixelRect(21, 22, 3, 5), PixelRect(24, 27, 3, 5), PixelRect(26, 32, 3, 4),
    PixelRect(18, 22, 2, 6), PixelRect(19, 28, 2, 4),
    PixelRect(34, 6, 2, 2, cutout: true),
    PixelRect(39, 8, 1, 2, cutout: true)
]

let niumaFrame2: [PixelRect] = [
    PixelRect(26, 1, 2, 4), PixelRect(28, 3, 2, 2),
    PixelRect(38, 1, 2, 4), PixelRect(36, 3, 2, 2),
    PixelRect(24, 6, 2, 2),
    PixelRect(26, 5, 12, 8),
    PixelRect(38, 7, 4, 6),
    PixelRect(41, 12, 2, 2), PixelRect(39, 13, 2, 2),
    PixelRect(22, 10, 6, 6),
    PixelRect(8, 14, 18, 9),
    PixelRect(6, 16, 2, 6),
    PixelRect(4, 14, 3, 2), PixelRect(1, 13, 3, 3), PixelRect(0, 16, 2, 3),
    PixelRect(10, 23, 3, 6), PixelRect(12, 29, 3, 6),
    PixelRect(20, 23, 3, 6), PixelRect(18, 29, 3, 6),
    PixelRect(34, 7, 2, 2, cutout: true),
    PixelRect(39, 9, 1, 2, cutout: true)
]

struct CamoColors {
    let ink: NSColor   // 低饱和黑白灰微融色（绝不鲜艳、不刺眼）
    let edge: NSColor  // 极轻微的 1.5px 对比边（只用于微微提清轮廓，不发光不结块）
    let cut: NSColor   // 眼鼻镂空色
}

// MARK: - 低调黑白微对比壁纸采样器（回到干净透明底，只对元素略微提高对比度）
class WallpaperSampler {
    private var blurPixels: [UInt8] = []
    private let sampleW = 160
    private let sampleH = 100
    private var loaded = false

    func reload(for screen: NSScreen?) {
        loaded = false
        blurPixels.removeAll()

        guard let targetScreen = screen ?? NSScreen.main,
              let url = NSWorkspace.shared.desktopImageURL(for: targetScreen) else {
            return
        }

        var cgImg: CGImage?
        if let nsImg = NSImage(contentsOf: url) {
            var rect = NSRect(origin: .zero, size: nsImg.size)
            cgImg = nsImg.cgImage(forProposedRect: &rect, context: nil, hints: nil)
        }
        let ciInput: CIImage? = cgImg.map { CIImage(cgImage: $0) } ?? CIImage(contentsOf: url)
        guard let input = ciInput, input.extent.width > 0, input.extent.height > 0 else { return }

        let extent = input.extent
        let sx = CGFloat(sampleW) / extent.width
        let sy = CGFloat(sampleH) / extent.height
        let blurred = input
            .transformed(by: CGAffineTransform(translationX: -extent.origin.x, y: -extent.origin.y))
            .transformed(by: CGAffineTransform(scaleX: sx, y: sy))
            .clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 6.0])
            .cropped(to: CGRect(x: 0, y: 0, width: sampleW, height: sampleH))

        let ctx = CIContext(options: [.useSoftwareRenderer: false])
        var buf = [UInt8](repeating: 0, count: sampleW * sampleH * 4)
        ctx.render(
            blurred,
            toBitmap: &buf,
            rowBytes: sampleW * 4,
            bounds: CGRect(x: 0, y: 0, width: sampleW, height: sampleH),
            format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB()
        )
        self.blurPixels = buf
        self.loaded = true
    }

    func colors(atScreenPoint pt: NSPoint, in screen: NSScreen?, contrast: CGFloat, mode: ContrastMode) -> CamoColors {
        // contrast 范围 0.15 ~ 0.65，默认 0.36（低调但刚好能看清）
        let c = max(0.15, min(0.65, contrast))

        if mode == .lightWallpaper {
            let ink = NSColor(calibratedWhite: 0.18, alpha: 0.26 + c * 0.65)
            let edge = NSColor(calibratedWhite: 1.0, alpha: 0.22)
            let cut = NSColor(calibratedWhite: 0.92, alpha: 0.55)
            return CamoColors(ink: ink, edge: edge, cut: cut)
        }
        if mode == .darkWallpaper || !loaded {
            // 中灰偏浅的哑光雾灰（绝不是刺眼亮白），微微高于深色壁纸亮度
            let ink = NSColor(calibratedWhite: 0.72, alpha: 0.28 + c * 0.68)
            let edge = NSColor(calibratedWhite: 0.0, alpha: 0.30)
            let cut = NSColor(calibratedWhite: 0.12, alpha: 0.65)
            return CamoColors(ink: ink, edge: edge, cut: cut)
        }

        // 真实壁纸采样：去饱和 82% 回归低调黑白灰，只保留 18% 壁纸色温，再按背景深浅温和拉开对比度
        let frame = (screen ?? NSScreen.main)?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let nx = max(0.0, min(0.999, (pt.x - frame.minX) / max(1, frame.width)))
        let ny = max(0.0, min(0.999, (pt.y - frame.minY) / max(1, frame.height)))
        let ix = Int(nx * CGFloat(sampleW))
        let iy = max(0, min(sampleH - 1, Int((1.0 - ny) * CGFloat(sampleH))))
        let idx = (iy * sampleW + ix) * 4

        let r = CGFloat(blurPixels[idx]) / 255.0
        let g = CGFloat(blurPixels[idx + 1]) / 255.0
        let b = CGFloat(blurPixels[idx + 2]) / 255.0
        let luma = 0.299 * r + 0.587 * g + 0.114 * b

        // 大幅去饱和，保持黑白极简的高级哑光灰，绝不鲜艳
        let mutedR = luma * 0.82 + r * 0.18
        let mutedG = luma * 0.82 + g * 0.18
        let mutedB = luma * 0.82 + b * 0.18

        let isDarkBg = luma < 0.52
        // 只温和拉开一点亮度差（暗壁纸拉向中浅哑光灰 0.76，亮壁纸拉向中深哑光灰 0.16）
        let target: CGFloat = isDarkBg ? 0.76 : 0.16
        let shift = min(0.75, 0.32 + c * 0.55)
        let nr = mutedR + (target - mutedR) * shift
        let ng = mutedG + (target - mutedG) * shift
        let nb = mutedB + (target - mutedB) * shift

        let alpha = min(0.74, 0.28 + c * 0.68)
        let ink = NSColor(calibratedRed: nr, green: ng, blue: nb, alpha: alpha)
        let edge = isDarkBg
            ? NSColor(calibratedWhite: 0.0, alpha: 0.26)
            : NSColor(calibratedWhite: 1.0, alpha: 0.26)
        let cut = NSColor(calibratedRed: mutedR * 0.7, green: mutedG * 0.7, blue: mutedB * 0.7, alpha: 0.72)

        return CamoColors(ink: ink, edge: edge, cut: cut)
    }
}

class FloatingWindow: NSWindow {
    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return true }
}

enum ContrastMode: Int {
    case auto = 0           // 自动低饱和融色
    case darkWallpaper = 1  // 深色壁纸哑光灰
    case lightWallpaper = 2 // 浅色壁纸淡炭灰
}

struct Obstacle {
    var x: CGFloat
    var width: CGFloat
    var height: CGFloat
    var isFiles: Bool
}

struct GroundDot {
    var x: CGFloat
    var yOffset: CGFloat
    var width: CGFloat
}

// MARK: - 跑酷主视图（100% 纯净透明底，无底雾框，仅对图标/障碍物/地面微提对比度）
class RunnerView: NSView {
    weak var controller: GameController?
    override var isFlipped: Bool { return true }

    var showDragBorder = false {
        didSet { needsDisplay = true }
    }

    private var rightDown = false
    private var hasDragged = false
    private var dragStartScreen = NSPoint.zero
    private var initialWindowOrigin = NSPoint.zero
    private var longPressTimer: Timer?

    override func mouseDown(with event: NSEvent) {
        window?.makeKeyAndOrderFront(nil)
        controller?.jump()
    }

    override func rightMouseDown(with event: NSEvent) {
        guard let win = window else { return }
        win.makeKeyAndOrderFront(nil)
        rightDown = true
        hasDragged = false
        dragStartScreen = NSEvent.mouseLocation
        initialWindowOrigin = win.frame.origin
        showDragBorder = true

        longPressTimer?.invalidate()
        longPressTimer = Timer.scheduledTimer(withTimeInterval: 0.42, repeats: false) { [weak self] _ in
            guard let self = self, self.rightDown, !self.hasDragged else { return }
            self.controller?.showWidthPanel()
        }
    }

    override func rightMouseDragged(with event: NSEvent) {
        guard rightDown, let win = window else { return }
        let current = NSEvent.mouseLocation
        let dx = current.x - dragStartScreen.x
        let dy = current.y - dragStartScreen.y
        if hypot(dx, dy) > 4 {
            hasDragged = true
            longPressTimer?.invalidate()
            controller?.hideWidthPanel()

            var newOrigin = NSPoint(x: initialWindowOrigin.x + dx, y: initialWindowOrigin.y + dy)
            if let screenFrame = win.screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
                newOrigin.x = max(screenFrame.minX, min(screenFrame.maxX - win.frame.width, newOrigin.x))
                newOrigin.y = max(screenFrame.minY, min(screenFrame.maxY - win.frame.height, newOrigin.y))
            }
            win.setFrameOrigin(newOrigin)
            needsDisplay = true
        }
    }

    override func rightMouseUp(with event: NSEvent) {
        rightDown = false
        longPressTimer?.invalidate()
        showDragBorder = false
    }

    private func screenPoint(forLocalX lx: CGFloat, localY ly: CGFloat) -> NSPoint {
        guard let win = window else { return NSPoint(x: lx, y: ly) }
        return NSPoint(
            x: win.frame.origin.x + lx,
            y: win.frame.origin.y + (bounds.height - ly)
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctrl = controller else { return }
        NSColor.clear.setFill()
        dirtyRect.fill()

        let winScreen = window?.screen ?? NSScreen.main
        let centerCol = ctrl.sampler.colors(
            atScreenPoint: screenPoint(forLocalX: bounds.width * 0.5, localY: ctrl.groundY),
            in: winScreen,
            contrast: ctrl.contrast,
            mode: ctrl.contrastMode
        )

        if showDragBorder {
            let borderPath = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 5, yRadius: 5)
            borderPath.setLineDash([4, 3], count: 2, phase: 0)
            borderPath.lineWidth = 1.0
            centerCol.ink.withAlphaComponent(0.38).setStroke()
            borderPath.stroke()
        }

        let groundY = ctrl.groundY

        // 1. 地面细线：微微提升对比度，分段随背景融色
        let segments = 8
        let segW = bounds.width / CGFloat(segments)
        for s in 0..<segments {
            let sx = CGFloat(s) * segW
            let sc = ctrl.sampler.colors(
                atScreenPoint: screenPoint(forLocalX: sx + segW * 0.5, localY: groundY),
                in: winScreen,
                contrast: ctrl.contrast,
                mode: ctrl.contrastMode
            )
            drawSubtleEdge(edge: sc.edge, radius: 1.2) {
                sc.ink.withAlphaComponent(sc.ink.alphaComponent * 0.78).setStroke()
                let line = NSBezierPath()
                line.move(to: NSPoint(x: sx, y: groundY))
                line.line(to: NSPoint(x: sx + segW + 0.5, y: groundY))
                line.lineWidth = 1.2
                line.stroke()
            }
        }

        // 地面滚动微点
        centerCol.ink.withAlphaComponent(centerCol.ink.alphaComponent * 0.45).setFill()
        for d in ctrl.dots {
            NSRect(x: d.x, y: groundY + d.yOffset, width: d.width, height: 1.3).fill()
        }

        // 2. 障碍物：极轻 1.5px 微对比边缘 + 低饱和哑光色
        for ob in ctrl.obstacles {
            let oy = groundY - ob.height
            let oc = ctrl.sampler.colors(
                atScreenPoint: screenPoint(forLocalX: ob.x + ob.width * 0.5, localY: oy + ob.height * 0.5),
                in: winScreen,
                contrast: ctrl.contrast,
                mode: ctrl.contrastMode
            )
            drawSubtleEdge(edge: oc.edge, radius: 1.5) {
                oc.ink.setFill()
                if ob.isFiles {
                    NSRect(x: ob.x, y: oy, width: ob.width, height: ob.height).fill()
                    oc.cut.setFill()
                    NSRect(x: ob.x + 2, y: oy + 4, width: ob.width - 4, height: 2).fill()
                    if ob.height > 16 {
                        NSRect(x: ob.x + 2, y: oy + 9, width: ob.width - 6, height: 2).fill()
                    }
                } else {
                    NSRect(x: ob.x + 4, y: oy, width: 5, height: ob.height).fill()
                    NSRect(x: ob.x, y: oy + 5, width: 4, height: 3).fill()
                    NSRect(x: ob.x, y: oy + 2, width: 2, height: 5).fill()
                    NSRect(x: ob.x + 9, y: oy + 8, width: 4, height: 3).fill()
                    NSRect(x: ob.x + 11, y: oy + 5, width: 2, height: 5).fill()
                }
            }
        }

        // 3. 像素「马身牛头（牛马）」：极轻微对比轮廓，低调清晰不鲜艳
        let px = ctrl.playerX
        let py = ctrl.playerY
        let pc = ctrl.sampler.colors(
            atScreenPoint: screenPoint(forLocalX: px + 22, localY: py + 18),
            in: winScreen,
            contrast: ctrl.contrast,
            mode: ctrl.contrastMode
        )
        let frames = ctrl.useFrame2 ? niumaFrame2 : niumaFrame1
        drawSubtleEdge(edge: pc.edge, radius: 1.5) {
            pc.ink.setFill()
            for r in frames where !r.isCutout {
                NSRect(x: px + r.x, y: py + r.y, width: r.w, height: r.h).fill()
            }
            pc.cut.setFill()
            for r in frames where r.isCutout {
                NSRect(x: px + r.x, y: py + r.y, width: r.w, height: r.h).fill()
            }
        }

        // 4. 碰撞结束低调提示
        if ctrl.isGameOver {
            let msg = "按空格重开 · 点 Sinko Online 重开" as NSString
            let shadow = NSShadow()
            shadow.shadowColor = centerCol.edge
            shadow.shadowBlurRadius = 1.4
            shadow.shadowOffset = NSSize.zero
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular),
                .foregroundColor: centerCol.ink,
                .shadow: shadow
            ]
            let size = msg.size(withAttributes: attrs)
            msg.draw(at: NSPoint(x: (bounds.width - size.width) / 2, y: 24), withAttributes: attrs)
        }
    }

    private func drawSubtleEdge(edge: NSColor, radius: CGFloat, block: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = edge
        shadow.shadowBlurRadius = radius
        shadow.shadowOffset = NSSize.zero
        shadow.set()
        block()
        NSGraphicsContext.restoreGraphicsState()
    }
}

// MARK: - 屏幕右下角极其低调的 （N） 系统角标计分视图
class ScoreBadgeView: NSView {
    weak var controller: GameController?
    override var isFlipped: Bool { return true }

    override func mouseDown(with event: NSEvent) {
        controller?.toggleFold()
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctrl = controller else { return }
        NSColor.clear.setFill()
        dirtyRect.fill()

        let winScreen = window?.screen ?? NSScreen.main
        let pt = window?.frame.origin ?? NSPoint(x: 1400, y: 12)
        let sc = ctrl.sampler.colors(
            atScreenPoint: NSPoint(x: pt.x + bounds.width * 0.5, y: pt.y + bounds.height * 0.5),
            in: winScreen,
            contrast: ctrl.contrast,
            mode: ctrl.contrastMode
        )

        let text = "（\(ctrl.score)）" as NSString
        let shadow = NSShadow()
        shadow.shadowColor = sc.edge
        shadow.shadowBlurRadius = 1.0
        shadow.shadowOffset = NSSize.zero

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: sc.ink,
            .shadow: shadow
        ]
        let size = text.size(withAttributes: attrs)
        let x = bounds.width - size.width - 4
        let y = (bounds.height - size.height) / 2
        text.draw(at: NSPoint(x: x, y: y), withAttributes: attrs)
    }
}

// MARK: - 核心游戏控制器
class GameController: NSObject {
    let widgetHeight: CGFloat = 104
    let groundY: CGFloat = 88
    let playerX: CGFloat = 26
    let playerHeight: CGFloat = 36
    var playerBaseY: CGFloat { return groundY - playerHeight }

    var widgetWidth: CGFloat = 360
    var contrast: CGFloat = 0.36 // 默认低调清晰对比度
    var contrastMode: ContrastMode = .auto
    let sampler = WallpaperSampler()

    var isRunning = true
    var isFolded = false
    var isGameOver = false
    var score = 0
    private var scoreTick = 0
    private var speed: CGFloat = 2.8
    private var animTick = 0
    private var spawnTick = 45
    var playerY: CGFloat = 52
    private var velocityY: CGFloat = 0
    private var jumpsLeft = 2
    var useFrame2 = false
    var obstacles: [Obstacle] = []
    var dots: [GroundDot] = []

    var gameWindow: FloatingWindow!
    var runnerView: RunnerView!
    var scoreWindow: FloatingWindow!
    var scoreView: ScoreBadgeView!
    var widthPanel: FloatingWindow?
    private var widthValueLabel: NSTextField?
    private var widthSlider: NSSlider?
    private var contrastValueLabel: NSTextField?
    private var contrastSlider: NSSlider?
    private var modeButton: NSButton?
    private var loopTimer: Timer?
    private var keyMonitor: Any?

    func start() {
        sampler.reload(for: NSScreen.main)
        initDots()
        setupWindows()
        setupKeyboardMonitor()
        setupDistributedRestartListener()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.sampler.reload(for: self?.gameWindow.screen ?? NSScreen.main)
            self?.runnerView.needsDisplay = true
            self?.scoreView.needsDisplay = true
        }

        loopTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.current.add(loopTimer!, forMode: .common)
    }

    private func initDots() {
        dots = (0..<16).map { _ in
            GroundDot(
                x: CGFloat.random(in: 0...widgetWidth),
                yOffset: CGFloat.random(in: 3...9),
                width: CGFloat.random(in: 1.5...4.0)
            )
        }
    }

    private func setupWindows() {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        let initX = screenFrame.maxX - widgetWidth - 20
        let initY = screenFrame.minY + 34
        let gameRect = NSRect(x: initX, y: initY, width: widgetWidth, height: widgetHeight)

        gameWindow = FloatingWindow(
            contentRect: gameRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        gameWindow.isOpaque = false
        gameWindow.backgroundColor = .clear
        gameWindow.hasShadow = false
        gameWindow.level = .floating
        gameWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        runnerView = RunnerView(frame: NSRect(origin: .zero, size: gameRect.size))
        runnerView.controller = self
        runnerView.autoresizingMask = [.width, .height]
        gameWindow.contentView = runnerView

        let badgeW: CGFloat = 92
        let badgeH: CGFloat = 24
        let badgeRect = NSRect(
            x: screenFrame.maxX - badgeW - 6,
            y: screenFrame.minY + 4,
            width: badgeW,
            height: badgeH
        )
        scoreWindow = FloatingWindow(
            contentRect: badgeRect,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        scoreWindow.isOpaque = false
        scoreWindow.backgroundColor = .clear
        scoreWindow.hasShadow = false
        scoreWindow.level = .floating
        scoreWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        scoreView = ScoreBadgeView(frame: NSRect(origin: .zero, size: badgeRect.size))
        scoreView.controller = self
        scoreWindow.contentView = scoreView

        scoreWindow.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        gameWindow.makeKeyAndOrderFront(nil)
    }

    private func setupKeyboardMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }
            switch event.keyCode {
            case 49:
                self.jump()
                return nil
            case 36, 76:
                self.toggleFold()
                return nil
            case 53:
                if self.widthPanel?.isVisible == true {
                    self.hideWidthPanel()
                } else {
                    NSApp.terminate(nil)
                }
                return nil
            default:
                return event
            }
        }
    }

    private func setupDistributedRestartListener() {
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.sinko.online.restart"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.restartGame()
        }
    }

    func restartGame() {
        sampler.reload(for: gameWindow.screen ?? NSScreen.main)
        isGameOver = false
        isFolded = false
        isRunning = true
        score = 0
        scoreTick = 0
        speed = 2.8
        spawnTick = 45
        playerY = playerBaseY
        velocityY = 0
        jumpsLeft = 2
        obstacles.removeAll()
        hideWidthPanel()
        NSApp.activate(ignoringOtherApps: true)
        gameWindow.makeKeyAndOrderFront(nil)
        scoreWindow.orderFrontRegardless()
        runnerView.needsDisplay = true
        scoreView.needsDisplay = true
    }

    func toggleFold() {
        if isGameOver {
            restartGame()
            return
        }
        isFolded.toggle()
        if isFolded {
            isRunning = false
            hideWidthPanel()
            gameWindow.orderOut(nil)
            NSApp.activate(ignoringOtherApps: true)
            scoreWindow.makeKeyAndOrderFront(nil)
        } else {
            isRunning = true
            NSApp.activate(ignoringOtherApps: true)
            gameWindow.makeKeyAndOrderFront(nil)
        }
        scoreView.needsDisplay = true
    }

    func jump() {
        if isFolded { return }
        if isGameOver {
            restartGame()
            return
        }
        if jumpsLeft > 0 {
            velocityY = (jumpsLeft == 2) ? -7.2 : -6.4
            jumpsLeft -= 1
        }
    }

    func showWidthPanel() {
        if widthPanel == nil {
            let panelRect = NSRect(x: 0, y: 0, width: 332, height: 68)
            let panel = FloatingWindow(contentRect: panelRect, styleMask: [.borderless], backing: .buffered, defer: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = .floating

            let bg = NSVisualEffectView(frame: panelRect)
            bg.material = .hudWindow
            bg.blendingMode = .behindWindow
            bg.state = .active
            bg.wantsLayer = true
            bg.layer?.cornerRadius = 9
            bg.layer?.masksToBounds = true

            // 第一行：调整宽度
            let wTitle = NSTextField(labelWithString: "宽度")
            wTitle.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            wTitle.frame = NSRect(x: 10, y: 40, width: 32, height: 18)
            bg.addSubview(wTitle)

            let wSlider = NSSlider(value: Double(widgetWidth), minValue: 220, maxValue: 640, target: self, action: #selector(onWidthSliderChanged(_:)))
            wSlider.frame = NSRect(x: 48, y: 39, width: 146, height: 20)
            bg.addSubview(wSlider)
            self.widthSlider = wSlider

            let wVal = NSTextField(labelWithString: "\(Int(widgetWidth))")
            wVal.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            wVal.frame = NSRect(x: 198, y: 41, width: 34, height: 16)
            bg.addSubview(wVal)
            self.widthValueLabel = wVal

            let quitBtn = NSButton(title: "退出", target: self, action: #selector(onQuit))
            quitBtn.bezelStyle = .rounded
            quitBtn.font = NSFont.systemFont(ofSize: 11)
            quitBtn.frame = NSRect(x: 246, y: 36, width: 52, height: 24)
            bg.addSubview(quitBtn)

            let closeBtn = NSButton(title: "✕", target: self, action: #selector(onCloseWidthPanel))
            closeBtn.isBordered = false
            closeBtn.font = NSFont.systemFont(ofSize: 12)
            closeBtn.frame = NSRect(x: 304, y: 38, width: 20, height: 22)
            bg.addSubview(closeBtn)

            // 第二行：微调对比度 + 深浅模式
            let cTitle = NSTextField(labelWithString: "对比")
            cTitle.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            cTitle.frame = NSRect(x: 10, y: 11, width: 32, height: 18)
            bg.addSubview(cTitle)

            let cSlider = NSSlider(value: Double(contrast * 100), minValue: 15, maxValue: 65, target: self, action: #selector(onContrastChanged(_:)))
            cSlider.frame = NSRect(x: 48, y: 10, width: 146, height: 20)
            bg.addSubview(cSlider)
            self.contrastSlider = cSlider

            let cVal = NSTextField(labelWithString: "\(Int(contrast * 100))%")
            cVal.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            cVal.frame = NSRect(x: 198, y: 12, width: 36, height: 16)
            bg.addSubview(cVal)
            self.contrastValueLabel = cVal

            let modeBtn = NSButton(title: modeTitle(), target: self, action: #selector(onCycleContrastMode))
            modeBtn.bezelStyle = .rounded
            modeBtn.font = NSFont.systemFont(ofSize: 11)
            modeBtn.frame = NSRect(x: 238, y: 7, width: 84, height: 24)
            bg.addSubview(modeBtn)
            self.modeButton = modeBtn

            panel.contentView = bg
            widthPanel = panel
        }

        guard let panel = widthPanel else { return }
        let gf = gameWindow.frame
        let screenFrame = gameWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let px = max(screenFrame.minX + 8, min(screenFrame.maxX - panel.frame.width - 8, gf.maxX - panel.frame.width))
        let py = min(screenFrame.maxY - panel.frame.height - 8, gf.maxY + 6)
        panel.setFrameOrigin(NSPoint(x: px, y: py))
        widthSlider?.doubleValue = Double(widgetWidth)
        widthValueLabel?.stringValue = "\(Int(widgetWidth))"
        contrastSlider?.doubleValue = Double(contrast * 100)
        contrastValueLabel?.stringValue = "\(Int(contrast * 100))%"
        panel.makeKeyAndOrderFront(nil)
    }

    func hideWidthPanel() {
        widthPanel?.orderOut(nil)
    }

    private func modeTitle() -> String {
        switch contrastMode {
        case .auto: return "自动融色"
        case .darkWallpaper: return "深底哑灰"
        case .lightWallpaper: return "浅底淡灰"
        }
    }

    @objc private func onWidthSliderChanged(_ sender: NSSlider) {
        let newW = CGFloat(round(sender.doubleValue))
        let oldFrame = gameWindow.frame
        let deltaW = newW - oldFrame.width
        var newX = oldFrame.origin.x - deltaW
        if let sf = gameWindow.screen?.visibleFrame ?? NSScreen.main?.visibleFrame {
            newX = max(sf.minX, min(sf.maxX - newW, newX))
        }
        widgetWidth = newW
        gameWindow.setFrame(NSRect(x: newX, y: oldFrame.origin.y, width: newW, height: widgetHeight), display: true)
        widthValueLabel?.stringValue = "\(Int(newW))"
        runnerView.needsDisplay = true
    }

    @objc private func onContrastChanged(_ sender: NSSlider) {
        contrast = CGFloat(sender.doubleValue / 100.0)
        contrastValueLabel?.stringValue = "\(Int(round(sender.doubleValue)))%"
        runnerView.needsDisplay = true
        scoreView.needsDisplay = true
    }

    @objc private func onCycleContrastMode() {
        let nextRaw = (contrastMode.rawValue + 1) % 3
        contrastMode = ContrastMode(rawValue: nextRaw) ?? .auto
        if contrastMode == .auto {
            sampler.reload(for: gameWindow.screen ?? NSScreen.main)
        }
        modeButton?.title = modeTitle()
        runnerView.needsDisplay = true
        scoreView.needsDisplay = true
    }

    @objc private func onCloseWidthPanel() {
        hideWidthPanel()
        gameWindow.makeKeyAndOrderFront(nil)
    }

    @objc private func onQuit() {
        NSApp.terminate(nil)
    }

    private func tick() {
        guard isRunning && !isGameOver && !isFolded else { return }

        animTick += 1
        speed = min(9.0, 2.8 + CGFloat(score) * 0.0045)

        scoreTick += 1
        if scoreTick >= 6 {
            scoreTick = 0
            score += 1
            scoreView.needsDisplay = true
        }

        playerY += velocityY
        if playerY < playerBaseY {
            velocityY += 0.43
        } else {
            playerY = playerBaseY
            velocityY = 0
            jumpsLeft = 2
        }

        if playerY < playerBaseY {
            useFrame2 = false
        } else if animTick % 7 == 0 {
            useFrame2.toggle()
        }

        for i in 0..<dots.count {
            dots[i].x -= speed
            if dots[i].x < -6 {
                dots[i].x = widgetWidth + CGFloat.random(in: 2...24)
            }
        }

        spawnTick -= 1
        if spawnTick <= 0 {
            let h = CGFloat(Int.random(in: 17...31))
            let isFiles = Bool.random()
            obstacles.append(Obstacle(x: widgetWidth + 12, width: isFiles ? 14 : 13, height: h, isFiles: isFiles))
            let minGap = max(38.0, 88.0 - speed * 5.0)
            spawnTick = Int(minGap + CGFloat.random(in: 0...46))
        }

        let px1 = playerX + 8
        let px2 = playerX + 36
        let py1 = playerY + 6
        let py2 = playerY + 33

        for i in stride(from: obstacles.count - 1, through: 0, by: -1) {
            obstacles[i].x -= speed
            let ob = obstacles[i]
            if ob.x < -24 {
                obstacles.remove(at: i)
                continue
            }
            let oy = groundY - ob.height
            if px2 > ob.x + 2 && px1 < ob.x + ob.width - 2 && py2 > oy + 3 && py1 < groundY {
                isGameOver = true
                break
            }
        }

        runnerView.needsDisplay = true
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let controller = GameController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller.start()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        controller.restartGame()
        return true
    }
}

let bundleID = Bundle.main.bundleIdentifier ?? "com.sinko.online.runner"
let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
    .filter { $0 != NSRunningApplication.current }

if !running.isEmpty {
    DistributedNotificationCenter.default().postNotificationName(
        NSNotification.Name("com.sinko.online.restart"),
        object: nil,
        userInfo: nil,
        deliverImmediately: true
    )
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
