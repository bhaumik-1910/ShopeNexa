import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/errors/app_exception.dart';
import 'package:shopnexa/data/models/coupon_model.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:uuid/uuid.dart';
import 'package:shopnexa/core/routes/route_names.dart';

class AddEditCouponScreen extends ConsumerStatefulWidget {
  final String? couponId;
  const AddEditCouponScreen({super.key, this.couponId});

  @override
  ConsumerState<AddEditCouponScreen> createState() => _AddEditCouponScreenState();
}

class _AddEditCouponScreenState extends ConsumerState<AddEditCouponScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _minOrderCtrl = TextEditingController();
  final _maxDiscountCtrl = TextEditingController();
  final _usageLimitCtrl = TextEditingController();

  String _discountType = 'percentage';
  DateTime _expiryDate = DateTime.now().add(const Duration(days: 30));
  bool _isActive = true;
  bool _isLoading = false;
  String? _error;

  bool get isEditing => widget.couponId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) _loadCoupon();
  }

  Future<void> _loadCoupon() async {
    // Load existing coupon for editing
    try {
      final coupon = await ref.read(couponServiceProvider).getCouponById(widget.couponId!);
      if (coupon == null || !mounted) return;
      setState(() {
        _codeCtrl.text = coupon.code;
        _descCtrl.text = coupon.description;
        _valueCtrl.text = coupon.discountValue.toString();
        _minOrderCtrl.text = coupon.minimumOrderAmount.toString();
        _maxDiscountCtrl.text = coupon.maximumDiscount?.toString() ?? '';
        _usageLimitCtrl.text = coupon.usageLimit.toString();
        _discountType = coupon.discountType;
        _expiryDate = coupon.expiryDate;
        _isActive = coupon.isActive;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [_codeCtrl, _descCtrl, _valueCtrl, _minOrderCtrl, _maxDiscountCtrl, _usageLimitCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _error = null; });

    try {
      final couponId = isEditing ? widget.couponId! : const Uuid().v4();
      final coupon = CouponModel(
        id: couponId,
        code: _codeCtrl.text.trim().toUpperCase(),
        description: _descCtrl.text.trim(),
        discountType: _discountType,
        discountValue: double.tryParse(_valueCtrl.text) ?? 0,
        minimumOrderAmount: double.tryParse(_minOrderCtrl.text) ?? 0,
        maximumDiscount: _maxDiscountCtrl.text.trim().isNotEmpty
            ? double.tryParse(_maxDiscountCtrl.text)
            : null,
        startDate: DateTime.now(),
        expiryDate: _expiryDate,
        usageLimit: int.tryParse(_usageLimitCtrl.text) ?? 100,
        usageCount: 0,
        isActive: _isActive,
        createdAt: DateTime.now(),
      );

      if (isEditing) {
        await ref.read(couponServiceProvider).updateCoupon(coupon);
      } else {
        await ref.read(couponServiceProvider).createCoupon(coupon);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text(isEditing ? 'Coupon updated!' : 'Coupon created successfully!'),
          ),
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.adminCoupons);
        }
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() { _error = e.message; _isLoading = false; });
      }
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('There is nothing to pop')) {
          context.go(RouteNames.adminCoupons);
        } else {
          setState(() { _error = e.toString(); _isLoading = false; });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.adminCoupons);
            }
          },
        ),
        title: Text(isEditing ? 'Edit Coupon' : 'Add Coupon'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                ),

              AuthTextField(controller: _codeCtrl, label: 'Coupon Code',
                  hint: 'SAVE20', prefixIcon: Icons.confirmation_number_outlined,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) => v == null || v.trim().length < 3 ? 'Min 3 chars' : null,
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              AuthTextField(controller: _descCtrl, label: 'Description',
                  hint: 'Get 20% off on your order', prefixIcon: Icons.description_outlined,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 20),

              Text('Discount Type', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: ['percentage', 'flat'].map((type) => Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _discountType = type),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _discountType == type
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        border: Border.all(
                          color: _discountType == type ? AppColors.primary : AppColors.grey300,
                          width: _discountType == type ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        type == 'percentage' ? 'Percentage (%)' : 'Flat Amount (₹)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _discountType == type ? AppColors.primary : null,
                          fontWeight: _discountType == type ? FontWeight.w700 : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: AuthTextField(
                      controller: _valueCtrl,
                      label: _discountType == 'percentage' ? 'Discount %' : 'Discount ₹',
                      hint: _discountType == 'percentage' ? '20' : '100',
                      prefixIcon: _discountType == 'percentage' ? Icons.percent : Icons.currency_rupee,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null) return 'Enter a valid number';
                        if (_discountType == 'percentage' && n > 100) return 'Max 100%';
                        return null;
                      },
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  if (_discountType == 'percentage') ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: AuthTextField(
                        controller: _maxDiscountCtrl,
                        label: 'Max Discount ₹',
                        hint: '500',
                        prefixIcon: Icons.currency_rupee,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AuthTextField(
                      controller: _minOrderCtrl,
                      label: 'Min Order ₹',
                      hint: '499',
                      prefixIcon: Icons.shopping_cart_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) => double.tryParse(v ?? '') == null ? 'Required' : null,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AuthTextField(
                      controller: _usageLimitCtrl,
                      label: 'Usage Limit',
                      hint: '100',
                      prefixIcon: Icons.how_to_vote_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) => int.tryParse(v ?? '') == null ? 'Required' : null,
                      textInputAction: TextInputAction.done,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Expiry
              Text('Expiry Date', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.grey300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: AppColors.grey400, size: 18),
                      const SizedBox(width: 10),
                      Text(AppFormatters.formatDate(_expiryDate),
                          style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              SwitchListTile(
                title: const Text('Active'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(isEditing ? 'Update Coupon' : 'Create Coupon',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
