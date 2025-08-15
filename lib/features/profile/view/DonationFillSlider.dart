import 'dart:math' as math;
import 'package:flutter/material.dart';

class DonationFillSlider extends StatefulWidget {
  final double goal; // 목표 금액
  final double received; // 이미 받은 금액
  final double value; // 사용자가 설정한 금액
  final ValueChanged<double> onChanged;
  final double step;
  final double height;

  const DonationFillSlider({
    super.key,
    required this.goal,
    required this.received,
    required this.value,
    required this.onChanged,
    this.step = 1000,
    this.height = 48,
  });

  @override
  State<DonationFillSlider> createState() => _DonationFillSliderState();
}

class _DonationFillSliderState extends State<DonationFillSlider> {
  static const double _hPad = 12;
  static const double _trackHeight = 12;
  static const double _thumbSize = 32;

  void _updateByLocalX(double width, double localX) {
    final trackLeft = _hPad;
    final trackRight = width - _hPad;
    final trackWidth = trackRight - trackLeft;

    final baseFrac = (widget.received / widget.goal).clamp(0, 1);
    final minX = trackLeft + trackWidth * baseFrac;

    final clampedX = localX.clamp(minX, trackRight);
    final newFrac = ((clampedX - trackLeft) / trackWidth).clamp(baseFrac, 1.0);
    final proposed = (newFrac * widget.goal) - widget.received;

    // 오른쪽으로만 증가
    //final rightOnly = proposed >= widget.value - 1e-6;
    //if (!rightOnly) return;

    final maxAdd = (widget.goal - widget.received).clamp(0, widget.goal);
    final stepped = (proposed / widget.step).round() * widget.step;
    final next = stepped.clamp(0, maxAdd);

    if (next != widget.value) widget.onChanged(next.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        final trackLeft = _hPad;
        final trackRight = width - _hPad;
        final trackWidth = trackRight - trackLeft;

        final baseFrac = (widget.received / widget.goal).clamp(0, 1);
        final handleFrac = ((widget.received + widget.value) / widget.goal)
            .clamp(baseFrac, 1);

        final baseX = trackLeft + trackWidth * baseFrac;
        final handleX = trackLeft + trackWidth * handleFrac;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (d) => _updateByLocalX(width, d.localPosition.dx),
          onPanUpdate: (d) => _updateByLocalX(width, d.localPosition.dx),
          child: SizedBox(
            height: math.max(_thumbSize, _trackHeight) + 16,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DonationSliderPainter(
                      trackLeft: trackLeft,
                      trackRight: trackRight,
                      trackHeight: _trackHeight,
                      baseEndX: baseX,
                      fillEndX: handleX,
                    ),
                  ),
                ),
                Positioned(
                  left: handleX - _thumbSize / 2,
                  top:
                      (math.max(_thumbSize, _trackHeight) + 16 - _thumbSize) /
                      2,
                  child: _CatThumb(size: _thumbSize),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DonationSliderPainter extends CustomPainter {
  final double trackLeft, trackRight, trackHeight;
  final double baseEndX; // 받은 금액 끝
  final double fillEndX; // 설정 금액 끝(핸들 위치)

  _DonationSliderPainter({
    required this.trackLeft,
    required this.trackRight,
    required this.trackHeight,
    required this.baseEndX,
    required this.fillEndX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = (size.height - trackHeight) / 2;
    final r = Radius.circular(trackHeight / 2);

    // 배경 트랙
    final bg = Paint()..color = Colors.grey.shade200;
    final bgRect = RRect.fromLTRBR(
      trackLeft,
      y,
      trackRight,
      y + trackHeight,
      r,
    );
    canvas.drawRRect(bgRect, bg);

    // 받은 금액 (오렌지 그라데이션)
    if (baseEndX > trackLeft) {
      final basePaint = Paint()
        ..shader =
            LinearGradient(
              colors: [Colors.orange.shade400, Colors.orange.shade700],
            ).createShader(
              Rect.fromLTWH(trackLeft, y, baseEndX - trackLeft, trackHeight),
            );
      final baseRect = RRect.fromLTRBR(
        trackLeft,
        y,
        baseEndX,
        y + trackHeight,
        r,
      );
      canvas.drawRRect(baseRect, basePaint);
    }

    // 내가 채우는 금액 (초록 그라데이션)
    if (fillEndX > baseEndX) {
      final fillPaint = Paint()
        ..shader =
            LinearGradient(
              colors: [Colors.green.shade400, Colors.teal.shade600],
            ).createShader(
              Rect.fromLTWH(baseEndX, y, fillEndX - baseEndX, trackHeight),
            );
      final fillRect = RRect.fromLTRBR(
        baseEndX,
        y,
        fillEndX,
        y + trackHeight,
        r,
      );
      canvas.drawRRect(fillRect, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DonationSliderPainter old) =>
      old.baseEndX != baseEndX ||
      old.fillEndX != fillEndX ||
      old.trackLeft != trackLeft ||
      old.trackRight != trackRight;
}

// 고양이 손잡이
class _CatThumb extends StatelessWidget {
  final double size;
  const _CatThumb({required this.size});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: Size(size, size), painter: _CatThumbPainter()),
    );
  }
}

class _CatThumbPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final cx = s.width / 2;
    final cy = s.height * 0.58;
    final headR = s.width * 0.28;

    // 그림자
    final shadow = Paint()
      ..color = Colors.black.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(cx, cy + 2), headR + 6, shadow);

    // 귀
    final earPaint = Paint()..color = Colors.orange.shade200;
    Path earL = Path()
      ..moveTo(cx - headR * 1.0, cy - headR * 0.5)
      ..lineTo(cx - headR * 0.5, cy - headR * 1.7)
      ..lineTo(cx - headR * 0.1, cy - headR * 0.2)
      ..close();
    Path earR = Path()
      ..moveTo(cx + headR * 1.0, cy - headR * 0.5)
      ..lineTo(cx + headR * 0.5, cy - headR * 1.7)
      ..lineTo(cx + headR * 0.1, cy - headR * 0.2)
      ..close();
    canvas.drawPath(earL, earPaint);
    canvas.drawPath(earR, earPaint);

    // 머리
    final head = Paint()..color = Colors.orange.shade400;
    canvas.drawCircle(Offset(cx, cy), headR * 1.25, head);

    // 눈/코
    final eyeWhite = Paint()..color = Colors.white;
    final pupil = Paint()..color = Colors.black87;
    canvas.drawCircle(
      Offset(cx - headR * 0.55, cy - headR * 0.1),
      headR * 0.22,
      eyeWhite,
    );
    canvas.drawCircle(
      Offset(cx + headR * 0.55, cy - headR * 0.1),
      headR * 0.22,
      eyeWhite,
    );
    canvas.drawCircle(
      Offset(cx - headR * 0.55, cy - headR * 0.1),
      headR * 0.11,
      pupil,
    );
    canvas.drawCircle(
      Offset(cx + headR * 0.55, cy - headR * 0.1),
      headR * 0.11,
      pupil,
    );

    final nose = Paint()..color = Colors.pinkAccent;
    canvas.drawCircle(Offset(cx, cy + headR * 0.1), headR * 0.12, nose);
  }

  @override
  bool shouldRepaint(_) => false;
}
