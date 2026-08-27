import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../theme/app_theme.dart';

class MoodCard extends StatelessWidget {
  const MoodCard({
    required this.mood,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final Mood mood;
  final bool isSelected;
  final VoidCallback onTap;

  Color get _accentColor {
    return switch (mood) {
      Mood.happy => const Color(0xFFE6B93D),
      Mood.sad => const Color(0xFF5C9BCF),
      Mood.neutral => const Color(0xFF8A98A8),
      Mood.anxious => const Color(0xFF9A7BC2),
    };
  }

  Color get _softColor {
    return switch (mood) {
      Mood.happy => AppColors.yellow,
      Mood.sad => AppColors.sky,
      Mood.neutral => const Color(0xFFF0F3F6),
      Mood.anxious => AppColors.lavender,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: isSelected ? '${mood.label}, sentimento selecionado' : mood.label,
      hint: 'Toque para escolher este sentimento',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('mood-${mood.storageValue}'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? _softColor : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? AppColors.blue : AppColors.outline,
                  width: isSelected ? 2.5 : 1.2,
                ),
                boxShadow: isSelected
                    ? const [
                        BoxShadow(
                          color: Color(0x193B82C4),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedScale(
                          duration: const Duration(milliseconds: 250),
                          scale: isSelected ? 1.1 : 1,
                          child: Text(
                            mood.emoji,
                            style: const TextStyle(fontSize: 38),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          mood.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: _accentColor,
                        size: 23,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
