import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'photo_backgrounds.dart';

/// A picture behind the verse of the day and on the shared image card.
///
/// Real photographs when the app has any (see `photo_backgrounds.dart` and
/// `tools/add_background.py`), otherwise pictures drawn in code (sky, sun or
/// stars, layered hills) so the app still has a background with no image files.
class VerseBackground {
  const VerseBackground(this.name, this.paint) : photo = null, credit = null;

  /// A photograph. [credit] says who made it and under which licence.
  const VerseBackground.photo(
    this.name,
    ImageProvider this.photo, {
    this.credit,
  }) : paint = _noPaint;

  final String name;
  final void Function(Canvas canvas, Size size) paint;

  /// The photograph, or null for a drawn picture.
  final ImageProvider? photo;
  final String? credit;
}

void _noPaint(Canvas canvas, Size size) {}

/// The pictures to rotate through: photographs when any are bundled, the drawn
/// ones otherwise.
final List<VerseBackground> verseBackgrounds = photoBackgrounds.isNotEmpty
    ? photoBackgrounds
    : drawnBackgrounds;

/// Which background belongs to [date]. The same date always gives the same
/// picture, on every device and offline, so the daily screen and the shared
/// image always match.
int backgroundIndexFor(DateTime date) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;
  return days % verseBackgrounds.length;
}

VerseBackground backgroundFor(DateTime date) =>
    verseBackgrounds[backgroundIndexFor(date)];

class VerseBackgroundPainter extends CustomPainter {
  const VerseBackgroundPainter(this.background);

  final VerseBackground background;

  @override
  void paint(Canvas canvas, Size size) => background.paint(canvas, size);

  @override
  bool shouldRepaint(VerseBackgroundPainter old) =>
      old.background != background;
}

void _sky(Canvas c, Size s, Color top, Color bottom) {
  c.drawRect(
    Offset.zero & s,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, bottom],
      ).createShader(Offset.zero & s),
  );
}

void _disc(Canvas c, Size s, double x, double y, double r, Color color) {
  c.drawCircle(
    Offset(s.width * x, s.height * y),
    s.shortestSide * r,
    Paint()..color = color,
  );
}

/// A hill: a smooth band from [y] (fraction of height) down to the bottom.
void _hill(Canvas c, Size s, double y, double amp, double phase, Color color) {
  final path = Path()..moveTo(0, s.height);
  for (var i = 0; i <= 40; i++) {
    final x = s.width * i / 40;
    final wave =
        math.sin(i / 40 * math.pi * 2 + phase) * amp +
        math.sin(i / 40 * math.pi * 5 + phase * 2) * amp * 0.25;
    path.lineTo(x, s.height * y + s.height * wave);
  }
  path
    ..lineTo(s.width, s.height)
    ..close();
  c.drawPath(path, Paint()..color = color);
}

void _stars(Canvas c, Size s, int seed) {
  final r = math.Random(seed);
  final p = Paint()..color = const Color(0xFFFFFFFF);
  for (var i = 0; i < 60; i++) {
    c.drawCircle(
      Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * 0.6),
      0.6 + r.nextDouble() * 1.4,
      p..color = Color.fromRGBO(255, 255, 255, 0.4 + r.nextDouble() * 0.6),
    );
  }
}

void _cloud(Canvas c, Size s, double x, double y, double w) {
  final p = Paint()..color = const Color(0xCCFFFFFF);
  final cx = s.width * x, cy = s.height * y, ww = s.width * w;
  c.drawOval(
    Rect.fromCenter(center: Offset(cx, cy), width: ww, height: ww * 0.28),
    p,
  );
  c.drawOval(
    Rect.fromCenter(
      center: Offset(cx - ww * 0.2, cy + ww * 0.05),
      width: ww * 0.6,
      height: ww * 0.22,
    ),
    p,
  );
}

