import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/arabic_number_input_formatter.dart';
import '../../domain/entities/pricing_item.dart';
import 'package:rawnaq/core/utils/arabic_number_transformer.dart';

class PricingTableRow extends StatefulWidget {
  final PricingItem item;
  final VoidCallback? onDelete;
  final ValueChanged<PricingItem>? onChanged;
  final VoidCallback?
  onFieldCompleted; // Called when user finishes editing (blur or submit)
  final VoidCallback? onSubmitted; // Called only when user presses Enter/submit
  final bool isNewRow;
  final FocusNode? firstFieldFocusNode;
  final bool showFinancials;

  const PricingTableRow({
    super.key,
    required this.item,
    this.onDelete,
    this.onChanged,
    this.onFieldCompleted,
    this.onSubmitted,
    this.isNewRow = false,
    this.firstFieldFocusNode,
    this.showFinancials = true,
  });

  @override
  State<PricingTableRow> createState() => _PricingTableRowState();
}

class _PricingTableRowState extends State<PricingTableRow> {
  late TextEditingController _descriptionController;
  late TextEditingController _quantityController;
  late TextEditingController _unitPriceController;
  late TextEditingController _totalController;
  late FocusNode _descriptionFocusNode;
  late FocusNode _quantityFocusNode;
  late FocusNode _unitPriceFocusNode;
  late FocusNode _totalFocusNode;
  bool _isUnitPriceMode =
      false; // false = direct total input, true = quantity × unitPrice
  DateTime? _lastTapTime;
  int _tapCount = 0;
  bool _hadFieldFocus = false;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(
      text: ArabicNumberTransformer.transform(widget.item.description),
    );
    _quantityController = TextEditingController(
      text: widget.item.quantity?.toString() ?? '',
    );
    _unitPriceController = TextEditingController(
      text: widget.item.unitPrice?.toString() ?? '',
    );
    _totalController = TextEditingController(
      text: widget.item.total > 0 ? widget.item.total.toStringAsFixed(3) : '',
    );
    _descriptionFocusNode = widget.firstFieldFocusNode ?? FocusNode();
    _quantityFocusNode = FocusNode();
    _unitPriceFocusNode = FocusNode();
    _totalFocusNode = FocusNode();
    for (final node in _fieldFocusNodes) {
      node.addListener(_handleFieldFocusChange);
    }
    _isUnitPriceMode =
        widget.item.costType == 'UNIT_BASED' ||
        (widget.item.quantity != null && widget.item.unitPrice != null);
  }

  List<FocusNode> get _fieldFocusNodes => [
    _descriptionFocusNode,
    _quantityFocusNode,
    _unitPriceFocusNode,
    _totalFocusNode,
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    _quantityController.dispose();
    _unitPriceController.dispose();
    _totalController.dispose();
    for (final node in _fieldFocusNodes) {
      node.removeListener(_handleFieldFocusChange);
    }
    if (widget.firstFieldFocusNode == null) {
      _descriptionFocusNode.dispose();
    }
    _quantityFocusNode.dispose();
    _unitPriceFocusNode.dispose();
    _totalFocusNode.dispose();
    super.dispose();
  }

  void _prepareNumericKeyboard(PointerDownEvent event) {
    final platform = Theme.of(context).platform;
    if (kIsWeb ||
        (platform != TargetPlatform.android &&
            platform != TargetPlatform.iOS) ||
        !_descriptionFocusNode.hasFocus) {
      return;
    }

    // Close the alphabetic keyboard before the cost field opens its input
    // connection. The cost field's own tap still controls focus and selection.
    _descriptionFocusNode.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
  }

  void _handleFieldFocusChange() {
    final hasAnyFocus = _fieldFocusNodes.any((node) => node.hasFocus);
    if (hasAnyFocus) {
      _hadFieldFocus = true;
      return;
    }

    if (!_hadFieldFocus) return;
    _hadFieldFocus = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _fieldFocusNodes.any((node) => node.hasFocus)) return;
      widget.onFieldCompleted?.call();
    });
  }

  void _updateTotal() {
    if (_isUnitPriceMode) {
      // Calculate from quantity × unitPrice
      final quantity = double.tryParse(_quantityController.text) ?? 0.0;
      final unitPrice = double.tryParse(_unitPriceController.text) ?? 0.0;
      final total = quantity * unitPrice;
      _totalController.text = total > 0 ? total.toStringAsFixed(3) : '';

      if (widget.onChanged != null) {
        widget.onChanged!(
          PricingItem(
            id: widget.item.id,
            description: _descriptionController.text,
            quantity: quantity > 0 ? quantity : null,
            unitPrice: unitPrice > 0 ? unitPrice : null,
            total: total,
            costType: 'UNIT_BASED',
          ),
        );
      }
    } else {
      // Direct total input
      final total = double.tryParse(_totalController.text) ?? 0.0;

      if (widget.onChanged != null) {
        widget.onChanged!(
          PricingItem(
            id: widget.item.id,
            description: _descriptionController.text,
            quantity: null,
            unitPrice: null,
            total: total,
            costType: 'TOTAL',
          ),
        );
      }
    }
  }

  void _handleTripleTap() {
    final now = DateTime.now();
    if (_lastTapTime == null ||
        now.difference(_lastTapTime!) > const Duration(milliseconds: 400)) {
      _tapCount = 1;
    } else {
      _tapCount++;
    }
    _lastTapTime = now;

    if (_tapCount == 3) {
      _tapCount = 0;
      // Toggle between direct total input and unit price mode
      setState(() {
        _isUnitPriceMode = !_isUnitPriceMode;
        if (_isUnitPriceMode) {
          // Switching to unit price mode - initialize if empty
          if (_quantityController.text.isEmpty &&
              widget.item.quantity != null) {
            _quantityController.text = widget.item.quantity.toString();
          }
          if (_unitPriceController.text.isEmpty &&
              widget.item.unitPrice != null) {
            _unitPriceController.text = widget.item.unitPrice.toString();
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        final description = TextField(
          inputFormatters: const [ArabicNumberInputFormatter()],
          controller: _descriptionController,
          focusNode: _descriptionFocusNode,
          maxLines: compact ? null : 1,
          textInputAction: TextInputAction.done,
          style: AppTextStyles.of(context).bodyMedium.copyWith(
            color: AppColors.of(context).textPrimary,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: '-',
            hintStyle: TextStyle(
              color: AppColors.of(context).textPrimary.withOpacity(0.5),
              fontSize: 14,
            ),
            contentPadding: EdgeInsets.zero,
            filled: false,
          ),
          onChanged: (_) {
            if (widget.onChanged != null) {
              _updateTotal();
            }
          },
          onEditingComplete: () {
            widget.onFieldCompleted?.call();
          },
          onSubmitted: (_) {
            widget.onSubmitted?.call();
          },
        );
        final costFields = !widget.showFinancials
            ? const SizedBox.shrink()
            : _isUnitPriceMode
            ? Row(
                children: [
                  // Quantity input
                  Expanded(
                    child: TextField(
                      controller: _quantityController,
                      focusNode: _quantityFocusNode,
                      textInputAction: TextInputAction.done,
                      hintLocales: const [Locale('en')],
                      textDirection: TextDirection.ltr,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        ArabicNumberInputFormatter.decimal(),
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      style: AppTextStyles.of(context).bodyMedium.copyWith(
                        color: AppColors.of(context).textPrimary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(4),
                          borderSide: BorderSide(
                            color: AppColors.of(context).primary,
                          ),
                        ),
                        hintText: '-',
                        hintStyle: TextStyle(
                          color: AppColors.of(context).textMuted,
                          fontSize: 18,
                        ),
                        contentPadding: EdgeInsets.zero,
                        filled: false,
                      ),
                      onChanged: (_) => _updateTotal(),
                      onEditingComplete: () {
                        widget.onFieldCompleted?.call();
                      },
                      onSubmitted: (_) {
                        widget.onSubmitted?.call();
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '×',
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Unit price input
                  Expanded(
                    child: TextField(
                      controller: _unitPriceController,
                      focusNode: _unitPriceFocusNode,
                      textInputAction: TextInputAction.done,
                      hintLocales: const [Locale('en')],
                      textDirection: TextDirection.ltr,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        ArabicNumberInputFormatter.decimal(),
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d*'),
                        ),
                      ],
                      style: AppTextStyles.of(context).bodyMedium.copyWith(
                        color: AppColors.of(context).textPrimary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: '-',
                        hintStyle: TextStyle(
                          color: AppColors.of(context).textMuted,
                          fontSize: 14,
                        ),
                        contentPadding: EdgeInsets.zero,
                        filled: false,
                      ),
                      onChanged: (_) => _updateTotal(),
                      onEditingComplete: () {
                        widget.onFieldCompleted?.call();
                      },
                      onSubmitted: (_) {
                        widget.onSubmitted?.call();
                      },
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '=',
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Total display (read-only, calculated)
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: AppColors.of(context).surfaceColor,
                        border: Border.all(color: AppColors.of(context).border),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            ArabicNumberTransformer.transform(
                              widget.item.total > 0
                                  ? widget.item.total.toStringAsFixed(3)
                                  : '-',
                            ),
                            style: AppTextStyles.of(context).bodyMedium
                                .copyWith(
                                  color: AppColors.of(context).textPrimary,
                                  fontSize: 13,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '=',
                    style: TextStyle(
                      color: AppColors.of(context).textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),

                  Expanded(
                    child: GestureDetector(
                      onTap: _handleTripleTap,
                      child: TextField(
                        controller: _totalController,
                        focusNode: _totalFocusNode,
                        textInputAction: TextInputAction.done,
                        hintLocales: const [Locale('en')],
                        textDirection: TextDirection.ltr,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          ArabicNumberInputFormatter.decimal(),
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d*'),
                          ),
                        ],
                        style: AppTextStyles.of(context).bodyMedium.copyWith(
                          color: AppColors.of(context).textPrimary,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: '-',
                          hintStyle: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.of(context).textMuted,
                                fontSize: 18,
                              ),
                          contentPadding: EdgeInsets.zero,
                          filled: false,
                        ),
                        onChanged: (_) => _updateTotal(),
                        onEditingComplete: () {
                          widget.onFieldCompleted?.call();
                        },
                        onSubmitted: (_) {
                          widget.onSubmitted?.call();
                        },
                      ),
                    ),
                  ),
                ],
              );
        final cost = Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _prepareNumericKeyboard,
          child: costFields,
        );
        final deleteButton = SizedBox(
          width: 36,
          height: 36,
          child: IconButton(
            onPressed: widget.onDelete,
            icon: Icon(
              Icons.delete_outline,
              color: AppColors.of(context).delete,
              size: 20,
            ),
            padding: EdgeInsets.zero,
          ),
        );

        return GestureDetector(
          onTap: _handleTripleTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            constraints: const BoxConstraints(minHeight: 60.5),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: AppColors.of(context).surfaceColor.withValues(alpha: 0.3),
            ),
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      description,
                      if (widget.showFinancials || widget.onDelete != null)
                        Row(
                          children: [
                            Expanded(child: cost),
                            if (widget.onDelete != null) deleteButton,
                          ],
                        ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 2, child: description),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: cost),
                      if (widget.onDelete != null) deleteButton,
                    ],
                  ),
          ),
        );
      },
    );
  }
}
