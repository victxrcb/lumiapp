import 'dart:async';

import 'package:flutter/material.dart';

import '../models/body_part.dart';
import '../models/user_profile.dart';

enum BodySilhouette {
  male('assets/images/body/male_body.png'),
  female('assets/images/body/female_body.png');

  const BodySilhouette(this.assetPath);

  final String assetPath;

  static BodySilhouette forGender(ChildGender gender) {
    return switch (gender) {
      ChildGender.female => BodySilhouette.female,
      ChildGender.male ||
      ChildGender.nonBinary ||
      ChildGender.notInformed => BodySilhouette.male,
    };
  }
}

class InteractiveBody extends StatefulWidget {
  const InteractiveBody({
    required this.height,
    required this.gender,
    required this.onBodyPartSelected,
    super.key,
  });

  static const blinkDuration = Duration(seconds: 5);

  final double height;
  final ChildGender gender;
  final ValueChanged<BodyPart> onBodyPartSelected;

  @override
  State<InteractiveBody> createState() => _InteractiveBodyState();
}

class _InteractiveBodyState extends State<InteractiveBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blinkController;
  Timer? _stopBlinkTimer;
  BodyPart? _activeBodyPart;
  var _tickerModeEnabled = true;

  @override
  void initState() {
    super.initState();
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tickerModeEnabled = TickerMode.valuesOf(context).enabled;
    if (_tickerModeEnabled && !tickerModeEnabled) {
      _stopBlinking();
    }
    _tickerModeEnabled = tickerModeEnabled;
  }

  void _selectBodyPart(BodyPart bodyPart) {
    widget.onBodyPartSelected(bodyPart);
    _stopBlinkTimer?.cancel();

    setState(() => _activeBodyPart = bodyPart);
    if (MediaQuery.disableAnimationsOf(context) || !_tickerModeEnabled) {
      _blinkController
        ..stop()
        ..value = 1;
    } else {
      _blinkController
        ..stop()
        ..value = 0
        ..repeat(reverse: true);
    }

    _stopBlinkTimer = Timer(InteractiveBody.blinkDuration, _stopBlinking);
  }

  void _stopBlinking() {
    _stopBlinkTimer?.cancel();
    _stopBlinkTimer = null;
    _blinkController
      ..stop()
      ..reset();
    if (mounted && _activeBodyPart != null) {
      setState(() => _activeBodyPart = null);
    }
  }

  @override
  void dispose() {
    _stopBlinkTimer?.cancel();
    _blinkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.height * (2 / 3);
    final silhouette = BodySilhouette.forGender(widget.gender);

    return Semantics(
      container: true,
      label: 'Corpo humano interativo',
      child: SizedBox(
        width: width,
        height: widget.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset(
                silhouette.assetPath,
                key: ValueKey('body-silhouette-${silhouette.name}'),
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
                semanticLabel: silhouette == BodySilhouette.female
                    ? 'Silhueta feminina'
                    : 'Silhueta masculina',
              ),
            ),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _blinkController,
                builder: (context, child) => _BodyPartHighlight(
                  key: ValueKey(
                    'body-part-highlight-${_activeBodyPart?.name ?? 'none'}',
                  ),
                  bodyPart: _activeBodyPart,
                  intensity: _blinkController.value,
                  silhouette: silhouette,
                ),
              ),
            ),
            for (final bodyPart in BodyPart.values)
              _BodyPartHitTarget(
                bodyPart: bodyPart,
                active: _activeBodyPart == bodyPart,
                onSelected: _selectBodyPart,
              ),
          ],
        ),
      ),
    );
  }
}

class _BodyPartHitTarget extends StatelessWidget {
  const _BodyPartHitTarget({
    required this.bodyPart,
    required this.active,
    required this.onSelected,
  });

  final BodyPart bodyPart;
  final bool active;
  final ValueChanged<BodyPart> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullSize = Size(constraints.maxWidth, constraints.maxHeight);
        final fullPath = BodyRegionGeometry.pathFor(bodyPart, fullSize);
        final bounds = fullPath.getBounds();
        final localPath = fullPath.shift(-bounds.topLeft);

