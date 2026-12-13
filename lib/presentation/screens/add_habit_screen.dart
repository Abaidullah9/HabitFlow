import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/enums.dart';
import '../../data/models/habit.dart';
import '../../data/repositories/habit_repository.dart';
import '../../providers/habit_providers.dart';
import '../../providers/premium_providers.dart';
import '../widgets/premium_chip.dart';

/// Create or edit a habit. Pass an existing [Habit] via route `arguments`
/// to enter edit mode.
class AddHabitScreen extends ConsumerStatefulWidget {
  const AddHabitScreen({super.key, this.existing});

  /// `null` = create mode.
  final Habit? existing;

  @override
  ConsumerState<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends ConsumerState<AddHabitScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _targetCtrl;
  late final TextEditingController _unitCtrl;
  late HabitType _type;
  late HabitCategory _category;
  late int _colorValue;
  late int _iconCodePoint;
  late List<ReminderTime> _reminders;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final h = widget.existing;
    _titleCtrl = TextEditingController(text: h?.title ?? '');
    _targetCtrl = TextEditingController(
        text: h?.targetCount?.toString() ?? '');
    _unitCtrl = TextEditingController(text: h?.unit ?? '');
    _type = h?.type ?? HabitType.yesNo;
    _category = h?.category ?? HabitCategory.health;
    _colorValue = h?.colorValue ?? _category.color.value;
    _iconCodePoint = h?.iconCodePoint ?? _category.icon.codePoint;
    _reminders = List.of(h?.reminderTimes ?? const []);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _targetCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  bool get _isEdit => widget.existing != null;

  @override
  Widget build(BuildContext context) {
    final premium = ref.watch(premiumProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit habit' : 'New habit'),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _onDelete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _SectionLabel('Title'),
          TextField(
            controller: _titleCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'e.g. Drink water, Read, Meditate…',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),

          _SectionLabel('Type'),
          _TypeSelector(
            type: _type,
            onChanged: (t) => setState(() => _type = t),
          ),
          if (_type == HabitType.counter) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _targetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Daily target',
                      hintText: 'e.g. 8',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _unitCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Unit (optional)',
                      hintText: 'e.g. glasses',
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),

          _SectionLabel('Category'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in HabitCategory.values)
                ChoiceChip(
                  label: Text(c.label),
                  avatar: Icon(c.icon, size: 18),
                  selected: _category == c,
                  onSelected: (_) => setState(() {
                    _category = c;
                    _colorValue = c.color.value;
                    _iconCodePoint = c.icon.codePoint;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),

          _SectionLabel('Icon'),
          _IconPicker(
            selected: _iconCodePoint,
            onChanged: (cp) => setState(() => _iconCodePoint = cp),
            categoryColor: Color(_colorValue),
          ),
          const SizedBox(height: 20),

          _SectionLabel('Colour'),
          _ColorPicker(
            selected: _colorValue,
            onChanged: (c) => setState(() => _colorValue = c),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              _SectionLabel('Reminders'),
              const Spacer(),
              if (!premium)
                TextButton.icon(
                  onPressed: () => Navigator.pushNamed(context, '/premium'),
                  icon: const Icon(Icons.lock_outline, size: 16),
                  label: const Text('Multiple (PRO)'),
                ),
            ],
          ),
          _ReminderEditor(
            reminders: _reminders,
            premium: premium,
            onChanged: (list) => setState(() => _reminders = list),
          ),
          const SizedBox(height: 32),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _canSave() ? _onSave : null,
            child: _saving
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Text(_isEdit ? 'Save changes' : 'Create habit'),
          ),
        ),
      ),
    );
  }

  bool _canSave() => _titleCtrl.text.trim().isNotEmpty && !_saving;

  Future<void> _onSave() async {
    setState(() => _saving = true);
    final title = _titleCtrl.text.trim();
    final target = _type == HabitType.counter
        ? (int.tryParse(_targetCtrl.text.trim()) ?? 1)
        : null;
    final unit = _unitCtrl.text.trim().isEmpty ? null : _unitCtrl.text.trim();

    final habit = Habit(
      id: widget.existing?.id ?? HabitRepository.newId(),
      title: title,
      type: _type,
      category: _category,
      targetCount: target,
      unit: unit,
      iconCodePoint: _iconCodePoint,
      colorValue: _colorValue,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
      reminderTimes: _reminders,
      completionHistory: widget.existing?.completionHistory ?? const {},
      streakFreezeDates: widget.existing?.streakFreezeDates ?? const {},
      archived: false,
    );

    final notifier = ref.read(habitsProvider.notifier);
    if (_isEdit) {
      await notifier.updateHabit(habit);
    } else {
      await notifier.addHabit(habit);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _onDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete habit?'),
        content: const Text(
            'This permanently removes the habit and its history.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(habitsProvider.notifier).deleteHabit(widget.existing!.id);
      if (mounted) Navigator.of(context).pop();
    }
  }
}

