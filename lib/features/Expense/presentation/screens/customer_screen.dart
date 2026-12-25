import 'package:expense_app/core/constants/app_constants.dart';
import 'package:expense_app/features/Expense/data/mapper/customer_summary_toCustomer_entity.dart';
import 'package:expense_app/features/Expense/presentation/providers/customer_notifier.dart';
import 'package:expense_app/features/Expense/presentation/state/customer_state.dart';
import 'package:expense_app/features/Expense/presentation/widgets/customer_card_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CustomerScreen extends ConsumerWidget {
  const CustomerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customerListProvider);
    final notifier = ref.read(customerListProvider.notifier);
    final theme = Theme.of(context);

    ref.listen(customerListProvider, (prev, next) {
      if (next.message.isNotEmpty && next.message != prev?.message) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text(next.message),
            ),
          );
      }
    });

    return PopScope(
      canPop: !state.isSelecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) notifier.clearSelection();
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: state.isSelecting
            ? _SelectionAppBar(
                count: state.selectedIds.length,
                onClose: notifier.clearSelection,
                onSelectAll: notifier.selectAll,
                onEdit: state.selectedIds.length == 1
                    ? () {
                        final id = state.selectedIds.first;
                        final customer =
                            state.customers.firstWhere((c) => c.id == id);
                        notifier.clearSelection();
                        _openEdit(context, customer.toCustomerEntity());
                      }
                    : null,
                onDelete: () => _confirmDelete(context, ref),
              )
            : AppBar(
                title: Text(
                  'Customers',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                centerTitle: false,
                backgroundColor: theme.colorScheme.surfaceContainerLowest,
                surfaceTintColor: Colors.transparent,
              ),
        floatingActionButton: state.isSelecting
            ? null
            : FloatingActionButton.extended(
                onPressed: () => context.push(AppConstants.addCustomer),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Add customer'),
              ),
        body: Column(
          children: [
            _CustomerSearchField(onChanged: notifier.searchCustomer),
            Expanded(
              child: _buildBody(context, ref, state, notifier),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    CustomerState state,
    CustomerNotifier notifier,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.customers.isEmpty) {
      return const _EmptyState();
    }

    return RefreshIndicator(
      onRefresh: () => notifier.loadCustomers(),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: state.customers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final customer = state.customers[index];
          final selected = state.selectedIds.contains(customer.id);

          return CustomerCard(
            customer: customer,
            isSelected: selected,
            isSelecting: state.isSelecting,
            onTap: () {
              if (state.isSelecting) {
                notifier.toggleSelection(customer.id);
              } else {
                context.push(AppConstants.customerDetail,
                    extra: {'customerId': customer.id});
              }
            },
            onLongPress: () => notifier.toggleSelection(customer.id),
            onEdit: () => _openEdit(context, customer.toCustomerEntity()),
            onDelete: () {
              notifier.toggleSelection(customer.id);
              _confirmDelete(context, ref);
            },
          );
        },
      ),
    );
  }

  void _openEdit(BuildContext context, Object customer) {
    // Adjust to your router. The edit screen receives the customer via `extra`.
    context.push(AppConstants.addCustomer, extra: customer);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final notifier = ref.read(customerListProvider.notifier);
    final count = ref.read(customerListProvider).selectedIds.length;
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_outline,
          color: Theme.of(ctx).colorScheme.error,
          size: 32,
        ),
        title: Text('Delete $count customer${count > 1 ? 's' : ''}?'),
        content: const Text(
          'Their expenses will also be deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      // Cancelled: leave selection mode if it was started from the item menu.
      if (count == 1) notifier.clearSelection();
      return;
    }

    final ok = await notifier.deleteSelected();

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            ok ? 'Deleted successfully' : 'Could not delete. Please try again.',
          ),
        ),
      );
  }
}

class _SelectionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int count;
  final VoidCallback onClose;
  final VoidCallback onSelectAll;
  final VoidCallback? onEdit;
  final VoidCallback onDelete;

  const _SelectionAppBar({
    required this.count,
    required this.onClose,
    required this.onSelectAll,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Cancel selection',
        onPressed: onClose,
      ),
      title: Text(
        '$count selected',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      actions: [
        if (onEdit != null)
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit',
            onPressed: onEdit,
          ),
        IconButton(
          icon: const Icon(Icons.select_all),
          tooltip: 'Select all',
          onPressed: onSelectAll,
        ),
        IconButton(
          icon: Icon(Icons.delete_outline, color: scheme.error),
          tooltip: 'Delete',
          onPressed: onDelete,
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

class _CustomerSearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _CustomerSearchField({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: SearchBar(
        hintText: 'Search customers',
        leading: const Icon(Icons.search),
        elevation: const WidgetStatePropertyAll(0),
        backgroundColor: WidgetStatePropertyAll(
          Theme.of(context).colorScheme.surfaceContainerHigh,
        ),
        constraints: const BoxConstraints(minHeight: 48),
        onChanged: onChanged,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text('No customers found', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Tap "Add customer" to create one.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
