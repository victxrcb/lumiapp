import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/diary_entry.dart';
import '../services/diary_storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/diary_date_formatter.dart';
import '../widgets/lumi_mascot.dart';
import '../widgets/lumi/lumi_controller.dart';
import '../widgets/lumi/lumi_state.dart';
import '../widgets/mood_card.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({
    this.storageService = const DiaryStorageService(),
    super.key,
  });

  final DiaryStorageService storageService;

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final _noteController = TextEditingController();
  late DateTime _currentDate;
  Mood? _selectedMood;
  var _hasExistingEntry = false;
  var _isLoading = true;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    _currentDate = DateTime.now();
    _loadTodayEntry();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadTodayEntry() async {
    try {
      final today = DateTime.now();
      final entry = await widget.storageService.loadEntryForDate(today);
      if (!mounted) return;

      setState(() {
        _currentDate = today;
        _selectedMood = entry?.mood;
        _noteController.text = entry?.note ?? '';
        _hasExistingEntry = entry != null;
        _isLoading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _isLoading = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível carregar seu diário agora.'),
          ),
        );
      });
    }
  }

  void _selectMood(Mood mood) {
    HapticFeedback.lightImpact();
    setState(() => _selectedMood = mood);
    LumiControllerScope.of(context).react(_lumiStateForMood(mood));
  }

  LumiState _lumiStateForMood(Mood mood) => switch (mood) {
    Mood.happy => LumiState.happy,
    Mood.sad => LumiState.sad,
    Mood.neutral => LumiState.neutral,
    Mood.anxious => LumiState.anxious,
  };

  Future<void> _saveEntry() async {
    final mood = _selectedMood;
    if (mood == null || _isSaving) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _isSaving = true);

    final now = DateTime.now();
    final trimmedNote = _noteController.text.trim();
    final entry = DiaryEntry(
      id: DiaryEntry.idForDate(now),
      date: now,
      mood: mood,
      note: trimmedNote.isEmpty ? null : trimmedNote,
    );

    try {
      await widget.storageService.saveOrUpdate(entry);
      if (!mounted) return;
      setState(() {
        _currentDate = now;
        _hasExistingEntry = true;
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Seu dia foi salvo 💙')));
    } on Object {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Não foi possível salvar. Tente novamente.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DiaryHeader(date: _currentDate),
                const SizedBox(height: 22),
                _MoodSelector(
                  selectedMood: _selectedMood,
                  enabled: !_isLoading && !_isSaving,
                  onSelected: _selectMood,
                ),
                const SizedBox(height: 24),
                _DiaryNoteField(
                  controller: _noteController,
                  enabled: !_isLoading && !_isSaving,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 56,
                  child: FilledButton.icon(
                    key: const ValueKey('save-diary-entry'),
                    onPressed: _selectedMood == null || _isLoading || _isSaving
                        ? null
                        : _saveEntry,
                    icon: _isSaving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.favorite_rounded),
                    label: Text(
                      _hasExistingEntry
                          ? 'Atualizar meu dia'
                          : 'Salvar meu dia',
                    ),
                    style: FilledButton.styleFrom(
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DiaryHeader extends StatelessWidget {
  const _DiaryHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const LumiMascot(size: 88),
        const SizedBox(height: 10),
        Text(
          'Como você se sentiu hoje?',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.sky,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            DiaryDateFormatter.currentDate(date),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppColors.navy, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MoodSelector extends StatelessWidget {
  const _MoodSelector({
    required this.selectedMood,
    required this.enabled,
    required this.onSelected,
  });

  final Mood? selectedMood;
  final bool enabled;
  final ValueChanged<Mood> onSelected;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1 : .65,
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: Mood.values.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          itemBuilder: (context, index) {
            final mood = Mood.values[index];
            return MoodCard(
              mood: mood,
              isSelected: mood == selectedMood,
              onTap: () => onSelected(mood),
            );
          },
        ),
      ),
    );
  }
}

class _DiaryNoteField extends StatelessWidget {
  const _DiaryNoteField({required this.controller, required this.enabled});

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quer contar alguma coisa?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Você pode escrever aqui se quiser.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 10),
        TextField(
          key: const ValueKey('diary-note-field'),
          controller: controller,
          enabled: enabled,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          decoration: InputDecoration(
            hintText: 'Hoje eu...',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.blue, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
