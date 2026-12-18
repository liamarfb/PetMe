import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Sapaan yang terus "diketik": huruf muncul satu-satu, diam sebentar,
/// dihapus mundur, lalu diketik lagi. Bagian [highlight] (misalnya nama)
/// diberi warna aksen, dan ada kursor yang berkedip.
class TypewriterText extends StatefulWidget {
  const TypewriterText({
    super.key,
    required this.prefix,
    required this.highlight,
    required this.style,
    required this.highlightColor,
    this.typeSpeed = const Duration(milliseconds: 85),
    this.deleteSpeed = const Duration(milliseconds: 45),
    this.hold = const Duration(milliseconds: 2600),
  });

  /// Bagian biasa, contoh "Halo, ".
  final String prefix;

  /// Bagian berwarna, contoh nama pengguna.
  final String highlight;
  final TextStyle style;
  final Color highlightColor;
  final Duration typeSpeed;
  final Duration deleteSpeed;
  final Duration hold;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> with SingleTickerProviderStateMixin {
  late final _cursor = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 530),
  );
  Timer? _timer;
  int _count = 0;
  bool _deleting = false;
  bool _started = false;

  List<String> get _chars => (widget.prefix + widget.highlight).characters.toList();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _count = _chars.length;
      return;
    }
    _cursor.repeat(reverse: true);
    _schedule(const Duration(milliseconds: 300));
  }

  @override
  void didUpdateWidget(covariant TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prefix + oldWidget.highlight != widget.prefix + widget.highlight) {
      // Nama berubah (misalnya Guest -> login): mulai ketik dari awal.
      _count = 0;
      _deleting = false;
      if (!reduceMotion(context)) _schedule(const Duration(milliseconds: 200));
    }
  }

  void _schedule(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, _step);
  }

  void _step() {
    if (!mounted) return;
    final total = _chars.length;
    setState(() {
      if (!_deleting) {
        _count++;
      } else {
        _count--;
      }
    });
    if (!_deleting && _count >= total) {
      _deleting = true;
      _schedule(widget.hold); // selesai mengetik: diam dulu
    } else if (_deleting && _count <= 0) {
      _deleting = false;
      _schedule(const Duration(milliseconds: 500)); // jeda sebelum mengetik lagi
    } else {
      // Kecepatan sedikit acak supaya terasa seperti orang mengetik.
      final base = _deleting ? widget.deleteSpeed : widget.typeSpeed;
      final jitter = _deleting ? 0 : (_count * 37 % 50);
      _schedule(base + Duration(milliseconds: jitter));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cursor.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chars = _chars;
    final shown = _count.clamp(0, chars.length);
    final prefixLength = widget.prefix.characters.length;
    final visiblePrefix = chars.take(shown < prefixLength ? shown : prefixLength).join();
    final visibleHighlight = shown > prefixLength ? chars.sublist(prefixLength, shown).join() : '';
    final fontSize = widget.style.fontSize ?? 14;

    return Semantics(
      label: widget.prefix + widget.highlight,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox(
          height: fontSize * 1.5,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  style: widget.style,
                  children: [
                    TextSpan(text: visiblePrefix),
                    TextSpan(
                      text: visibleHighlight,
                      style: TextStyle(color: widget.highlightColor, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              FadeTransition(
                opacity: _cursor,
                child: Container(
                  width: 2.5,
                  height: fontSize * 1.2,
                  margin: const EdgeInsets.only(left: 2),
                  decoration: BoxDecoration(
                    color: widget.highlightColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Judul yang terus hidup: huruf muncul satu per satu ("jreng"), diam,
/// lalu menghilang, lalu muncul lagi. Bagian [highlight] diberi warna aksen.
///
/// Supaya tidak lag: huruf-huruf disusun SEKALI saja. Tiap frame yang berubah
/// cuma transparansi & posisi lewat FadeTransition/SlideTransition (tanpa
/// membangun ulang widget atau menghitung ulang tata letak teks).
class LetterReveal extends StatefulWidget {
  const LetterReveal({
    super.key,
    required this.text,
    required this.style,
    this.highlight,
    this.highlightColor,
    this.delay = const Duration(milliseconds: 150),
    this.hold = const Duration(milliseconds: 3400),
  });

  final String text;
  final TextStyle? style;
  final String? highlight;
  final Color? highlightColor;
  final Duration delay;
  final Duration hold;

  @override
  State<LetterReveal> createState() => _LetterRevealState();
}

class _LetterRevealState extends State<LetterReveal> with SingleTickerProviderStateMixin {
  static const _stagger = 24.0; // ms antar huruf
  static const _letterTime = 420.0; // ms tiap huruf muncul
  static const _outTime = 320.0; // ms tiap huruf hilang
  static const _outStagger = 8.0;
  static const _gap = 350.0; // ms kosong sebelum muncul lagi

  late final _chars = widget.text.characters.toList();
  late final double _inTime = _letterTime + _chars.length * _stagger;
  late final double _total =
      _inTime + widget.hold.inMilliseconds + _outTime + _chars.length * _outStagger + _gap;
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _total.round()),
  );
  late final Set<int> _highlighted = _findHighlight();
  bool _started = false;

  Set<int> _findHighlight() {
    final h = widget.highlight;
    if (h == null || h.isEmpty) return const {};
    final start = widget.text.indexOf(h);
    if (start < 0) return const {};
    final startChar = widget.text.substring(0, start).characters.length;
    return {for (var i = startChar; i < startChar + h.characters.length; i++) i};
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _controller.value = _inTime / _total; // tampil penuh, diam
      return;
    }
    _controller.value = _inTime / _total; // sebelum mulai: tampil penuh
    Future<void>.delayed(widget.delay, () {
      if (mounted) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style ?? DefaultTextStyle.of(context).style;
    final accent = widget.highlightColor ?? base.color;
    final holdEnd = _inTime + widget.hold.inMilliseconds;

    // Pecah per baris, tiap huruf jadi widget sendiri yang dianimasikan.
    final lines = <List<Widget>>[[]];
    for (var i = 0; i < _chars.length; i++) {
      final char = _chars[i];
      if (char == '\n') {
        lines.add([]);
        continue;
      }
      final style = _highlighted.contains(i) ? base.copyWith(color: accent) : base;
      final letter = Text(char, style: style);
      if (char == ' ') {
        lines.last.add(letter);
        continue;
      }
      final inStart = i * _stagger / _total;
      final inEnd = (i * _stagger + _letterTime) / _total;
      final outStart = (holdEnd + i * _outStagger) / _total;
      final outEnd = (holdEnd + i * _outStagger + _outTime) / _total;
      final curve = _LetterCurve(inStart, inEnd, outStart, outEnd);
      lines.last.add(
        FadeTransition(
          opacity: _controller.drive(CurveTween(curve: curve.opacity)),
          child: SlideTransition(
            position: _controller.drive(
              Tween(begin: const Offset(0, 0.35), end: Offset.zero).chain(CurveTween(curve: curve.slide)),
            ),
            child: letter,
          ),
        ),
      );
    }

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final line in lines)
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: line,
              ),
          ],
        ),
      ),
    );
  }
}

/// Jadwal satu huruf dalam satu putaran: muncul -> diam -> hilang -> kosong.
class _LetterCurve {
  _LetterCurve(this.inStart, this.inEnd, this.outStart, this.outEnd);

  final double inStart;
  final double inEnd;
  final double outStart;
  final double outEnd;

  late final Curve opacity = _Piecewise((t) {
    if (t < inStart) return 0;
    if (t < inEnd) return (t - inStart) / (inEnd - inStart);
    if (t < outStart) return 1;
    if (t < outEnd) return 1 - (t - outStart) / (outEnd - outStart);
    return 0;
  });

  /// 1 = posisi turun (awal muncul), 0 = posisi normal, negatif = naik saat hilang.
  late final Curve slide = _Piecewise((t) {
    if (t < inStart) return 0;
    if (t < inEnd) return Curves.easeOutBack.transform((t - inStart) / (inEnd - inStart));
    if (t < outStart) return 1;
    if (t < outEnd) return 1 + Curves.easeIn.transform((t - outStart) / (outEnd - outStart)) * 0.6;
    return 1.6;
  });
}

class _Piecewise extends Curve {
  const _Piecewise(this.fn);

  final double Function(double t) fn;

  @override
  double transformInternal(double t) => fn(t);
}
