import 'package:flutter/material.dart';

import '../models/diary_entry.dart';
import '../services/diary_storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/diary_date_formatter.dart';
import '../widgets/lumi_mascot.dart';

class DiaryHistoryScreen extends StatefulWidget {
  const DiaryHistoryScreen({
    this.storageService = const DiaryStorageService(),
    super.key,
  });

  final DiaryStorageService storageService;

  @override
  State<DiaryHistoryScreen> createState() => _DiaryHistoryScreenState();
}

class _DiaryHistoryScreenState extends State<DiaryHistoryScreen> {
  var _entries = <DiaryEntry>[];
  var _isLoading = true;
  var _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    try {
      final entries = await widget.storageService.loadEntries();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _isLoading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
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
            ? _HistoryMessage(
                icon: Icons.error_outline_rounded,
                title: 'Não foi possível abrir seu diário.',
                message: 'Tente novamente daqui a pouco.',
                onRetry: _loadEntries,
              )
            : _entries.isEmpty
            ? const _EmptyHistory()
            : RefreshIndicator(
                onRefresh: _loadEntries,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  itemCount: _entries.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    return _DiaryEntryCard(entry: _entries[index]);
                  },
                ),
              ),
      ),
    );
  }
}

class _DiaryEntryCard extends StatelessWidget {
  const _DiaryEntryCard({required this.entry});

  final DiaryEntry entry;

  @override
  Widget build(BuildContext context) {
    final note = entry.note?.trim();
    final hasNote = note != null && note.isNotEmpty;

    return Semantics(
      label:
          '${entry.mood.label}. '
          '${DiaryDateFormatter.historyDate(entry.date).replaceAll('\n', ', ')}. '
          '${hasNote ? note : 'Não escreveu nenhuma observação.'}',
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.outline),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D213A5C),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(entry.mood.emoji, style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 12),
                  Text(
                    entry.mood.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                DiaryDateFormatter.historyDate(entry.date),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  hasNote ? note : 'Não escreveu nenhuma observação.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: hasNote ? AppColors.ink : AppColors.muted,
                    fontStyle: hasNote ? FontStyle.normal : FontStyle.italic,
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

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            children: [
              const LumiMascot(size: 112),
              const SizedBox(height: 20),
              Text(
                'Seu diário ainda está vazio.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Quando você contar como está se sentindo, '
                'seus dias aparecerão aqui.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: AppColors.muted),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