// ── Small building blocks ────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.type, required this.onChanged});
  final HabitType type;
  final ValueChanged<HabitType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<HabitType>(
      segments: const [
        ButtonSegment(
          value: HabitType.yesNo,
          icon: Icon(Icons.check_circle_outline),
          label: Text('Yes / No'),
        ),
        ButtonSegment(
          value: HabitType.counter,
          icon: Icon(Icons.plus_one_outlined),
          label: Text('Counter'),
        ),
      ],
      selected: {type},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

class _IconPicker extends StatelessWidget {
  const _IconPicker({
    required this.selected,
    required this.onChanged,
    required this.categoryColor,
  });

  final int selected;
  final ValueChanged<int> onChanged;
  final Color categoryColor;

  static const _icons = [
    Icons.favorite_outline, Icons.fitness_center_outlined,
    Icons.menu_book_outlined, Icons.work_outline,
    Icons.self_improvement_outlined, Icons.people_outline,
    Icons.savings_outlined, Icons.local_drink_outlined,
    Icons.directions_run_outlined, Icons.bedtime_outlined,
    Icons.brush_outlined, Icons.music_note_outlined,
    Icons.code_outlined, Icons.restaurant_outlined,
    Icons.pets_outlined, Icons.nature_people_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final icon in _icons)
          InkWell(
            onTap: () => onChanged(icon.codePoint),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected == icon.codePoint
                    ? categoryColor.withOpacity(0.2)
                    : Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withOpacity(0.4),
                borderRadius: BorderRadius.circular(10),
                border: selected == icon.codePoint
                    ? Border.all(color: categoryColor, width: 2)
                    : null,
              ),
              child: Icon(icon, color: categoryColor),
            ),
          ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;

  static const _colors = [
    Color(0xFF4F6BED), Color(0xFF22C55E), Color(0xFFF97316),
    Color(0xFFEF4444), Color(0xFF8B5CF6), Color(0xFFEC4899),
    Color(0xFF06B6D4), Color(0xFFEAB308), Color(0xFF3B82F6),
    Color(0xFF10B981),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final c in _colors)
          GestureDetector(
            onTap: () => onChanged(c.value),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: selected == c.value
                    ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3)
                    : null,
              ),
              child: selected == c.value
                  ? const Icon(Icons.check, color: Colors.white, size: 20)
                  : null,
            ),
          ),
      ],
    );
  }
}

class _ReminderEditor extends StatelessWidget {
  const _ReminderEditor({
    required this.reminders,
    required this.premium,
    required this.onChanged,
  });

  final List<ReminderTime> reminders;
  final bool premium;
  final ValueChanged<List<ReminderTime>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reminders.isEmpty)
          Text(
            'No reminders set.',
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        for (var i = 0; i < reminders.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(reminders[i].toLabel()),
            trailing: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                final list = List<ReminderTime>.from(reminders)..removeAt(i);
                onChanged(list);
              },
            ),
            onTap: () async {
              final t = await _pickTime(context, reminders[i]);
              if (t != null) {
                final list = List<ReminderTime>.from(reminders);
                list[i] = t;
                onChanged(list);
              }
            },
          ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.add_circle_outline),
            label: Text(reminders.isEmpty ? 'Add reminder' : 'Add another'),
            onPressed: () async {
              if (!premium && reminders.length >= 1) {
                Navigator.pushNamed(context, '/premium');
                return;
              }
              final t = await _pickTime(context, null);
              if (t != null) onChanged([...reminders, t]);
            },
          ),
        ),
        if (!premium)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: const [
                PremiumChip(compact: true),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Free plan: 1 reminder per habit. Upgrade for unlimited.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<ReminderTime?> _pickTime(
      BuildContext context, ReminderTime? initial) async {
    final now = TimeOfDay.fromDateTime(DateTime.now());
    final picked = await showTimePicker(
      context: context,
      initialTime: initial != null
          ? TimeOfDay(hour: initial.hour, minute: initial.minute)
          : now,
    );
    if (picked == null) return null;
    return ReminderTime(hour: picked.hour, minute: picked.minute);
  }
}
