import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_colors.dart';
import 'package:shaxsiy_advokat_v2/core/constants/app_layout.dart';

class OtpPinInput extends StatefulWidget {
  const OtpPinInput({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.enabled = true,
  });

  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  State<OtpPinInput> createState() => OtpPinInputState();
}

class OtpPinInputState extends State<OtpPinInput> {
  static const int _pinLength = 6;

  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_pinLength, (_) => TextEditingController());
    _focusNodes = List.generate(_pinLength, (_) => FocusNode());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.enabled) {
        _focusNodes.first.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant OtpPinInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    final activeIndex = _focusNodes.indexWhere((node) => node.hasFocus);
    if (activeIndex >= 0 && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focusNodes[activeIndex].requestFocus();
        }
      });
    } else if (widget.enabled && !oldWidget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focusNodes[_firstEmptyIndex()].requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  int _firstEmptyIndex() {
    for (var i = 0; i < _pinLength; i++) {
      if (_controllers[i].text.isEmpty) return i;
    }
    return _pinLength - 1;
  }

  String get _code => _controllers.map((controller) => controller.text).join();

  void clear() {
    for (final controller in _controllers) {
      controller.clear();
    }
    widget.onChanged?.call('');
    _focusNodes.first.requestFocus();
  }

  void _notifyChanged() {
    final code = _code;
    widget.onChanged?.call(code);
    if (code.length == _pinLength) {
      widget.onCompleted(code);
    }
  }

  void _onDigitChanged(int index, String value) {
    if (!widget.enabled) return;

    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 1) {
      _applyDigits(digits, startIndex: index);
      return;
    }

    if (digits.isEmpty) {
      _notifyChanged();
      return;
    }

    _notifyChanged();

    if (index < _pinLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }
  }

  KeyEventResult _onKeyEvent(int index, KeyEvent event) {
    if (event is! KeyDownEvent || !widget.enabled) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      _notifyChanged();
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _applyDigits(String digits, {required int startIndex}) {
    var cursor = startIndex;
    for (final digit in digits.split('')) {
      if (cursor >= _pinLength) break;
      _controllers[cursor].text = digit;
      cursor++;
    }

    _notifyChanged();

    if (cursor >= _pinLength) {
      _focusNodes.last.unfocus();
      return;
    }

    _focusNodes[cursor].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_pinLength, _buildPinField),
    );
  }

  Widget _buildPinField(int index) {
    return SizedBox(
      width: 48,
      height: 58,
      child: Focus(
        onKeyEvent: (node, event) => _onKeyEvent(index, event),
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          enabled: widget.enabled,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          autofocus: index == 0 && widget.enabled,
          showCursor: false,
          enableInteractiveSelection: false,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: const TextStyle(
            color: AppColors.burgundy,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
          decoration: InputDecoration(
            counterText: '',
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppLayout.borderRadius),
              borderSide: BorderSide(
                color: AppColors.burgundy.withValues(alpha: 0.15),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppLayout.borderRadius),
              borderSide: BorderSide(
                color: AppColors.burgundy.withValues(alpha: 0.15),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppLayout.borderRadius),
              borderSide: const BorderSide(
                color: AppColors.burgundy,
                width: 1.5,
              ),
            ),
          ),
          onChanged: (value) => _onDigitChanged(index, value),
          onTap: () {
            if (!widget.enabled) return;
            _focusNodes[index].requestFocus();
          },
        ),
      ),
    );
  }
}
