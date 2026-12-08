import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../services/pin_lock_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_widgets.dart';

enum PinScreenMode { unlock, setup, change, disable }

enum _PinFlowStep { verifyCurrent, enterNew, confirmNew }

class PinLockScreen extends StatefulWidget {
  final PinScreenMode mode;

  const PinLockScreen.unlock({super.key}) : mode = PinScreenMode.unlock;
  const PinLockScreen.setup({super.key}) : mode = PinScreenMode.setup;
  const PinLockScreen.change({super.key}) : mode = PinScreenMode.change;
  const PinLockScreen.disable({super.key}) : mode = PinScreenMode.disable;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen>
    with SingleTickerProviderStateMixin {
  late _PinFlowStep _step;
  late final AnimationController _shakeController;

  String _entered = '';
  String? _firstNewPin;
  String? _verifiedCurrentPin;
  String? _errorMessage;
  bool _busy = false;
  bool _confirmingForgot = false;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();
    _step = switch (widget.mode) {
      PinScreenMode.unlock ||
      PinScreenMode.change ||
      PinScreenMode.disable =>
        _PinFlowStep.verifyCurrent,
      PinScreenMode.setup => _PinFlowStep.enterNew,
    };
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncLockoutTimer();
    });
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  void _syncLockoutTimer() {
    final app = context.read<AppState>();
    if (!app.isPinTemporarilyLocked) {
      _lockoutTimer?.cancel();
      _lockoutTimer = null;
      return;
    }
    if (_lockoutTimer != null) return;
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _lockoutTimer?.cancel();
        _lockoutTimer = null;
        return;
      }
      final currentApp = context.read<AppState>();
      if (!currentApp.isPinTemporarilyLocked) {
        _lockoutTimer?.cancel();
        _lockoutTimer = null;
        setState(() {
          _errorMessage = null;
        });
      } else {
        setState(() {});
      }
    });
  }

  void _triggerError(String message) {
    AppHaptics.heavy();
    _shakeController.forward(from: 0);
    setState(() {
      _entered = '';
      _errorMessage = message;
    });
  }

  Future<void> _onDigitPressed(int digit) async {
    final app = context.read<AppState>();
    if (_busy ||
        _confirmingForgot ||
        app.isPinTemporarilyLocked ||
        _entered.length >= PinLockService.pinLength) {
      return;
    }

    AppHaptics.selection();
    final next = '$_entered$digit';
    setState(() {
      _entered = next;
      _errorMessage = null;
    });

    if (next.length == PinLockService.pinLength) {
      await _submitPin(next);
    }
  }

  void _onBackspacePressed() {
    if (_busy || _confirmingForgot || _entered.isEmpty) return;
    AppHaptics.light();
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _errorMessage = null;
    });
  }

  void _onStartOverPressed() {
    if (_busy || _confirmingForgot) return;
    AppHaptics.light();
    setState(() {
      _entered = '';
      _firstNewPin = null;
      _errorMessage = null;
      _step = _PinFlowStep.enterNew;
    });
  }

  Future<void> _submitPin(String pin) async {
    final app = context.read<AppState>();
    final s = app.s;

    setState(() => _busy = true);
    try {
      switch (widget.mode) {
        case PinScreenMode.unlock:
          final ok = await app.unlockWithPin(pin);
          if (!mounted) return;
          if (!ok) {
            _syncLockoutTimer();
            if (app.isPinTemporarilyLocked) {
              final secs = math.max(1, app.pinLockoutRemaining.inSeconds);
              _triggerError(s.pinLockedOutFor(secs));
            } else {
              _triggerError(s.pinWrongAttemptsLeft(app.pinAttemptsRemaining));
            }
          } else {
            AppHaptics.medium();
            setState(() {
              _entered = '';
              _errorMessage = null;
            });
          }
          break;

        case PinScreenMode.disable:
          final ok = await app.disablePin(pin);
          if (!mounted) return;
          if (!ok) {
            _syncLockoutTimer();
            if (app.isPinTemporarilyLocked) {
              final secs = math.max(1, app.pinLockoutRemaining.inSeconds);
              _triggerError(s.pinLockedOutFor(secs));
            } else {
              _triggerError(s.pinWrongAttemptsLeft(app.pinAttemptsRemaining));
            }
          } else {
            AppHaptics.medium();
            Navigator.of(context).pop(true);
          }
          break;

        case PinScreenMode.setup:
          await _handleNewPinSteps(app, s, pin);
          break;

        case PinScreenMode.change:
          if (_step == _PinFlowStep.verifyCurrent) {
            final ok = await app.verifyPin(pin);
            if (!mounted) return;
            if (!ok) {
              _syncLockoutTimer();
              if (app.isPinTemporarilyLocked) {
                final secs = math.max(1, app.pinLockoutRemaining.inSeconds);
                _triggerError(s.pinLockedOutFor(secs));
              } else {
                _triggerError(s.pinWrongAttemptsLeft(app.pinAttemptsRemaining));
              }
            } else {
              AppHaptics.light();
              setState(() {
                _verifiedCurrentPin = pin;
                _entered = '';
                _errorMessage = null;
                _step = _PinFlowStep.enterNew;
              });
            }
          } else {
            await _handleNewPinSteps(app, s, pin);
          }
          break;
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _handleNewPinSteps(AppState app, S s, String pin) async {
    if (_step == _PinFlowStep.enterNew) {
      AppHaptics.light();
      setState(() {
        _firstNewPin = pin;
        _entered = '';
        _errorMessage = null;
        _step = _PinFlowStep.confirmNew;
      });
      return;
    }

    if (pin != _firstNewPin) {
      _triggerError(s.pinMismatchError);
      return;
    }

    if (widget.mode == PinScreenMode.change) {
      final current = _verifiedCurrentPin ?? '';
      final ok = await app.changePin(current, pin);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _step = _PinFlowStep.verifyCurrent;
          _firstNewPin = null;
          _verifiedCurrentPin = null;
        });
        _triggerError(s.pinWrongAttemptsLeft(app.pinAttemptsRemaining));
        return;
      }
    } else {
      await app.setPin(pin);
      if (!mounted) return;
    }

    AppHaptics.medium();
    Navigator.of(context).pop(true);
  }

  String _titleForStep(S s) {
    switch (widget.mode) {
      case PinScreenMode.unlock:
        return s.pinUnlockTitle;
      case PinScreenMode.disable:
        return s.pinDisableTitle;
      case PinScreenMode.setup:
        return _step == _PinFlowStep.confirmNew
            ? s.pinConfirmTitle
            : s.pinSetupTitle;
      case PinScreenMode.change:
        return switch (_step) {
          _PinFlowStep.verifyCurrent => s.pinVerifyCurrentTitle,
          _PinFlowStep.enterNew => s.pinNewTitle,
          _PinFlowStep.confirmNew => s.pinConfirmTitle,
        };
    }
  }

  String _subtitleForStep(S s) {
    switch (widget.mode) {
      case PinScreenMode.unlock:
        return s.pinUnlockSubtitle;
      case PinScreenMode.disable:
        return s.pinDisableSubtitle;
      case PinScreenMode.setup:
        return _step == _PinFlowStep.confirmNew
            ? s.pinConfirmSubtitle
            : s.pinSetupSubtitle;
      case PinScreenMode.change:
        return switch (_step) {
          _PinFlowStep.verifyCurrent => s.pinVerifyCurrentSubtitle,
          _PinFlowStep.enterNew => s.pinNewSubtitle,
          _PinFlowStep.confirmNew => s.pinConfirmSubtitle,
        };
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final isUnlock = widget.mode == PinScreenMode.unlock;
    final isLockedOut = app.isPinTemporarilyLocked;
    final lockoutSecs = math.max(1, app.pinLockoutRemaining.inSeconds);
    final displayMessage = isLockedOut
        ? s.pinLockedOutFor(lockoutSecs)
        : _errorMessage;
    final studentId = app.credentials?.studentId ?? '';

    return PopScope(
      canPop: !isUnlock,
      child: Scaffold(
        backgroundColor: cs.surface,
        appBar: isUnlock
            ? null
            : AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
              ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 640;
              final maxKeyDim = math.min(
                compact ? 60.0 : 74.0,
                math.max(48.0, (constraints.maxWidth - 112) / 3),
              );
              final rowGap = compact ? 8.0 : 14.0;

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: compact ? 10 : 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - (compact ? 20 : 32)),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ExcludeSemantics(
                            child: SquircleIcon(
                              size: compact ? 50 : 60,
                              radius: compact ? 16 : 20,
                              iconSize: compact ? 24 : 28,
                              icon: isLockedOut
                                  ? Icons.hourglass_top_rounded
                                  : Icons.lock_outline_rounded,
                              backgroundColor: isLockedOut
                                  ? cs.errorContainer
                                  : cs.primaryContainer,
                              iconColor: isLockedOut
                                  ? cs.onErrorContainer
                                  : cs.onPrimaryContainer,
                            ),
                          ),
                          SizedBox(height: compact ? 10 : 16),
                          Semantics(
                            header: true,
                            child: Text(
                              _titleForStep(s),
                              textAlign: TextAlign.center,
                              style: tt.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _subtitleForStep(s),
                            textAlign: TextAlign.center,
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (isUnlock && studentId.isNotEmpty) ...[
                            SizedBox(height: compact ? 8 : 12),
                            ExpressivePill(
                              icon: Icons.badge_outlined,
                              label: studentId,
                              backgroundColor: cs.secondaryContainer,
                              foregroundColor: cs.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ],
                          if (_confirmingForgot && isUnlock) ...[
                            SizedBox(height: compact ? 16 : 24),
                            _buildForgotConfirmCard(context, app, s, cs, tt),
                          ] else ...[
                            SizedBox(height: compact ? 14 : 24),
                            AnimatedBuilder(
                              animation: _shakeController,
                              builder: (context, child) {
                                final t = _shakeController.value;
                                final offset = math.sin(t * math.pi * 6) *
                                    (1.0 - t) *
                                    12.0;
                                return Transform.translate(
                                  offset: Offset(offset, 0),
                                  child: child,
                                );
                              },
                              child: Semantics(
                                label: s.pinDotsSemantics(
                                  _entered.length,
                                  PinLockService.pinLength,
                                ),
                                child: ExcludeSemantics(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: List.generate(
                                      PinLockService.pinLength,
                                      (index) {
                                        final filled = index < _entered.length;
                                        final hasError = displayMessage != null;
                                        return AnimatedContainer(
                                          key: ValueKey('pin_dot_$index'),
                                          duration:
                                              const Duration(milliseconds: 140),
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                          ),
                                          width: filled ? 18 : 16,
                                          height: filled ? 18 : 16,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: filled
                                                ? (hasError
                                                    ? cs.error
                                                    : cs.primary)
                                                : Colors.transparent,
                                            border: Border.all(
                                              width: 2,
                                              color: hasError
                                                  ? cs.error
                                                  : (filled
                                                      ? cs.primary
                                                      : cs.outline),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 24),
                              child: Semantics(
                                liveRegion: true,
                                child: displayMessage == null
                                    ? const SizedBox.shrink()
                                    : Text(
                                        displayMessage,
                                        key: const ValueKey('pin_error_text'),
                                        textAlign: TextAlign.center,
                                        style: tt.bodySmall?.copyWith(
                                          color: cs.error,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            _buildKeypad(
                              cs: cs,
                              tt: tt,
                              s: s,
                              keySize: maxKeyDim,
                              rowGap: rowGap,
                              disabled: _busy || isLockedOut,
                            ),
                            if (isUnlock) ...[
                              const SizedBox(height: 16),
                              TextButton(
                                key: const ValueKey('pin_forgot_btn'),
                                onPressed: _busy
                                    ? null
                                    : () {
                                        AppHaptics.light();
                                        setState(() {
                                          _confirmingForgot = true;
                                          _entered = '';
                                          _errorMessage = null;
                                        });
                                      },
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                                child: Text(
                                  s.pinForgotBtn,
                                  style: tt.labelLarge?.copyWith(
                                    color: cs.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildForgotConfirmCard(
    BuildContext context,
    AppState app,
    S s,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return ExpressiveCard(
      key: const ValueKey('pin_forgot_confirm_card'),
      color: cs.errorContainer,
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: cs.onErrorContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.pinForgotTitle,
                  style: tt.titleMedium?.copyWith(
                    color: cs.onErrorContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            s.pinForgotBody,
            style: tt.bodySmall?.copyWith(
              color: cs.onErrorContainer,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                key: const ValueKey('pin_forgot_cancel_btn'),
                onPressed: _busy
                    ? null
                    : () {
                        AppHaptics.light();
                        setState(() => _confirmingForgot = false);
                      },
                style: TextButton.styleFrom(
                  foregroundColor: cs.onErrorContainer,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(s.cancel),
              ),
              FilledButton(
                key: const ValueKey('pin_forgot_confirm_btn'),
                onPressed: _busy
                    ? null
                    : () async {
                        AppHaptics.heavy();
                        setState(() => _busy = true);
                        try {
                          await app.logout();
                        } finally {
                          if (mounted) {
                            setState(() {
                              _busy = false;
                              _confirmingForgot = false;
                            });
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: cs.error,
                  foregroundColor: cs.onError,
                  minimumSize: const Size(48, 48),
                  shape: const StadiumBorder(),
                ),
                child: Text(s.pinForgotConfirmBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad({
    required ColorScheme cs,
    required TextTheme tt,
    required S s,
    required double keySize,
    required double rowGap,
    required bool disabled,
  }) {
    final showStartOver = _step == _PinFlowStep.confirmNew &&
        (widget.mode == PinScreenMode.setup ||
            widget.mode == PinScreenMode.change);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildKeyRow([1, 2, 3], cs, tt, keySize, disabled),
        SizedBox(height: rowGap),
        _buildKeyRow([4, 5, 6], cs, tt, keySize, disabled),
        SizedBox(height: rowGap),
        _buildKeyRow([7, 8, 9], cs, tt, keySize, disabled),
        SizedBox(height: rowGap),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: keySize,
              height: keySize,
              child: showStartOver
                  ? Semantics(
                      button: true,
                      label: s.pinStartOverBtn,
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const ValueKey('pin_start_over_btn'),
                          customBorder: const CircleBorder(),
                          onTap: disabled ? null : _onStartOverPressed,
                          child: Center(
                            child: Icon(
                              Icons.refresh_rounded,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 18),
            _DigitKey(
              key: const ValueKey('pin_key_0'),
              digit: 0,
              size: keySize,
              disabled: disabled,
              cs: cs,
              tt: tt,
              onPressed: () => _onDigitPressed(0),
            ),
            const SizedBox(width: 18),
            SizedBox(
              width: keySize,
              height: keySize,
              child: Semantics(
                button: true,
                label: s.pinDeleteDigit,
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const ValueKey('pin_key_backspace'),
                    customBorder: const CircleBorder(),
                    onTap: (_entered.isEmpty || _busy)
                        ? null
                        : _onBackspacePressed,
                    child: Center(
                      child: _BackspaceIcon(
                        size: 24,
                        color: _entered.isEmpty
                            ? cs.onSurfaceVariant.withValues(alpha: 0.4)
                            : cs.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeyRow(
    List<int> digits,
    ColorScheme cs,
    TextTheme tt,
    double keySize,
    bool disabled,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) const SizedBox(width: 18),
          _DigitKey(
            key: ValueKey('pin_key_${digits[i]}'),
            digit: digits[i],
            size: keySize,
            disabled: disabled,
            cs: cs,
            tt: tt,
            onPressed: () => _onDigitPressed(digits[i]),
          ),
        ],
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  final int digit;
  final double size;
  final bool disabled;
  final ColorScheme cs;
  final TextTheme tt;
  final VoidCallback onPressed;

  const _DigitKey({
    super.key,
    required this.digit,
    required this.size,
    required this.disabled,
    required this.cs,
    required this.tt,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: disabled
            ? cs.surfaceContainerHigh.withValues(alpha: 0.45)
            : cs.surfaceContainerHigh,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : onPressed,
          customBorder: const CircleBorder(),
          child: Center(
            child: Text(
              '$digit',
              style: tt.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: disabled
                    ? cs.onSurface.withValues(alpha: 0.38)
                    : cs.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom-painted outlined backspace icon so Shorebird OTA patches do not
/// introduce new MaterialIcons font glyphs missing from the base release.
class _BackspaceIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _BackspaceIcon({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _BackspacePainter(color),
    );
  }
}

class _BackspacePainter extends CustomPainter {
  final Color color;

  const _BackspacePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.08).clamp(1.6, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = Path()
      ..moveTo(w * 0.34, h * 0.22)
      ..lineTo(w * 0.86, h * 0.22)
      ..quadraticBezierTo(w * 0.92, h * 0.22, w * 0.92, h * 0.29)
      ..lineTo(w * 0.92, h * 0.71)
      ..quadraticBezierTo(w * 0.92, h * 0.78, w * 0.86, h * 0.78)
      ..lineTo(w * 0.34, h * 0.78)
      ..lineTo(w * 0.11, h * 0.50)
      ..close();
    canvas.drawPath(body, stroke);

    // Inner × mark
    canvas.drawLine(
      Offset(w * 0.49, h * 0.39),
      Offset(w * 0.71, h * 0.61),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.71, h * 0.39),
      Offset(w * 0.49, h * 0.61),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_BackspacePainter oldDelegate) => oldDelegate.color != color;
}
