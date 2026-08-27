import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rive/rive.dart' as rive;

import '../../theme/app_theme.dart';
import 'lumi_controller.dart';
import 'lumi_state.dart';

class LumiMascot extends StatelessWidget {
  const LumiMascot({this.size = 112, this.state, this.controller, super.key});

  final double size;
  final LumiState? state;
  final LumiController? controller;

  @override
  Widget build(BuildContext context) {
    final activeController = controller ?? LumiControllerScope.maybeOf(context);
    if (state != null || activeController == null) {
      return _LumiVisual(
        size: size,
        state: state ?? LumiState.idle,
        revision: 0,
      );
    }
    return ListenableBuilder(
      listenable: activeController,
      builder: (context, child) => _LumiVisual(
        size: size,
        state: activeController.state,
        revision: activeController.revision,
      ),
    );
  }
}

class _LumiVisual extends StatelessWidget {
  const _LumiVisual({
    required this.size,
    required this.state,
    required this.revision,
  });

  final double size;
  final LumiState state;
  final int revision;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      key: ValueKey('lumi-state-${state.name}'),
      image: true,
      liveRegion: state != LumiState.idle,
      label: state.semanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: reduceMotion
            ? _FallbackLumi(state: state, revision: revision, animate: false)
            : _RiveOrFallback(state: state, revision: revision),
      ),
    );
  }
}

class _RiveOrFallback extends StatelessWidget {
  const _RiveOrFallback({required this.state, required this.revision});

  final LumiState state;
  final int revision;
  static Future<rive.File?>? _cachedFile;

  static Future<rive.File?> _loadRiveFile() async {
    try {
      // Coloque o arquivo final em assets/animations/lumi.riv.
      const assetPath = 'assets/animations/lumi.riv';
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      if (!manifest.listAssets().contains(assetPath)) return null;
      return await rive.File.asset(
        assetPath,
        riveFactory: rive.Factory.flutter,
      );
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fileFuture = _cachedFile ??= _loadRiveFile();
    return FutureBuilder<rive.File?>(
      future: fileFuture,
      builder: (context, snapshot) {
        final file = snapshot.data;
        final animationName = animationForLumiState(state);
        if (file == null) {
          return _FallbackLumi(state: state, revision: revision);
        }
        final artboard = file.defaultArtboard();
        final hasAnimation = artboard?.animationNamed(animationName) != null;
        artboard?.dispose();
        if (!hasAnimation) {
          return _FallbackLumi(state: state, revision: revision);
        }
        return rive.RiveFileWidget(
          key: ValueKey('lumi-rive-$animationName-$revision'),
          file: file,
          painter: rive.RivePainter.animation(
            animationName,
            fit: rive.Fit.contain,
          ),
        );
      },
    );
  }
}

class _FallbackLumi extends StatefulWidget {
  const _FallbackLumi({
    required this.state,
    required this.revision,
    this.animate = true,
  });

  final LumiState state;
  final int revision;
  final bool animate;

  @override
  State<_FallbackLumi> createState() => _FallbackLumiState();
}

class _FallbackLumiState extends State<_FallbackLumi>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motionController;

  @override
  void initState() {
    super.initState();
    _motionController = AnimationController(vsync: this);
    _startReaction();
  }

  @override
  void didUpdateWidget(covariant _FallbackLumi oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state ||
        oldWidget.revision != widget.revision ||
        oldWidget.animate != widget.animate) {
      _startReaction();
    }
  }

  void _startReaction() {
    _motionController
      ..stop()
      ..reset();
    if (widget.animate && widget.state != LumiState.idle) {
      _motionController
        ..duration = widget.state.reactionDuration
        ..forward();
    }
  }

  @override
  void dispose() {
    _motionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _motionController,
      builder: (context, child) {
        final motion = _motionFor(widget.state, _motionController.value);
        return Transform.translate(
          offset: motion.offset,
          child: Transform.rotate(
            angle: motion.rotation,
            child: Transform.scale(scale: motion.scale, child: child),
          ),
        );
      },
      child: CustomPaint(painter: _LumiPainter(widget.state)),
    );
  }
}

