import 'dart:async';

import 'package:flutter/material.dart';

import '../data/home_data.dart';
import '../models/communication_item.dart';
import '../services/card_audio_player.dart';
import '../services/card_usage_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/communication_card.dart';
import '../widgets/emotion_card.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.cardAudioPlayer,
    required this.cardUsageStorageService,
    super.key,
  });

  final CardAudioPlayer cardAudioPlayer;
  final CardUsageStorageService cardUsageStorageService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _cardCooldownDuration = Duration(milliseconds: 1600);

  String? _selectedCardId;
  Timer? _cardCooldownTimer;
  bool _cardsEnabled = true;

  bool _startCardCooldown(String selectedCardId) {
    if (!_cardsEnabled) return false;

    _cardCooldownTimer?.cancel();
    setState(() {
      _selectedCardId = selectedCardId;
      _cardsEnabled = false;
    });
    _cardCooldownTimer = Timer(_cardCooldownDuration, () {
      if (!mounted) return;
      setState(() {
        _selectedCardId = null;
        _cardsEnabled = true;
      });
    });
    return true;
  }

  Future<void> _playCardAudio(String? audioAsset) async {
    try {
      if (audioAsset == null) {
        await widget.cardAudioPlayer.stop();
      } else {
        await widget.cardAudioPlayer.playAsset(audioAsset);
      }
    } on Object catch (error) {
      debugPrint('Não foi possível reproduzir o áudio do card: $error');
    }
  }

  Future<void> _recordCardTap(String cardId) async {
    try {
      await widget.cardUsageStorageService.increment(cardId);
    } on Object catch (error) {
      debugPrint('Não foi possível registrar o toque no card: $error');
    }
  }

  void _showPhrase(String phrase) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 2400),
          content: Row(
            children: [
              const LumiMascot(
                key: ValueKey('communication-feedback-lumi'),
                size: 44,
              ),
              const SizedBox(width: 8),
              const Icon(Icons.volume_up_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(phrase)),
            ],
          ),
        ),
      );
  }

  void _selectEmotion(EmotionItem emotion) {
    if (!_startCardCooldown(emotion.id)) return;
    unawaited(_recordCardTap(emotion.id));
    LumiControllerScope.of(context).react(emotion.lumiState);
    _showPhrase(emotion.spokenPhrase);
    unawaited(_playCardAudio(emotion.audioAsset));
  }

  void _selectCommunicationItem(CommunicationItem item) {
    if (!_startCardCooldown(item.id)) return;
    unawaited(_recordCardTap(item.id));
    LumiControllerScope.of(context).react(item.lumiState);
    _showPhrase(item.spokenPhrase);
    unawaited(_playCardAudio(item.audioAsset));
  }

  @override
  void dispose() {
    _cardCooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            key: const PageStorageKey('home-scroll'),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                sliver: SliverList.list(
                  children: [
                    const _WelcomeHeader(),
                    const SizedBox(height: 30),
                    const _SectionTitle(
                      title: 'Emoções',
                      subtitle: 'Escolha o que mais parece com você agora.',
                    ),
                    const SizedBox(height: 14),
                    _EmotionGrid(
                      enabled: _cardsEnabled,
                      selectedId: _selectedCardId,
                      onSelected: _selectEmotion,
                    ),
                    const SizedBox(height: 32),
                    const _SectionTitle(
                      title: 'Necessidades',
                      subtitle: 'Toque em uma opção para se comunicar.',
                    ),
                    const SizedBox(height: 14),
                    _CommunicationGrid(
                      items: HomeData.communicationItems,
                      enabled: _cardsEnabled,
                      selectedId: _selectedCardId,
                      onSelected: _selectCommunicationItem,
                    ),
                    const SizedBox(height: 32),
                    const _SectionTitle(
                      title: 'Interação',
                      subtitle: 'Escolha uma opção para interagir.',
                    ),
                    const SizedBox(height: 14),
                    _CommunicationGrid(
                      items: HomeData.interactionItems,
                      enabled: _cardsEnabled,
                      selectedId: _selectedCardId,
                      onSelected: _selectCommunicationItem,
                    ),
                    const SizedBox(height: 32),
                    const _SectionTitle(
                      title: 'Diversão',
                      subtitle: 'Escolha o que você quer fazer.',
                    ),
                    const SizedBox(height: 14),
                    _CommunicationGrid(
                      items: HomeData.funItems,
                      enabled: _cardsEnabled,
                      selectedId: _selectedCardId,
                      onSelected: _selectCommunicationItem,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
      decoration: BoxDecoration(
        color: AppColors.sky,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFD6EDF8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Olá!',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const ExcludeSemantics(
                      child: Text('💙', style: TextStyle(fontSize: 27)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Eu sou o Lumi!',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Vamos conversar?',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const LumiMascot(size: 108),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _EmotionGrid extends StatelessWidget {
  const _EmotionGrid({
    required this.enabled,
    required this.selectedId,
    required this.onSelected,
  });

  final bool enabled;
  final String? selectedId;
  final ValueChanged<EmotionItem> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: HomeData.emotions.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: constraints.maxWidth < 300
                ? .95
                : constraints.maxWidth < 340
                ? 1.08
                : 1.28,
          ),
          itemBuilder: (context, index) {
            final item = HomeData.emotions[index];
            return EmotionCard(
              item: item,
              enabled: enabled,
              isSelected: selectedId == item.id,
              onTap: () => onSelected(item),
            );
          },
        );
      },
    );
  }
}

class _CommunicationGrid extends StatelessWidget {
  const _CommunicationGrid({
    required this.items,
    required this.enabled,
    required this.selectedId,
    required this.onSelected,
  });

  final List<CommunicationItem> items;
  final bool enabled;
  final String? selectedId;
  final ValueChanged<CommunicationItem> onSelected;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: columns == 3
                ? 1.25
                : constraints.maxWidth < 340
                ? .9
                : 1.04,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return CommunicationCard(
              item: item,
              enabled: enabled,
              isSelected: selectedId == item.id,
              onTap: () => onSelected(item),
            );
          },
        );
      },
    );
  }
}
