import 'package:flutter/material.dart';

import '../models/communication_item.dart';
import '../theme/app_theme.dart';
import 'pressable_scale.dart';

class CommunicationCard extends StatelessWidget {
  const CommunicationCard({
    required this.item,
    required this.isSelected,
    required this.onTap,
    this.enabled = true,
    super.key,
  });

  final CommunicationItem item;
  final bool isSelected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 190);

    return PressableScale(
      onTap: onTap,
      enabled: enabled,
      selected: isSelected,
      semanticLabel: '${item.title}. Tocar para comunicar.',
      child: AnimatedScale(
        scale: isSelected ? 1.02 : 1,
        duration: duration,
        curve: Curves.easeOut,
        child: AnimatedContainer(
          key: ValueKey('communication-card-${item.id}'),
          duration: duration,
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: item.backgroundColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? AppColors.blue : Colors.white,
              width: isSelected ? 3 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? AppColors.blue.withValues(alpha: .18)
                    : const Color(0x0D213A5C),
                blurRadius: isSelected ? 18 : 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: Color(0xCCFFFFFF),
                  shape: BoxShape.circle,
                ),
                child: item.assetIcon == null
                    ? Icon(item.icon, color: AppColors.navy, size: 30)
                    : Padding(
                        padding: const EdgeInsets.all(11),
                        child: Image.asset(
                          item.assetIcon!,
                          key: ValueKey('communication-asset-icon-${item.id}'),
                          color: AppColors.navy,
                          colorBlendMode: BlendMode.srcIn,
                          filterQuality: FilterQuality.high,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              Icon(item.icon, color: AppColors.navy, size: 30),
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