({Offset offset, double rotation, double scale}) _motionFor(
  LumiState state,
  double value,
) {
  final wave = math.sin(value * math.pi);
  final doubleWave = math.sin(value * math.pi * 2);
  return switch (state) {
    LumiState.happy => (
      offset: Offset(0, -8 * wave),
      rotation: .025 * doubleWave,
      scale: 1 + (.05 * wave),
    ),
    LumiState.sad => (
      offset: Offset(0, 4 * wave),
      rotation: 0,
      scale: 1 - (.025 * wave),
    ),
    LumiState.anxious => (
      offset: Offset(3 * doubleWave, 0),
      rotation: .012 * doubleWave,
      scale: 1,
    ),
    LumiState.pain => (
      offset: Offset(1.5 * doubleWave, 2 * wave),
      rotation: .018 * doubleWave,
      scale: 1 - (.02 * wave),
    ),
    LumiState.hungry => (
      offset: Offset(0, 2 * wave),
      rotation: 0,
      scale: 1 - (.02 * wave),
    ),
    LumiState.thirsty => (
      offset: Offset(0, -2 * wave),
      rotation: .01 * doubleWave,
      scale: 1,
    ),
    LumiState.sleepy => (
      offset: Offset(0, 5 * wave),
      rotation: .025 * wave,
      scale: 1 - (.025 * wave),
    ),
    LumiState.yes => (offset: Offset(0, 5 * doubleWave), rotation: 0, scale: 1),
    LumiState.no => (
      offset: Offset(5 * doubleWave, 0),
      rotation: .018 * doubleWave,
      scale: 1,
    ),
    LumiState.hello => (
      offset: Offset(0, -3 * wave),
      rotation: .055 * doubleWave,
      scale: 1 + (.025 * wave),
    ),
    LumiState.angry => (
      offset: Offset(2 * doubleWave, 0),
      rotation: .015 * doubleWave,
      scale: 1 + (.025 * wave),
    ),
    LumiState.idle ||
    LumiState.neutral => (offset: Offset.zero, rotation: 0, scale: 1),
  };
}

class _LumiPainter extends CustomPainter {
  const _LumiPainter(this.state);
  final LumiState state;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()..color = const Color(0xFFF6FCFF);
    final outlinePaint = Paint()
      ..color = const Color(0xFFB9E1F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .035;
    final body = Path()
      ..moveTo(size.width * .18, size.height * .84)
      ..lineTo(size.width * .18, size.height * .42)
      ..cubicTo(
        size.width * .18,
        size.height * .10,
        size.width * .82,
        size.height * .10,
        size.width * .82,
        size.height * .42,
      )
      ..lineTo(size.width * .82, size.height * .84)
      ..quadraticBezierTo(
        size.width * .73,
        size.height * .96,
        size.width * .64,
        size.height * .84,
      )
      ..quadraticBezierTo(
        size.width * .54,
        size.height * .96,
        size.width * .45,
        size.height * .84,
      )
      ..quadraticBezierTo(
        size.width * .35,
        size.height * .96,
        size.width * .18,
        size.height * .84,
      )
      ..close();
    canvas.drawShadow(body, const Color(0x33213A5C), size.width * .06, false);
    canvas.drawPath(body, bodyPaint);
    canvas.drawPath(body, outlinePaint);

    final facePaint = Paint()
      ..color = AppColors.navy
      ..style = PaintingStyle.fill
      ..strokeWidth = size.width * .025
      ..strokeCap = StrokeCap.round;
    final eyeY = size.height * .46;
    final closedEyes = state == LumiState.sleepy || state == LumiState.pain;
    if (closedEyes) {
      facePaint.style = PaintingStyle.stroke;
      for (final eyeX in [.39, .63]) {
        canvas.drawLine(
          Offset(size.width * (eyeX - .055), eyeY),
          Offset(size.width * (eyeX + .055), eyeY),
          facePaint,
        );
      }
    } else {
      final eyeRadius = size.width * .085;
      final eyeDrop = state == LumiState.sad ? size.height * .018 : 0.0;
      canvas.drawCircle(
        Offset(size.width * .39, eyeY + eyeDrop),
        eyeRadius,
        facePaint,
      );
      canvas.drawCircle(
        Offset(size.width * .63, eyeY + eyeDrop),
        eyeRadius,
        facePaint,
      );
      final shinePaint = Paint()..color = Colors.white;
      canvas.drawCircle(
        Offset(size.width * .365, size.height * .43 + eyeDrop),
        size.width * .025,
        shinePaint,
      );
      canvas.drawCircle(
        Offset(size.width * .605, size.height * .43 + eyeDrop),
        size.width * .025,
        shinePaint,
      );
    }

    final mouthPaint = Paint()
      ..color = state == LumiState.pain ? Colors.red.shade400 : AppColors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .025
      ..strokeCap = StrokeCap.round;
    final mouthRect = Rect.fromCenter(
      center: Offset(size.width * .51, size.height * .61),
      width: size.width * .16,
      height: size.height * .11,
    );
    if (state == LumiState.sad || state == LumiState.pain) {
      canvas.drawArc(mouthRect, math.pi, math.pi, false, mouthPaint);
    } else if (state == LumiState.anxious || state == LumiState.angry) {
      canvas.drawLine(
        Offset(size.width * .45, size.height * .63),
        Offset(size.width * .57, size.height * .63),
        mouthPaint,
      );
    } else if (state == LumiState.sleepy) {
      canvas.drawCircle(
        Offset(size.width * .51, size.height * .64),
        size.width * .035,
        mouthPaint,
      );
    } else {
      canvas.drawArc(mouthRect, 0, math.pi, false, mouthPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LumiPainter oldDelegate) {
    return oldDelegate.state != state;
  }
}
