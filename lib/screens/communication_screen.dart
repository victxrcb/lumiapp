import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/body_part.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../widgets/interactive_body.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_controller.dart';
import '../widgets/lumi/lumi_state.dart';

class BodyScreen extends StatefulWidget {
  const BodyScreen({required this.gender, super.key});

  final ChildGender gender;

  @override
  State<BodyScreen> createState() => _BodyScreenState();
}

class _BodyScreenState extends State<BodyScreen> {
  BodyPart? _selectedBodyPart;

  void _selectBodyPart(BodyPart bodyPart) {
    HapticFeedback.lightImpact();
    setState(() => _selectedBodyPart = bodyPart);
    LumiControllerScope.of(context).react(LumiState.pain);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bodyHeight = (constraints.maxHeight * .5).clamp(350.0, 430.0);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  children: [
                    const LumiMascot(size: 86),
                    const SizedBox(height: 10),
                    Text(
                      'Onde está doendo?',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Toque na parte do corpo onde você sente dor.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    InteractiveBody(
                      height: bodyHeight,
                      gender: widget.gender,
                      onBodyPartSelected: _selectBodyPart,
                    ),
                    const SizedBox(height: 14),
                    PainIndicator(selectedBodyPart: _selectedBodyPart),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class PainIndicator extends StatelessWidget {
  const PainIndicator({required this.selectedBodyPart, super.key});

  final BodyPart? selectedBodyPart;

  @override
  Widget build(BuildContext context) {
    final hasSelection = selectedBodyPart != null;

    return Semantics(
      liveRegion: true,
      label: selectedBodyPart?.painMessage ?? 'Selecione uma parte do corpo',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: hasSelection ? AppColors.peach : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasSelection ? Colors.red.shade200 : AppColors.outline,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasSelection ? Icons.healing_rounded : Icons.touch_app_rounded,
              color: hasSelection ? Colors.red.shade600 : AppColors.blue,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  selectedBodyPart?.painMessage ??
                      'Selecione uma parte do corpo',
                  key: ValueKey(selectedBodyPart),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: hasSelection ? Colors.red.shade800 : AppColors.navy,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
