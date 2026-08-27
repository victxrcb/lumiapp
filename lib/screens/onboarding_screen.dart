import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({required this.onFinished, super.key});

  final Future<void> Function() onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = <_OnboardingPageData>[
    _OnboardingPageData(
      eyebrow: 'BEM-VINDO AO LUMI',
      title: 'Um jeito mais leve de se comunicar',
      description: 'Com apoio visual e acolhimento, cada sentimento e necessidade encontra espaço para ser entendido.',
      color: AppColors.sky,
      accentColor: AppColors.blue,
      visual: _OnboardingVisual.welcome,
    ),
    _OnboardingPageData(
      eyebrow: 'SIMPLES E INTUITIVO',
      title: 'Comunique com apenas um toque',
      description: 'Cartões visuais com voz ajudam a expressar emoções, necessidades e escolhas do dia a dia.',
      color: AppColors.mint,
      accentColor: Color(0xFF39A474),
      visual: _OnboardingVisual.cards,
    ),
    _OnboardingPageData(
      eyebrow: 'CUIDADO QUE APROXIMA',
      title: 'Acompanhe cada pequena conquista',
      description: 'O diário e os relatórios ajudam a família a reconhecer padrões e celebrar cada avanço.',
      color: AppColors.lavender,
      accentColor: Color(0xFF8067C4),
      visual: _OnboardingVisual.progress,
    ),
  ];

  final _pageController = PageController();
  var _currentPage = 0;
  var _isFinishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    await widget.onFinished();
    if (mounted) setState(() => _isFinishing = false);
  }

  void _next() {
    if (_currentPage == _pages.length - 1) {
      unawaited(_finish());
      return;
    }
    _pageController.nextPage(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];
    return Scaffold(
      key: const ValueKey('onboarding-screen'),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        color: page.color,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 12, 0),
                    child: Row(
                      children: [
                        _BrandMark(accentColor: page.accentColor),
                        const Spacer(),
                        TextButton(
                          key: const ValueKey('onboarding-skip'),
                          onPressed: _isFinishing ? null : _finish,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.navy,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          child: const Text(
                            'Pular',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      key: const ValueKey('onboarding-pages'),
                      controller: _pageController,
                      itemCount: _pages.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) => _OnboardingPage(
                        data: _pages[index],
                        pageIndex: index,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < _pages.length; index++)
                              _PageIndicator(
                                selected: index == _currentPage,
                                color: page.accentColor,
                              ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: FilledButton(
                            key: const ValueKey('onboarding-next'),
                            onPressed: _isFinishing ? null : _next,
                            style: FilledButton.styleFrom(
                              backgroundColor: page.accentColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: page.accentColor
                                  .withValues(alpha: .55),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: _isFinishing
                                  ? const SizedBox.square(
                                      key: ValueKey('onboarding-loading'),
                                      dimension: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Row(
                                      key: ValueKey(_currentPage),
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _currentPage == _pages.length - 1
                                              ? 'Começar agora'
                                              : 'Próximo',
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          _currentPage == _pages.length - 1
                                              ? Icons.favorite_rounded
                                              : Icons.arrow_forward_rounded,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ],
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

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data, required this.pageIndex});

  final _OnboardingPageData data;
  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 560;
        final visualHeight = compact ? 210.0 : 300.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: visualHeight,
                  child: _FeatureVisual(
                    type: data.visual,
                    color: data.accentColor,
                  ),
                ),
                SizedBox(height: compact ? 14 : 24),
                Text(
                  data.eyebrow,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: data.accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  data.title,
                  key: ValueKey('onboarding-title-$pageIndex'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge
                      ?.copyWith(fontSize: compact ? 27 : 32, height: 1.12),
                ),
                const SizedBox(height: 12),
                Text(
                  data.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.muted, height: 1.5),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FeatureVisual extends StatelessWidget {
  const _FeatureVisual({required this.type, required this.color});

  final _OnboardingVisual type;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 260,
          height: 260,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .62),
            shape: BoxShape.circle,
          ),
        ),
        Positioned(
          left: 12,
          top: 30,
          child: _FloatingDot(color: color.withValues(alpha: .22), size: 38),
        ),
        Positioned(
          right: 22,
          bottom: 26,
          child: _FloatingDot(color: color.withValues(alpha: .18), size: 54),
        ),
        if (type == _OnboardingVisual.welcome)
          const LumiMascot(size: 190, state: LumiState.hello)
        else if (type == _OnboardingVisual.cards)
          _CardsVisual(color: color)
        else
          _ProgressVisual(color: color),
      ],
    );
  }
}

class _CardsVisual extends StatelessWidget {
  const _CardsVisual({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 250,
      height: 220,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            top: 26,
            child: Transform.rotate(
              angle: -.08,
              child: const _MiniCard(
                color: AppColors.yellow,
                icon: Icons.sentiment_satisfied_alt_rounded,
                label: 'Estou feliz',
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 26,
            child: Transform.rotate(
              angle: .08,
              child: const _MiniCard(
                color: AppColors.peach,
                icon: Icons.restaurant_rounded,
                label: 'Quero comer',
              ),
            ),
          ),
          Positioned(
            left: 71,
            bottom: 0,
            child: _MiniCard(
              color: AppColors.sky,
              icon: Icons.volume_up_rounded,
              iconColor: color,
              label: 'Lumi fala',
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.color,
    required this.icon,
    required this.label,
    this.iconColor = AppColors.navy,
  });

  final Color color;
  final IconData icon;
  final String label;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      height: 126,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18213A5C),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 34),
          ),
          const Spacer(),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressVisual extends StatelessWidget {
  const _ProgressVisual({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      height: 205,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18213A5C),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.lavender,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_graph_rounded, color: color),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Minha semana',
                  style: TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final height in <double>[36, 58, 44, 76, 64]) ...[
                Expanded(
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .22 + height / 260),
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.lock_rounded, color: color, size: 16),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Espaço protegido',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .8),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.chat_bubble_rounded, color: accentColor, size: 20),
        ),
        const SizedBox(width: 10),
        const Text(
          'LUMI',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.selected, required this.color});

  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      width: selected ? 28 : 8,
      height: 8,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: selected ? color : AppColors.navy.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

class _FloatingDot extends StatelessWidget {
  const _FloatingDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

enum _OnboardingVisual { welcome, cards, progress }

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.color,
    required this.accentColor,
    required this.visual,
  });

  final String eyebrow;
  final String title;
  final String description;
  final Color color;
  final Color accentColor;
  final _OnboardingVisual visual;
}
