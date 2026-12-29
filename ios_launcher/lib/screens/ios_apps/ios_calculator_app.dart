import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/sound_service.dart';
import '../../providers/launcher_provider.dart';

class IosCalculatorApp extends StatefulWidget {
  const IosCalculatorApp({super.key});

  @override
  State<IosCalculatorApp> createState() => _IosCalculatorAppState();
}

class _IosCalculatorAppState extends State<IosCalculatorApp> {
  String _display = '0';
  String _history = '';
  double? _firstOperand;
  String? _pendingOp;
  bool _shouldResetDisplay = false;

  void _tapSound() {
    final s = context.read<LauncherProvider>();
    IosFeedbackService.tap(haptics: s.hapticsEnabled, sounds: s.soundsEnabled);
  }

  String _formatNumber(double val) {
    if (val.isNaN || val.isInfinite) return 'Error';
    if (val == val.roundToDouble() && val.abs() < 1e12) {
      return val.round().toString();
    }
    var str = val.toStringAsPrecision(9);
    if (str.contains('.') && !str.contains('e')) {
      str = str.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    }
    return str;
  }

  void _onDigit(String digit) {
    _tapSound();
    setState(() {
      if (_shouldResetDisplay || _display == '0' || _display == 'Error') {
        _display = digit == '.' ? '0.' : digit;
        _shouldResetDisplay = false;
      } else {
        if (digit == '.' && _display.contains('.')) return;
        if (_display.length >= 12) return;
        _display += digit;
      }
    });
  }

  void _onClear() {
    _tapSound();
    setState(() {
      _display = '0';
      _history = '';
      _firstOperand = null;
      _pendingOp = null;
      _shouldResetDisplay = false;
    });
  }

  void _onToggleSign() {
    _tapSound();
    final v = double.tryParse(_display);
    if (v == null) return;
    setState(() => _display = _formatNumber(-v));
  }

  void _onPercent() {
    _tapSound();
    final v = double.tryParse(_display);
    if (v == null) return;
    setState(() => _display = _formatNumber(v / 100.0));
  }

  double _compute(double a, double b, String op) {
    return switch (op) {
      '+' => a + b,
      '-' => a - b,
      '×' => a * b,
      '÷' => b == 0 ? double.nan : a / b,
      _ => b,
    };
  }

  void _onOperator(String op) {
    _tapSound();
    final current = double.tryParse(_display) ?? 0;
    setState(() {
      if (_firstOperand != null && _pendingOp != null && !_shouldResetDisplay) {
        final result = _compute(_firstOperand!, current, _pendingOp!);
        _firstOperand = result;
        _display = _formatNumber(result);
      } else {
        _firstOperand = current;
      }
      _pendingOp = op;
      _history = '${_formatNumber(_firstOperand!)} $op';
      _shouldResetDisplay = true;
    });
  }

  void _onEquals() {
    _tapSound();
    if (_firstOperand == null || _pendingOp == null) return;
    final second = double.tryParse(_display) ?? 0;
    final res = _compute(_firstOperand!, second, _pendingOp!);
    setState(() {
      _history = '${_formatNumber(_firstOperand!)} $_pendingOp ${_formatNumber(second)}';
      _display = _formatNumber(res);
      _firstOperand = null;
      _pendingOp = null;
      _shouldResetDisplay = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    const lightGray = Color(0xFFA5A5A5);
    const darkGray = Color(0xFF333333);
    const iosOrange = Color(0xFFFF9F0A);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      CupertinoIcons.chevron_back,
                      color: iosOrange,
                      size: 24,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (_history.isNotEmpty)
                        Text(
                          _history,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _display,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 78,
                            fontWeight: FontWeight.w300,
                            letterSpacing: -1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _buildRow([
                _CalcKey(
                  label: 'AC',
                  bg: lightGray,
                  fg: Colors.black,
                  onTap: _onClear,
                ),
                _CalcKey(
                  label: '+/-',
                  bg: lightGray,
                  fg: Colors.black,
                  onTap: _onToggleSign,
                ),
                _CalcKey(
                  label: '%',
                  bg: lightGray,
                  fg: Colors.black,
                  onTap: _onPercent,
                ),
                _CalcKey(
                  label: '÷',
                  bg: _pendingOp == '÷' ? Colors.white : iosOrange,
                  fg: _pendingOp == '÷' ? iosOrange : Colors.white,
                  onTap: () => _onOperator('÷'),
                ),
              ]),
              const SizedBox(height: 12),
              _buildRow([
                _CalcKey(label: '7', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('7')),
                _CalcKey(label: '8', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('8')),
                _CalcKey(label: '9', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('9')),
                _CalcKey(
                  label: '×',
                  bg: _pendingOp == '×' ? Colors.white : iosOrange,
                  fg: _pendingOp == '×' ? iosOrange : Colors.white,
                  onTap: () => _onOperator('×'),
                ),
              ]),
              const SizedBox(height: 12),
              _buildRow([
                _CalcKey(label: '4', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('4')),
                _CalcKey(label: '5', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('5')),
                _CalcKey(label: '6', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('6')),
                _CalcKey(
                  label: '-',
                  bg: _pendingOp == '-' ? Colors.white : iosOrange,
                  fg: _pendingOp == '-' ? iosOrange : Colors.white,
                  onTap: () => _onOperator('-'),
                ),
              ]),
              const SizedBox(height: 12),
              _buildRow([
                _CalcKey(label: '1', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('1')),
                _CalcKey(label: '2', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('2')),
                _CalcKey(label: '3', bg: darkGray, fg: Colors.white, onTap: () => _onDigit('3')),
                _CalcKey(
                  label: '+',
                  bg: _pendingOp == '+' ? Colors.white : iosOrange,
                  fg: _pendingOp == '+' ? iosOrange : Colors.white,
                  onTap: () => _onOperator('+'),
                ),
              ]),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _CalcKey(
                        label: '0',
                        bg: darkGray,
                        fg: Colors.white,
                        isWide: true,
                        onTap: () => _onDigit('0'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _CalcKey(
                        label: '.',
                        bg: darkGray,
                        fg: Colors.white,
                        onTap: () => _onDigit('.'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _CalcKey(
                      label: '=',
                      bg: iosOrange,
                      fg: Colors.white,
                      onTap: _onEquals,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(List<Widget> keys) {
    return Row(
      children: [
        for (var i = 0; i < keys.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == keys.length - 1 ? 0 : 12),
              child: keys[i],
            ),
          ),
      ],
    );
  }
}

class _CalcKey extends StatefulWidget {
  final String label;
  final Color bg;
  final Color fg;
  final bool isWide;
  final VoidCallback onTap;

  const _CalcKey({
    required this.label,
    required this.bg,
    required this.fg,
    this.isWide = false,
    required this.onTap,
  });

  @override
  State<_CalcKey> createState() => _CalcKeyState();
}

class _CalcKeyState extends State<_CalcKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: Container(
          height: 76,
          padding: EdgeInsets.only(left: widget.isWide ? 30 : 0),
          decoration: BoxDecoration(
            color: widget.bg,
            borderRadius: BorderRadius.circular(38),
          ),
          alignment: widget.isWide ? Alignment.centerLeft : Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.fg,
              fontSize: widget.label.length > 2 ? 26 : 32,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
