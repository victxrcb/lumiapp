import 'package:flutter/material.dart';

import '../models/communication_item.dart';
import '../theme/app_theme.dart';
import 'pressable_scale.dart';

class EmotionCard extends StatelessWidget {
  const EmotionCard({
    required this.item,
    required this.isSelected,
    required this.onTap,
    this.enabled = true,
    super.key,
  });

  final EmotionItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      enabled: enabled,
      selected: isSelected,
      semanticLabel: '${item.label}. ${item.spokenPhrase}',
      child: AnimatedContainer(
        key: ValueKey('emotion-card-${item.id}'),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        decoration: BoxDecoration(
          color: item.backgroundColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? AppColors.blue : Colors.white,
            width: isSelected ? 3 : 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D213A5C),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ExcludeSemantics(
              child: Text(item.emoji, style: const TextStyle(fontSize: 34)),
            ),
            const SizedBox(height: 7),
            Text(
              item.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
