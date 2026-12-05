#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_PATH="$HOME/Desktop/Sinko Online.app"

mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"

cat > "$APP_PATH/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>zh_CN</string>
  <key>CFBundleExecutable</key>
  <string>SinkoOnline</string>
  <key>CFBundleIdentifier</key>
  <string>com.sinko.online.runner</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Sinko Online</string>
  <key>CFBundleDisplayName</key>
  <string>Sinko Online</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleSignature</key>
  <string>????</string>
  <key>CFBundleShortVersionString</key>
  <string>1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

printf 'APPL????' > "$APP_PATH/Contents/PkgInfo"

echo "[Sinko Online] 正在编译原生 macOS 应用..."
swiftc -O -framework Cocoa -framework CoreImage "$REPO_DIR/mac/main.swift" -o "$APP_PATH/Contents/MacOS/SinkoOnline"
chmod +x "$APP_PATH/Contents/MacOS/SinkoOnline"

echo "[Sinko Online] 正在生成图标..."
python3 - "$APP_PATH/Contents/Resources/AppIcon.icns" << 'PYEOF'
import sys, struct, zlib, math

W = H = 512
img = bytearray(W * H * 4)

def set_px(x, y, r, g, b, a):
    if 0 <= x < W and 0 <= y < H:
        i = (y * W + x) * 4
        img[i:i+4] = bytes((r, g, b, a))

pad, rad = 44, 94
x0, y0, x1, y1 = pad, pad, W - pad, H - pad
for y in range(y0, y1):
    for x in range(x0, x1):
        dx = max(x0 + rad - x, 0, x - (x1 - rad))
        dy = max(y0 + rad - y, 0, y - (y1 - rad))
        dist = math.hypot(dx, dy)
        if dist <= rad:
            if dist >= rad - 7:
                set_px(x, y, 51, 65, 85, 72)
            else:
                set_px(x, y, 255, 255, 255, 245)

def fill_rect(rx, ry, rw, rh, rgba):
    r, g, b, a = rgba
    for py in range(ry, ry + rh):
        for px in range(rx, rx + rw):
            set_px(px, py, r, g, b, a)

scale = 15
ox = (W - 21 * scale) // 2 + 4
oy = (H - 15 * scale) // 2 + 6
slate = (51, 65, 85, 255)
white = (255, 255, 255, 255)
for gx, gy, gw, gh in [
    (12,0,1,2), (13,1,1,1), (18,0,1,2), (17,1,1,1),
    (13,2,5,4), (18,3,2,3), (11,4,3,3), (4,6,9,4),
    (2,6,2,1), (1,7,2,2), (0,9,2,2), (4,10,2,4), (11,10,2,4),
]:
    fill_rect(ox + gx * scale, oy + gy * scale, gw * scale, gh * scale, slate)
fill_rect(ox + 16 * scale, oy + 3 * scale, scale, scale, white)

def encode_png(w, h, rgba):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y*w*4:(y+1)*w*4])
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")

def ds2(src, w, h):
    nw, nh = w // 2, h // 2
    out = bytearray(nw * nh * 4)
    for y in range(nh):
        for x in range(nw):
            r = g = b = a = 0
            for dy in (0, 1):
                for dx in (0, 1):
                    i = ((y*2+dy)*w + (x*2+dx)) * 4
                    r += src[i]; g += src[i+1]; b += src[i+2]; a += src[i+3]
            oi = (y * nw + x) * 4
            out[oi:oi+4] = bytes((r>>2, g>>2, b>>2, a>>2))
    return out, nw, nh

p512 = encode_png(512, 512, img)
i256, _, _ = ds2(img, 512, 512); p256 = encode_png(256, 256, i256)
i128, _, _ = ds2(i256, 256, 256); p128 = encode_png(128, 128, i128)
ic = lambda t, d: t + struct.pack(">I", len(d) + 8) + d
body = ic(b"ic09", p512) + ic(b"ic08", p256) + ic(b"ic07", p128)
with open(sys.argv[1], "wb") as f:
    f.write(b"icns" + struct.pack(">I", len(body) + 8) + body)
PYEOF

xattr -cr "$APP_PATH" || true
codesign --force --deep --sign - "$APP_PATH"
echo "[Sinko Online] 安装完成: $APP_PATH"
open "$APP_PATH"
