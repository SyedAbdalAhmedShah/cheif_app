// ignore_for_file: avoid_print
import 'dart:io';
import 'package:image/image.dart' as img;

const int kSize = 1024;

void main() async {
  final canvas = img.Image(width: kSize, height: kSize);

  // ── Background: dark radial gradient (near-black centre → deep dark) ──────
  _drawRadialGradient(
    canvas,
    cx: 512, cy: 512, r: 800,
    inner: _hex('#0D0D0D'),
    outer: _hex('#050505'),
  );

  // ── Amber glow ellipse (soft, behind bars) ─────────────────────────────────
  _drawEllipseGlow(
    canvas,
    cx: 215, cy: 360,
    rx: 220, ry: 280,
    color: _hex('#FFD04020'),
    passes: 6,
  );

  // ── Left vertical accent bar ───────────────────────────────────────────────
  // x=168, y=116, w=70, h=774
  _drawVerticalBar(
    canvas,
    x: 168, y: 116, w: 70, h: 774,
    gradientStops: [
      _Stop(0.0, _hex('#FFD040')),
      _Stop(0.38, _hex('#F0A500')),
      _Stop(0.72, _hex('#C07800')),
      _Stop(1.0, _hex('#7A4A00')),
    ],
    highlightX: 178, highlightW: 10,
    shadowX: 224, shadowW: 14,
  );

  // ── 5 priority bars (horizontal, decreasing width, top→bottom) ────────────
  // startX = 283, gaps of 24px between bars (each bar height = 90px)
  const barStartX = 283;
  const barStartY = 116;
  const barH = 90;
  const barGap = 46;

  final bars = [
    _BarSpec(w: 630, g: [_Stop(0.0, _hex('#FFD040')), _Stop(1.0, _hex('#CC8800'))]),
    _BarSpec(w: 464, g: [_Stop(0.0, _hex('#FFB800')), _Stop(1.0, _hex('#B87A00'))]),
    _BarSpec(w: 528, g: [_Stop(0.0, _hex('#FFC020')), _Stop(1.0, _hex('#C08200'))]),
    _BarSpec(w: 361, g: [_Stop(0.0, _hex('#FF9E00')), _Stop(1.0, _hex('#AA6A00'))]),
    _BarSpec(w: 258, g: [_Stop(0.0, _hex('#FF8800')), _Stop(1.0, _hex('#994400'))]),
  ];

  for (int i = 0; i < bars.length; i++) {
    final bar = bars[i];
    final y = barStartY + i * (barH + barGap);
    _drawHorizontalBar(
      canvas,
      x: barStartX, y: y, w: bar.w, h: barH,
      gradientStops: bar.g,
    );
  }

  // ── Right-edge reflection strip ────────────────────────────────────────────
  _drawReflection(canvas);

  // ── Outer border (amber 10% opacity) ──────────────────────────────────────
  _drawBorder(canvas, color: _hex('#FFD04019'), thickness: 6);

  // ── Glass shine overlay (top-left radial) ─────────────────────────────────
  _drawShine(canvas);

  // ── Save to file ──────────────────────────────────────────────────────────
  const outPath = 'assets/icon/app_icon.png';
  await File(outPath).writeAsBytes(img.encodePng(canvas));
  print('Prio icon generated successfully across all iOS sizes.');
  print('Saved to: $outPath');
}

// ─────────────────────────────────────────────────────────────────────────────
// Drawing helpers
// ─────────────────────────────────────────────────────────────────────────────

img.ColorRgba8 _hex(String hex) {
  final h = hex.replaceFirst('#', '');
  int r, g, b, a;
  if (h.length == 6) {
    r = int.parse(h.substring(0, 2), radix: 16);
    g = int.parse(h.substring(2, 4), radix: 16);
    b = int.parse(h.substring(4, 6), radix: 16);
    a = 255;
  } else if (h.length == 8) {
    r = int.parse(h.substring(0, 2), radix: 16);
    g = int.parse(h.substring(2, 4), radix: 16);
    b = int.parse(h.substring(4, 6), radix: 16);
    a = int.parse(h.substring(6, 8), radix: 16);
  } else {
    throw ArgumentError('Invalid hex color: $hex');
  }
  return img.ColorRgba8(r, g, b, a);
}

