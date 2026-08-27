import 'package:flutter/material.dart';

import '../data/home_data.dart';
import '../services/card_usage_storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/lumi_mascot.dart';

class ChildReportScreen extends StatefulWidget {
  const ChildReportScreen({required this.storageService, super.key});

  final CardUsageStorageService storageService;

  @override
  State<ChildReportScreen> createState() => _ChildReportScreenState();
}

class _ChildReportScreenState extends State<ChildReportScreen> {
  var _counts = <String, int>{};
  var _isLoading = true;
  var _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }

    try {
      final storedCounts = await widget.storageService.loadCounts();
      if (!mounted) return;

      setState(() {
        _counts = {
          for (final card in _cardCatalog)
            card.id: _validCount(storedCounts[card.id]),
        };
        _isLoading = false;
        _hasError = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  int _validCount(int? count) => count != null && count > 0 ? count : 0;

  List<_ReportCardData> _sortedCards() {
    final cards = [
      for (var index = 0; index < _cardCatalog.length; index++)
        _ReportCardData(
          definition: _cardCatalog[index],
          count: _counts[_cardCatalog[index].id] ?? 0,
          canonicalIndex: index,
        ),
    ];

    cards.sort((first, second) {
      final countComparison = second.count.compareTo(first.count);
      return countComparison != 0
          ? countComparison
          : first.canonicalIndex.compareTo(second.canonicalIndex);
    });
    return cards;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('child-report-screen'),
      appBar: AppBar(
        title: const Text('Relatório da criança'),
        centerTitle: true,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.navy,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _hasError
            ? _ReportError(onRetry: () => _loadCounts(showLoading: true))
            : _ReportContent(cards: _sortedCards(), onRefresh: _loadCounts),
      ),
    );
  }
}

class _ReportContent extends StatelessWidget {
  const _ReportContent({required this.cards, required this.onRefresh});

  final List<_ReportCardData> cards;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final total = cards.fold<int>(0, (sum, card) => sum + card.count);
    final usedCount = cards.where((card) => card.count > 0).length;
    final highlightedCards = cards
        .where((card) => card.count > 0)
        .take(3)
        .toList();
    final ranks = {
      for (var index = 0; index < highlightedCards.length; index++)
        highlightedCards[index].definition.id: index + 1,
    };

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Acompanhe os cards que a criança mais utiliza.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 18),
                  _ReportSummary(total: total, usedCount: usedCount),
                  if (total == 0) ...[
                    const SizedBox(height: 16),
                    const _NoInteractionsNotice(),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    total == 0 ? 'Todos os cards' : 'Ranking dos cards',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    total == 0
                        ? 'Os registros aparecerão assim que os cards forem usados.'
                        : 'Os três cards mais utilizados aparecem em destaque.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  for (var index = 0; index < cards.length; index++) ...[
                    _ReportCard(
                      card: cards[index],
                      rank: ranks[cards[index].definition.id],
                    ),
                    if (index != cards.length - 1) const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.total, required this.usedCount});

  final int total;
  final int usedCount;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalCard = _SummaryCard(
          semanticsLabel:
              '$total ${total == 1 ? 'interação registrada' : 'interações registradas'}',
          icon: Icons.touch_app_rounded,
          value: '$total',
          valueKey: const ValueKey('child-report-total'),
          label: total == 1 ? 'interação' : 'interações',
          color: AppColors.sky,
        );
        final usedCard = _SummaryCard(
          semanticsLabel:
              '$usedCount ${usedCount == 1 ? 'card utilizado' : 'cards utilizados'}',
          icon: Icons.grid_view_rounded,
          value: '$usedCount',
          valueKey: const ValueKey('child-report-used-count'),
          label: usedCount == 1 ? 'card utilizado' : 'cards utilizados',
          color: AppColors.mint,
        );

        if (constraints.maxWidth < 360) {
          return Column(
            children: [totalCard, const SizedBox(height: 12), usedCard],
          );
        }

        return Row(
          children: [
            Expanded(child: totalCard),
            const SizedBox(width: 12),
            Expanded(child: usedCard),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.semanticsLabel,
    required this.icon,
    required this.value,
    required this.valueKey,
    required this.label,
    required this.color,
  });

  final String semanticsLabel;
  final IconData icon;
  final String value;
  final Key valueKey;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.navy, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      key: valueKey,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontSize: 26),
                    ),
                    Text(label, style: Theme.of(context).textTheme.bodyMedium),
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

