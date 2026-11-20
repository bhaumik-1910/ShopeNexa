import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/validators.dart';
import '../../../../data/models/address_model.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../features/auth/presentation/widgets/auth_text_field.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../providers/checkout_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';

class AddAddressScreen extends ConsumerStatefulWidget {
  final AddressModel? existingAddress;
  final String? addressId;
  const AddAddressScreen({super.key, this.existingAddress, this.addressId});

  @override
  ConsumerState<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _line1Ctrl;
  late final TextEditingController _line2Ctrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _pincodeCtrl;
  String _addressType = 'home';
  bool _isDefault = false;
  bool _isLoading = false;
  AddressModel? _existingAddress;

  bool get isEditing => _existingAddress != null;

  @override
  void initState() {
    super.initState();
    AddressModel? a = widget.existingAddress;
    if (a == null && widget.addressId != null) {
      final localUser = ref.read(localUserSessionProvider);
      final userId = (localUser != null && localUser.uid.isNotEmpty)
          ? localUser.uid
          : (FirebaseAuth.instance.currentUser?.uid ?? 'guest');
      final list = ref.read(addressServiceProvider).getLocalAddresses(userId);
      a = list.where((x) => x.id == widget.addressId).firstOrNull;
    }
    _existingAddress = a;

    _nameCtrl = TextEditingController(text: a?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: a?.phone ?? '');
    _line1Ctrl = TextEditingController(text: a?.addressLine1 ?? '');
    _line2Ctrl = TextEditingController(text: a?.addressLine2 ?? '');
    _cityCtrl = TextEditingController(text: a?.city ?? '');
    _stateCtrl = TextEditingController(text: a?.state ?? '');
    _pincodeCtrl = TextEditingController(text: a?.pincode ?? '');
    _addressType = a?.addressType ?? 'home';
    _isDefault = a?.isDefault ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _phoneCtrl, _line1Ctrl, _line2Ctrl,
      _cityCtrl, _stateCtrl, _pincodeCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final localUser = ref.read(localUserSessionProvider);
      final userId = (localUser != null && localUser.uid.isNotEmpty)
          ? localUser.uid
          : (FirebaseAuth.instance.currentUser?.uid ?? 'guest');
      final address = AddressModel(
        id: _existingAddress?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        addressLine1: _line1Ctrl.text.trim(),
        addressLine2: _line2Ctrl.text.trim().isEmpty
            ? null
            : _line2Ctrl.text.trim(),
        city: _cityCtrl.text.trim(),
        state: _stateCtrl.text.trim(),
        pincode: _pincodeCtrl.text.trim(),
        country: 'India',
        addressType: _addressType,
        isDefault: _isDefault,
        createdAt: _existingAddress?.createdAt ?? DateTime.now(),
      );

      if (isEditing) {
        await ref.read(addressServiceProvider).updateAddress(userId, address);
      } else {
        await ref.read(addressServiceProvider).addAddress(userId, address);
      }

      // Immediately select this address for checkout
      ref.read(checkoutProvider.notifier).setAddress(address);

      if (mounted) {
        setState(() => _isLoading = false);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.addressSelection);
        }
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (context.canPop()) {
          context.pop();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Address' : 'Add New Address'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Address type chips
              Text('Address Type',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(
                children: ['home', 'work', 'other'].map((type) {
                  final isSelected = _addressType == type;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ChoiceChip(
                      label: Text(
                        type[0].toUpperCase() + type.substring(1),
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppColors.grey800,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.grey100,
                      checkmarkColor: Colors.white,
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.grey300,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onSelected: (selected) {
                        if (selected) setState(() => _addressType = type);
                      },
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              AuthTextField(
                controller: _nameCtrl,
                label: 'Full Name',
                hint: 'Enter full name',
                prefixIcon: Icons.person_outline,
                validator: Validators.validateFullName,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _phoneCtrl,
                label: 'Phone Number',
                hint: 'Enter 10-digit mobile number',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                validator: Validators.validatePhone,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _line1Ctrl,
                label: 'Address Line 1',
                hint: 'Flat, House no., Building, Street',
                prefixIcon: Icons.location_on_outlined,
                validator: (v) => v == null || v.trim().length < 5
                    ? 'Please enter a valid address'
                    : null,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _line2Ctrl,
                label: 'Address Line 2 (Optional)',
                hint: 'Area, Colony, Landmark',
                prefixIcon: Icons.location_on_outlined,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AuthTextField(
                      controller: _cityCtrl,
                      label: 'City',
                      hint: 'Enter city',
                      prefixIcon: Icons.location_city_outlined,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Required'
                          : null,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AuthTextField(
                      controller: _stateCtrl,
                      label: 'State',
                      hint: 'Enter state',
                      prefixIcon: Icons.map_outlined,
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Required'
                          : null,
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _pincodeCtrl,
                label: 'Pincode',
                hint: 'Enter 6-digit pincode',
                prefixIcon: Icons.pin_drop_outlined,
                keyboardType: TextInputType.number,
                validator: (v) => v == null || v.trim().length != 6
                    ? 'Enter a valid 6-digit pincode'
                    : null,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
                title: const Text('Set as default address'),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(isEditing ? 'Update Address' : 'Save Address',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