img.ColorRgba8 _lerpColor(img.ColorRgba8 a, img.ColorRgba8 b, double t) {
  return img.ColorRgba8(
    (a.r + (b.r - a.r) * t).round().clamp(0, 255),
    (a.g + (b.g - a.g) * t).round().clamp(0, 255),
    (a.b + (b.b - a.b) * t).round().clamp(0, 255),
    (a.a + (b.a - a.a) * t).round().clamp(0, 255),
  );
}

img.ColorRgba8 _sampleStops(List<_Stop> stops, double t) {
  if (t <= stops.first.pos) return stops.first.color;
  if (t >= stops.last.pos) return stops.last.color;
  for (int i = 0; i < stops.length - 1; i++) {
    final s0 = stops[i], s1 = stops[i + 1];
    if (t >= s0.pos && t <= s1.pos) {
      final local = (t - s0.pos) / (s1.pos - s0.pos);
      return _lerpColor(s0.color, s1.color, local);
    }
  }
  return stops.last.color;
}

void _blendPixel(img.Image canvas, int px, int py, img.ColorRgba8 src) {
  if (px < 0 || py < 0 || px >= canvas.width || py >= canvas.height) return;
  final srcA = src.a / 255.0;
  if (srcA <= 0.0) return;
  if (srcA >= 1.0) {
    canvas.setPixelRgba(px, py, src.r, src.g, src.b, 255);
    return;
  }
  final dst = canvas.getPixel(px, py);
  final dstA = 1.0 - srcA;
  canvas.setPixelRgba(
    px, py,
    (src.r * srcA + dst.r * dstA).round().clamp(0, 255),
    (src.g * srcA + dst.g * dstA).round().clamp(0, 255),
    (src.b * srcA + dst.b * dstA).round().clamp(0, 255),
    255,
  );
}

void _drawRadialGradient(
  img.Image canvas, {
  required int cx,
  required int cy,
  required int r,
  required img.ColorRgba8 inner,
  required img.ColorRgba8 outer,
}) {
  for (int y = 0; y < canvas.height; y++) {
    for (int x = 0; x < canvas.width; x++) {
      final dist = ((x - cx) * (x - cx) + (y - cy) * (y - cy));
      final t = (dist / (r * r)).clamp(0.0, 1.0);
      final c = _lerpColor(inner, outer, t);
      canvas.setPixelRgba(x, y, c.r, c.g, c.b, 255);
    }
  }
}

void _drawEllipseGlow(
  img.Image canvas, {
  required int cx,
  required int cy,
  required int rx,
  required int ry,
  required img.ColorRgba8 color,
  int passes = 4,
}) {
  for (int pass = 0; pass < passes; pass++) {
    final expandX = rx + pass * 40;
    final expandY = ry + pass * 50;
    final alpha = (color.a / passes).round();
    final glow = img.ColorRgba8(color.r.toInt(), color.g.toInt(), color.b.toInt(), alpha);
    final x0 = (cx - expandX).clamp(0, canvas.width - 1);
    final x1 = (cx + expandX).clamp(0, canvas.width - 1);
    final y0 = (cy - expandY).clamp(0, canvas.height - 1);
    final y1 = (cy + expandY).clamp(0, canvas.height - 1);
    for (int py = y0; py <= y1; py++) {
      for (int px = x0; px <= x1; px++) {
        final dx = (px - cx) / expandX;
        final dy = (py - cy) / expandY;
        if (dx * dx + dy * dy <= 1.0) {
          _blendPixel(canvas, px, py, glow);
        }
      }
    }
  }
}

void _drawVerticalBar(
  img.Image canvas, {
  required int x,
  required int y,
  required int w,
  required int h,
  required List<_Stop> gradientStops,
  int? highlightX,
  int? highlightW,
  int? shadowX,
  int? shadowW,
}) {
  for (int py = y; py < y + h; py++) {
    final t = (py - y) / h;
    final barColor = _sampleStops(gradientStops, t);
    for (int px = x; px < x + w; px++) {
      _blendPixel(canvas, px, py, img.ColorRgba8(barColor.r.toInt(), barColor.g.toInt(), barColor.b.toInt(), 255));
    }
  }
  // Highlight strip (left-inner edge, lighter)
  if (highlightX != null && highlightW != null) {
    for (int py = y; py < y + h; py++) {
      for (int px = highlightX; px < highlightX + highlightW && px < x + w; px++) {
        _blendPixel(canvas, px, py, img.ColorRgba8(255, 255, 200, 60));
      }
    }
  }
  // Shadow strip (right-inner edge, darker)
  if (shadowX != null && shadowW != null) {
    for (int py = y; py < y + h; py++) {
      for (int px = shadowX; px < shadowX + shadowW && px < x + w; px++) {
        _blendPixel(canvas, px, py, img.ColorRgba8(0, 0, 0, 80));
      }
    }
  }
}