class _NoInteractionsNotice extends StatelessWidget {
  const _NoInteractionsNotice();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Nenhuma interação registrada. Os cards ainda não foram utilizados.',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.yellow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.navy,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nenhuma interação registrada',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Os cards continuam visíveis abaixo com a contagem zerada.',
                      style: Theme.of(context).textTheme.bodyMedium,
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

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.card, this.rank});

  final _ReportCardData card;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final definition = card.definition;
    final rankStyle = rank == null ? null : _RankStyle.forRank(rank!);
    final countDescription = card.count == 1 ? '1 vez' : '${card.count} vezes';
    final rankDescription = rank == null ? '' : '$rankº lugar. ';

    return Semantics(
      key: ValueKey('report-card-${definition.id}'),
      label:
          '$rankDescription${definition.label}. ${definition.section}. '
          'Pressionado $countDescription.',
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('report-surface-${definition.id}'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: rank == null ? Colors.white : definition.backgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: rankStyle?.accentColor ?? AppColors.outline,
              width: rank == null ? 1 : 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D213A5C),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _CardVisual(definition: definition),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (rank != null) ...[
                      _RankBadge(
                        key: ValueKey('report-top-${definition.id}'),
                        rank: rank!,
                        style: rankStyle!,
                      ),
                      const SizedBox(height: 5),
                    ],
                    Text(
                      definition.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      definition.section,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Text(
                  countDescription,
                  key: ValueKey('report-count-${definition.id}'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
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

class _CardVisual extends StatelessWidget {
  const _CardVisual({required this.definition});

  final _ReportCardDefinition definition;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: definition.backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: definition.emoji != null
          ? Text(definition.emoji!, style: const TextStyle(fontSize: 28))
          : definition.assetIcon != null
          ? Padding(
              padding: const EdgeInsets.all(11),
              child: Image.asset(
                definition.assetIcon!,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(definition.icon, color: AppColors.navy, size: 27),
              ),
            )
          : Icon(definition.icon, color: AppColors.navy, size: 27),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank, required this.style, super.key});

  final int rank;
  final _RankStyle style;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.accentColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              color: style.accentColor,
              size: 17,
            ),
            const SizedBox(width: 4),
            Text(
              '$rankº lugar',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: style.accentColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportError extends StatelessWidget {
  const _ReportError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              const LumiMascot(size: 94),
              const SizedBox(height: 18),
              Text(
                'Não foi possível abrir o relatório.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Tente novamente daqui a pouco.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const ValueKey('child-report-retry'),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportCardData {
  const _ReportCardData({
    required this.definition,
    required this.count,
    required this.canonicalIndex,
  });

  final _ReportCardDefinition definition;
  final int count;
  final int canonicalIndex;
}

class _ReportCardDefinition {
  const _ReportCardDefinition({
    required this.id,
    required this.label,
    required this.section,
    required this.backgroundColor,
    this.icon,
    this.emoji,
    this.assetIcon,
  });

  final String id;
  final String label;
  final String section;
  final Color backgroundColor;
  final IconData? icon;
  final String? emoji;
  final String? assetIcon;
}

class _RankStyle {
  const _RankStyle({required this.accentColor});

  final Color accentColor;

  static _RankStyle forRank(int rank) {
    return switch (rank) {
      1 => const _RankStyle(accentColor: Color(0xFFB77B00)),
      2 => const _RankStyle(accentColor: Color(0xFF718096)),
      _ => const _RankStyle(accentColor: Color(0xFFA85D2A)),
    };
  }
}

final _cardCatalog = <_ReportCardDefinition>[
  for (final emotion in HomeData.emotions)
    _ReportCardDefinition(
      id: emotion.id,
      label: emotion.label,
      section: 'Emoções',
      emoji: emotion.emoji,
      backgroundColor: emotion.backgroundColor,
    ),
  for (final item in HomeData.communicationItems)
    _ReportCardDefinition(
      id: item.id,
      label: item.title,
      section: 'Necessidades',
      icon: item.icon,
      assetIcon: item.assetIcon,
      backgroundColor: item.backgroundColor,
    ),
  for (final item in HomeData.interactionItems)
    _ReportCardDefinition(
      id: item.id,
      label: item.title,
      section: 'Interação',
      icon: item.icon,
      assetIcon: item.assetIcon,
      backgroundColor: item.backgroundColor,
    ),
  for (final item in HomeData.funItems)
    _ReportCardDefinition(
      id: item.id,
      label: item.title,
      section: 'Diversão',
      icon: item.icon,
      assetIcon: item.assetIcon,
      backgroundColor: item.backgroundColor,
    ),
];
