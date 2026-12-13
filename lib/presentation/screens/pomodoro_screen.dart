import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/premium_providers.dart';
import '../widgets/premium_chip.dart';

/// A premium Pomodoro focus timer (25/5/15) with a focus-mode toggle.
class PomodoroScreen extends ConsumerStatefulWidget {
  const PomodoroScreen({super.key});

  @override
  ConsumerState<PomodoroScreen> createState() => _PomodoroScreenState();
}

enum _Phase { focus, shortBreak, longBreak }

class _PomodoroScreenState extends ConsumerState<PomodoroScreen> {
  _Phase _phase = _Phase.focus;
  int _completed = 0;
  Timer? _timer;
  late int _secondsLeft;
  bool _focusMode = false; // hides chrome when on
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _secondsLeft = _durationFor(_phase);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _durationFor(_Phase p) {
    switch (p) {
      case _Phase.focus:
        return AppConstants.pomodoroFocusMinutes * 60;
      case _Phase.shortBreak:
        return AppConstants.pomodoroShortBreakMinutes * 60;
      case _Phase.longBreak:
        return AppConstants.pomodoroLongBreakMinutes * 60;
    }
  }

  void _start() {
    if (_running) return;
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft == 0) {
        _complete();
        return;
      }
      setState(() => _secondsLeft--);
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _secondsLeft = _durationFor(_phase);
    });
  }

  void _complete() {
    _timer?.cancel();
    setState(() => _running = false);
    if (_phase == _Phase.focus) {
      _completed++;
      _phase = _completed % 4 == 0 ? _Phase.longBreak : _Phase.shortBreak;
    } else {
      _phase = _Phase.focus;
    }
    _secondsLeft = _durationFor(_phase);
    // Snacks & navigation beep could go here.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_phase == _Phase.focus
          ? 'Break over — back to focus!'
          : 'Focus complete! Take a break.')),
    );
  }

  void _switchPhase(_Phase p) {
    _timer?.cancel();
    setState(() {
      _phase = p;
      _running = false;
      _secondsLeft = _durationFor(p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final premium = ref.watch(premiumProvider);
    if (!premium) return _LockedScaffold(child: _lockBody(context));

    final theme = Theme.of(context);
    final accent = _phase == _Phase.focus
        ? theme.colorScheme.primary
        : AppColors.success;
    final progress = 1 - (_secondsLeft / _durationFor(_phase));

    if (_focusMode) {
      return _FocusMode(
        secondsLeft: _secondsLeft,
        accent: accent,
        progress: progress,
        onExit: () => setState(() => _focusMode = false),
        onToggle: _running ? _pause : _start,
        running: _running,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomodoro'),
        actions: [
          IconButton(
            tooltip: 'Focus mode',
            icon: const Icon(Icons.center_focus_strong_outlined),
            onPressed: () => setState(() => _focusMode = true),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SegmentedButton<_Phase>(
                segments: const [
                  ButtonSegment(value: _Phase.focus, label: Text('Focus')),
                  ButtonSegment(
                      value: _Phase.shortBreak, label: Text('Short break')),
                  ButtonSegment(
                      value: _Phase.longBreak, label: Text('Long break')),
                ],
                selected: {_phase},
                onSelectionChanged: (s) => _switchPhase(s.first),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 12,
                      backgroundColor: accent.withOpacity(0.15),
                      valueColor: AlwaysStoppedAnimation(accent),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _format(_secondsLeft),
                          style: theme.textTheme.displaySmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _phase == _Phase.focus
                              ? 'Stay focused'
                              : 'Recharge',
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(color: accent),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _running ? _pause : _start,
                    icon: Icon(_running
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded),
                    label: Text(_running ? 'Pause' : 'Start'),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: _reset,
                    child: const Text('Reset'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Completed focus sessions: $_completed',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }

  String _format(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  Widget _lockBody(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.timer_outlined, size: 72),
            const SizedBox(height: 12),
            const PremiumChip(),
            const SizedBox(height: 8),
            Text(
              'Pomodoro timer is a Premium feature.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, '/premium'),
              child: const Text('Upgrade to Premium'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedScaffold extends StatelessWidget {
  const _LockedScaffold({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pomodoro')),
      body: child,
    );
  }
}

class _FocusMode extends StatelessWidget {
  const _FocusMode({
    required this.secondsLeft,
    required this.accent,
    required this.progress,
    required this.onExit,
    required this.onToggle,
    required this.running,
  });

  final int secondsLeft;
  final Color accent;
  final double progress;
  final VoidCallback onExit;
  final VoidCallback onToggle;
  final bool running;

  @override
  Widget build(BuildContext context) {
    String format(int s) {
      final m = (s ~/ 60).toString().padLeft(2, '0');
      final sec = (s % 60).toString().padLeft(2, '0');
      return '$m:$sec';
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    height: 260,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor: accent.withOpacity(0.2),
                          valueColor: AlwaysStoppedAnimation(accent),
                        ),
                        Text(
                          format(secondsLeft),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 56,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  IconButton.filled(
                    onPressed: onToggle,
                    iconSize: 40,
                    icon: Icon(running
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white70),
                onPressed: onExit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