void _drawHorizontalBar(
  img.Image canvas, {
  required int x,
  required int y,
  required int w,
  required int h,
  required List<_Stop> gradientStops,
}) {
  const radius = 8;
  for (int py = y; py < y + h; py++) {
    for (int px = x; px < x + w; px++) {
      // Rounded corners
      final inCorner = _inRoundedRect(px, py, x, y, w, h, radius);
      if (!inCorner) continue;

      final t = (px - x) / w;
      final c = _sampleStops(gradientStops, t);

      // Subtle top-highlight
      final edgeFade = (py - y) / h;
      final highlight = (edgeFade < 0.15) ? (1.0 - edgeFade / 0.15) * 40 : 0.0;
      final r = (c.r + highlight).round().clamp(0, 255);
      final g = (c.g + highlight).round().clamp(0, 255);
      final b = (c.b + highlight).round().clamp(0, 255);

      _blendPixel(canvas, px, py, img.ColorRgba8(r, g, b, 255));
    }
  }
}

bool _inRoundedRect(int px, int py, int x, int y, int w, int h, int r) {
  if (px < x || py < y || px >= x + w || py >= y + h) return false;
  // Top-left corner
  if (px < x + r && py < y + r) {
    final dx = px - (x + r), dy = py - (y + r);
    return dx * dx + dy * dy <= r * r;
  }
  // Top-right corner
  if (px >= x + w - r && py < y + r) {
    final dx = px - (x + w - r), dy = py - (y + r);
    return dx * dx + dy * dy <= r * r;
  }
  // Bottom-left corner
  if (px < x + r && py >= y + h - r) {
    final dx = px - (x + r), dy = py - (y + h - r);
    return dx * dx + dy * dy <= r * r;
  }
  // Bottom-right corner
  if (px >= x + w - r && py >= y + h - r) {
    final dx = px - (x + w - r), dy = py - (y + h - r);
    return dx * dx + dy * dy <= r * r;
  }
  return true;
}

void _drawReflection(img.Image canvas) {
  const stripX = 900;
  const stripW = 30;
  for (int py = 0; py < canvas.height; py++) {
    final t = py / canvas.height;
    final alpha = (t < 0.5 ? t * 2 : (1.0 - t) * 2) * 30;
    for (int px = stripX; px < stripX + stripW; px++) {
      _blendPixel(canvas, px, py, img.ColorRgba8(255, 220, 100, alpha.round()));
    }
  }
}

void _drawBorder(img.Image canvas, {required img.ColorRgba8 color, int thickness = 4}) {
  for (int t = 0; t < thickness; t++) {
    for (int x = t; x < canvas.width - t; x++) {
      _blendPixel(canvas, x, t, color);
      _blendPixel(canvas, x, canvas.height - 1 - t, color);
    }
    for (int y = t; y < canvas.height - t; y++) {
      _blendPixel(canvas, t, y, color);
      _blendPixel(canvas, canvas.width - 1 - t, y, color);
    }
  }
}

void _drawShine(img.Image canvas) {
  const cx = 180, cy = 160;
  const r = 380;
  for (int py = 0; py < (cy + r).clamp(0, canvas.height).toInt(); py++) {
    for (int px = 0; px < (cx + r).clamp(0, canvas.width).toInt(); px++) {
      final dx = px - cx, dy = py - cy;
      final dist2 = (dx * dx + dy * dy).toDouble();
      if (dist2 > r * r) continue;
      final alpha = ((1.0 - dist2 / (r * r)) * 18).round().clamp(0, 255);
      _blendPixel(canvas, px, py, img.ColorRgba8(255, 255, 255, alpha));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data classes
// ─────────────────────────────────────────────────────────────────────────────

class _Stop {
  const _Stop(this.pos, this.color);
  final double pos;
  final img.ColorRgba8 color;
}

class _BarSpec {
  const _BarSpec({required this.w, required this.g});
  final int w;
  final List<_Stop> g;
}