        return Stack(
          children: [
            Positioned.fromRect(
              rect: bounds,
              child: Semantics(
                button: true,
                selected: active,
                label: active
                    ? '${bodyPart.label}, região com dor ativa'
                    : bodyPart.label,
                hint: 'Toque para indicar dor',
                onTap: () => onSelected(bodyPart),
                child: ExcludeSemantics(
                  child: GestureDetector(
                    key: ValueKey('body-part-${bodyPart.name}'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      if (localPath.contains(details.localPosition)) {
                        onSelected(bodyPart);
                      }
                    },
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BodyPartHighlight extends StatelessWidget {
  const _BodyPartHighlight({
    required this.bodyPart,
    required this.intensity,
    required this.silhouette,
    super.key,
  });

  final BodyPart? bodyPart;
  final double intensity;
  final BodySilhouette silhouette;

  @override
  Widget build(BuildContext context) {
    final selectedPart = bodyPart;
    if (selectedPart == null) return const SizedBox.expand();

    final easedIntensity = Curves.easeInOut.transform(intensity);
    return Opacity(
      opacity: .28 + (.62 * easedIntensity),
      child: ClipPath(
        clipper: _BodyRegionClipper(selectedPart),
        clipBehavior: Clip.antiAlias,
        child: ColorFiltered(
          // srcIn keeps the original alpha channel. The red pulse therefore
          // follows the silhouette pixels instead of the approximate region
          // path spilling into the transparent area around a limb.
          colorFilter: const ColorFilter.mode(Colors.red, BlendMode.srcIn),
          child: Image.asset(
            silhouette.assetPath,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

class _BodyRegionClipper extends CustomClipper<Path> {
  const _BodyRegionClipper(this.bodyPart);

  final BodyPart bodyPart;

  @override
  Path getClip(Size size) => BodyRegionGeometry.pathFor(bodyPart, size);

  @override
  bool shouldReclip(covariant _BodyRegionClipper oldClipper) {
    return oldClipper.bodyPart != bodyPart;
  }
}

abstract final class BodyRegionGeometry {
  // Anatomical left appears on the right side for a front-facing character.
  static Path pathFor(BodyPart bodyPart, Size size) {
    return switch (bodyPart) {
      BodyPart.head => _head(size),
      BodyPart.leftArm => _arm(size, viewerLeft: false),
      BodyPart.rightArm => _arm(size, viewerLeft: true),
      BodyPart.torso => _torso(size),
      BodyPart.leftLeg => _leg(size, viewerLeft: false),
      BodyPart.rightLeg => _leg(size, viewerLeft: true),
    };
  }

  static Path _head(Size size) {
    final p = _PointFactory(size);
    return Path()
      ..moveTo(p.x(.36), p.y(.025))
      ..cubicTo(p.x(.27), p.y(.06), p.x(.29), p.y(.18), p.x(.37), p.y(.235))
      ..cubicTo(p.x(.40), p.y(.255), p.x(.44), p.y(.26), p.x(.50), p.y(.26))
      ..cubicTo(p.x(.56), p.y(.26), p.x(.60), p.y(.255), p.x(.63), p.y(.235))
      ..cubicTo(p.x(.71), p.y(.18), p.x(.73), p.y(.06), p.x(.64), p.y(.025))
      ..cubicTo(p.x(.57), p.y(.002), p.x(.43), p.y(.002), p.x(.36), p.y(.025))
      ..close();
  }

  static Path _torso(Size size) {
    final p = _PointFactory(size);
    return Path()
      ..moveTo(p.x(.37), p.y(.255))
      ..cubicTo(p.x(.31), p.y(.275), p.x(.30), p.y(.33), p.x(.34), p.y(.39))
      ..cubicTo(p.x(.37), p.y(.45), p.x(.36), p.y(.52), p.x(.37), p.y(.59))
      ..lineTo(p.x(.49), p.y(.59))
      ..quadraticBezierTo(p.x(.50), p.y(.56), p.x(.51), p.y(.59))
      ..lineTo(p.x(.63), p.y(.59))
      ..cubicTo(p.x(.64), p.y(.52), p.x(.63), p.y(.45), p.x(.66), p.y(.39))
      ..cubicTo(p.x(.70), p.y(.33), p.x(.69), p.y(.275), p.x(.63), p.y(.255))
      ..quadraticBezierTo(p.x(.57), p.y(.235), p.x(.55), p.y(.225))
      ..lineTo(p.x(.45), p.y(.225))
      ..quadraticBezierTo(p.x(.43), p.y(.235), p.x(.37), p.y(.255))
      ..close();
  }

  static Path _arm(Size size, {required bool viewerLeft}) {
    final p = _PointFactory(size, mirrorHorizontally: !viewerLeft);
    return Path()
      ..moveTo(p.x(.36), p.y(.275))
      ..cubicTo(p.x(.30), p.y(.285), p.x(.29), p.y(.32), p.x(.27), p.y(.39))
      ..cubicTo(p.x(.25), p.y(.47), p.x(.18), p.y(.51), p.x(.16), p.y(.56))
      ..cubicTo(p.x(.145), p.y(.59), p.x(.10), p.y(.60), p.x(.095), p.y(.62))
      ..cubicTo(p.x(.10), p.y(.65), p.x(.15), p.y(.65), p.x(.19), p.y(.62))
      ..cubicTo(p.x(.21), p.y(.60), p.x(.19), p.y(.57), p.x(.21), p.y(.54))
      ..cubicTo(p.x(.27), p.y(.48), p.x(.32), p.y(.42), p.x(.35), p.y(.36))
      ..quadraticBezierTo(p.x(.38), p.y(.30), p.x(.36), p.y(.275))
      ..close();
  }

  static Path _leg(Size size, {required bool viewerLeft}) {
    final p = _PointFactory(size, mirrorHorizontally: !viewerLeft);
    return Path()
      ..moveTo(p.x(.36), p.y(.56))
      ..cubicTo(p.x(.35), p.y(.66), p.x(.38), p.y(.70), p.x(.35), p.y(.75))
      ..cubicTo(p.x(.32), p.y(.82), p.x(.36), p.y(.88), p.x(.32), p.y(.93))
      ..cubicTo(p.x(.28), p.y(.96), p.x(.29), p.y(.98), p.x(.36), p.y(.98))
      ..cubicTo(p.x(.40), p.y(.98), p.x(.41), p.y(.95), p.x(.40), p.y(.91))
      ..cubicTo(p.x(.39), p.y(.85), p.x(.44), p.y(.79), p.x(.44), p.y(.74))
      ..cubicTo(p.x(.43), p.y(.69), p.x(.47), p.y(.63), p.x(.49), p.y(.57))
      ..quadraticBezierTo(p.x(.43), p.y(.55), p.x(.36), p.y(.56))
      ..close();
  }
}

class _PointFactory {
  const _PointFactory(this.size, {this.mirrorHorizontally = false});

  final Size size;
  final bool mirrorHorizontally;

  double x(double normalized) {
    return size.width * (mirrorHorizontally ? 1 - normalized : normalized);
  }

  double y(double normalized) => size.height * normalized;
}