void _waves(Canvas c, Size s, double top, Color color) {
  c.drawRect(
    Rect.fromLTRB(0, s.height * top, s.width, s.height),
    Paint()..color = color,
  );
  final line = Paint()
    ..color = const Color(0x66FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  for (var row = 0; row < 4; row++) {
    final y = s.height * (top + 0.05 + row * 0.07);
    final path = Path()..moveTo(0, y);
    for (var x = 0.0; x <= s.width; x += 8) {
      path.lineTo(x, y + math.sin(x / 26 + row) * 3);
    }
    c.drawPath(path, line);
  }
}

void _mountain(Canvas c, Size s, List<(double, double)> pts, Color color) {
  final path = Path()..moveTo(0, s.height);
  for (final (x, y) in pts) {
    path.lineTo(s.width * x, s.height * y);
  }
  path
    ..lineTo(s.width, s.height)
    ..close();
  c.drawPath(path, Paint()..color = color);
}

/// Eight scenes. Each is plain shapes on a gradient, kept calm and low
/// contrast so verse text on a darkened panel stays easy to read.
final List<VerseBackground> drawnBackgrounds = [
  VerseBackground('Sunrise', (c, s) {
    _sky(c, s, const Color(0xFFF6B26B), const Color(0xFFFFE3B0));
    _disc(c, s, 0.7, 0.55, 0.16, const Color(0xFFFFF3D6));
    _hill(c, s, 0.66, 0.03, 0.4, const Color(0xFF7A8C6A));
    _hill(c, s, 0.78, 0.03, 1.8, const Color(0xFF566A4B));
    _hill(c, s, 0.9, 0.02, 3.1, const Color(0xFF3A4C37));
  }),
  VerseBackground('Night sky', (c, s) {
    _sky(c, s, const Color(0xFF0F2747), const Color(0xFF35618F));
    _stars(c, s, 7);
    _disc(c, s, 0.78, 0.2, 0.07, const Color(0xFFFFF6D8));
    _mountain(c, s, const [
      (0, 0.72),
      (0.22, 0.55),
      (0.42, 0.7),
      (0.65, 0.5),
      (1, 0.7),
    ], const Color(0xFF14233D));
    _mountain(c, s, const [
      (0, 0.85),
      (0.3, 0.74),
      (0.6, 0.83),
      (1, 0.76),
    ], const Color(0xFF0B1626));
  }),
  VerseBackground('Sea', (c, s) {
    _sky(c, s, const Color(0xFF9AD0EC), const Color(0xFFE7F4FB));
    _cloud(c, s, 0.28, 0.16, 0.4);
    _cloud(c, s, 0.75, 0.3, 0.5);
    _waves(c, s, 0.62, const Color(0xFF3F86B8));
  }),
  VerseBackground('Pines', (c, s) {
    _sky(c, s, const Color(0xFFD8E8C0), const Color(0xFF9FC27A));
    _hill(c, s, 0.6, 0.04, 0.8, const Color(0xFF6F9A52));
    for (final (x, y) in const [
      (0.15, 0.68),
      (0.37, 0.62),
      (0.62, 0.66),
      (0.85, 0.6),
    ]) {
      for (var tier = 0; tier < 3; tier++) {
        final w = 0.1 - tier * 0.02;
        final top = y - 0.12 + tier * 0.07;
        final path = Path()
          ..moveTo(s.width * x, s.height * top)
          ..lineTo(s.width * (x - w), s.height * (top + 0.12))
          ..lineTo(s.width * (x + w), s.height * (top + 0.12))
          ..close();
        c.drawPath(path, Paint()..color = const Color(0xFF2F5A34));
      }
    }
    _hill(c, s, 0.88, 0.02, 2.2, const Color(0xFF3B6C3E));
  }),
  VerseBackground('Dusk', (c, s) {
    _sky(c, s, const Color(0xFF6B3E75), const Color(0xFFF08A5D));
    _disc(c, s, 0.5, 0.62, 0.18, const Color(0xFFFFD27A));
    c.drawRect(
      Rect.fromLTWH(0, s.height * 0.67, s.width, s.height * 0.33),
      Paint()..color = const Color(0xFF3A2540),
    );
  }),
  VerseBackground('Snow peaks', (c, s) {
    _sky(c, s, const Color(0xFFC9D6E6), const Color(0xFFF2F5FA));
    _mountain(c, s, const [
      (0, 0.7),
      (0.3, 0.48),
      (0.52, 0.66),
      (0.72, 0.53),
      (1, 0.72),
    ], const Color(0xFF8FA3BD));
    _hill(c, s, 0.84, 0.03, 0.2, const Color(0xFFDFE7F1));
  }),
  VerseBackground('Meadow', (c, s) {
    _sky(c, s, const Color(0xFFBFE3F5), const Color(0xFFFFF4D6));
    _disc(c, s, 0.2, 0.2, 0.09, const Color(0xFFFFE9A8));
    _cloud(c, s, 0.65, 0.22, 0.45);
    _hill(c, s, 0.62, 0.04, 0.3, const Color(0xFF9CCB7A));
    _hill(c, s, 0.76, 0.04, 2.0, const Color(0xFF6FAE5A));
    _hill(c, s, 0.9, 0.03, 4.0, const Color(0xFF4C8E44));
  }),
  VerseBackground('Evening glow', (c, s) {
    _sky(c, s, const Color(0xFF263B63), const Color(0xFFE9A98A));
    _stars(c, s, 3);
    _hill(c, s, 0.72, 0.03, 1.0, const Color(0xFF2A2B4A));
    _hill(c, s, 0.86, 0.02, 2.6, const Color(0xFF1B1C35));
  }),
];
