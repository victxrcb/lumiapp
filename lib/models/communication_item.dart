import 'package:flutter/material.dart';

import '../widgets/lumi/lumi_state.dart';

class CommunicationItem {
  const CommunicationItem({
    required this.id,
    required this.title,
    required this.spokenPhrase,
    required this.icon,
    required this.backgroundColor,
    required this.lumiState,
    this.audioAsset,
    this.assetIcon,
    this.category,
    this.isFavorite = false,
  });

  final String id;
  final String title;
  final String spokenPhrase;
  final IconData icon;
  final String? audioAsset;
  final String? assetIcon;
  final Color backgroundColor;
  final LumiState lumiState;
  final String? category;
  final bool isFavorite;
}

class CategoryItem {
  const CategoryItem({
    required this.title,
    required this.icon,
    required this.backgroundColor,
  });

  final String title;
  final IconData icon;
  final Color backgroundColor;
}

class EmotionItem {
  const EmotionItem({
    required this.id,
    required this.emoji,
    required this.label,
    required this.spokenPhrase,
    required this.backgroundColor,
    required this.lumiState,
    this.audioAsset,
  });

  final String id;
  final String emoji;
  final String label;
  final String spokenPhrase;
  final Color backgroundColor;
  final LumiState lumiState;
  final String? audioAsset;
}
