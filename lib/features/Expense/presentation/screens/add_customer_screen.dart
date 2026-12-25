import 'package:dart_either/dart_either.dart';
import 'package:expense_app/core/error/failures.dart';
import 'package:expense_app/core/widgets/app_text_fiield.dart';
import 'package:expense_app/features/Expense/domain/enitty/customer_entity.dart';
import 'package:expense_app/features/Expense/presentation/providers/customer_notifier.dart';
import 'package:expense_app/features/Expense/providers/usecase_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Works in two modes: 
/// - Add:  `AddCustomerScreen()`                   -> empty fields
/// - Edit: `AddCustomerScreen(customer: customer)` -> fields pre-filled
class AddCustomerScreen extends ConsumerStatefulWidget {
  final CustomerEntity? customer;

  const AddCustomerScreen({super.key, this.customer});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  final _formKey = GlobalKey<FormState>();

  bool _isSaving = false;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    // Add mode: c is null, so every field starts blank.
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _phoneCtrl = TextEditingController(text: c?.mobile ?? '');
    _addressCtrl = TextEditingController(text: c?.address ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose(); // always last
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    final name = _nameCtrl.text.trim();
    final mobile = _phoneCtrl.text.trim();
    final address = _addressCtrl.text.trim();

    final Either<Failure, dynamic> result;

    if (_isEditing) {
      result = await ref.read(updateCustomerUsecaseProvider)(
        widget.customer!.copyWith(
          name: name,
          mobile: mobile,
          address: address,
        ),
      );
    } else {
      result = await ref.read(addCustomerUsecaseProvider)(
        name: name,
        address: address,
        mobile: mobile,
      );
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    final failure = result.fold(ifLeft: (f) => f, ifRight: (_) => null);

    if (failure != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(failure.message),
          ),
        );
      return;
    }

    ref.invalidate(customerListProvider);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            _isEditing ? 'Customer updated' : 'Customer added',
          ),
        ),
      );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Customer' : 'Add Customer'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _nameCtrl,
                  labelText: 'Name',
                  keyboardType: TextInputType.name,
                  prefixIcon: const Icon(Icons.person),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phoneCtrl,
                  labelText: 'Mobile',
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Icon(Icons.phone_android),
                  // Digits only, and the user cannot type more than 10.
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isEmpty) return null; // mobile is optional
                    if (v.length != 10) {
                      return 'Phone number must be 10 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _addressCtrl,
                  labelText: 'Address',
                  keyboardType: TextInputType.streetAddress,
                  prefixIcon: const Icon(Icons.location_on),
                  validator: (value) {
                    final v = value?.trim() ?? '';
                    if (v.isNotEmpty && v.length < 3) {
                      return 'Invalid address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _submit,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(_isEditing ? Icons.save : Icons.add),
                    label: Text(_isEditing ? 'Save changes' : 'Add customer'),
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