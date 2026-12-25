import 'package:expense_app/features/Expense/domain/enitty/expense_entity.dart';
import 'package:expense_app/features/Expense/presentation/providers/customer_notifier.dart';
import 'package:expense_app/features/Expense/presentation/providers/expense_notifier.dart';
import 'package:expense_app/features/Expense/presentation/screens/add_expense_screen.dart';
import 'package:expense_app/features/Expense/presentation/widgets/customer_pdf_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  final String customerId;

  const CustomerDetailScreen({
    super.key,
    required this.customerId,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _CustomerDetailScreen();
}

class _CustomerDetailScreen extends ConsumerState<CustomerDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(expenseListProvider.notifier)
          .loadExpense(customerId: widget.customerId);
    });
  }

  // ------------------------------------------------------------
  // Actions
  // ------------------------------------------------------------

  Future<void> _callNumber(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      _snack('Could not open the dialer');
    }
  }

  Future<void> _copyNumber(String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (mounted) _snack('Number copied');
  }

  void _onEditTransaction(ExpenseEntity expense) {
    context.push(
      '/add-expense/${widget.customerId}',
      extra: expense, // Can be null
    );
    // TODO: open the edit transaction screen and connect the update provider.
  }

  Future<void> _onDeleteTransaction(ExpenseEntity expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_outline, color: scheme.error, size: 30),
          title: const Text('Delete transaction?'),
          content: const Text('This transaction will be removed permanently.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(expenseListProvider.notifier)
        .deleteExpense(expense.id, widget.customerId);

    if (success) {
      ref.invalidate(customerListProvider);
    }

    // TODO: call the delete transaction provider here.
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  // ------------------------------------------------------------
  // Build
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Watch only the required customer.
    final customer = ref.watch(
      customerListProvider.select(
        (state) => state.customers
            .where((customer) => customer.id == widget.customerId)
            .firstOrNull,
      ),
    );

    final expenses = ref.watch(
      expenseListProvider.select(
        (state) => state.expenses
            .where((expense) => expense.customerId == widget.customerId)
            .toList(),
      ),
    );

    if (customer == null) {
      return Scaffold(
        backgroundColor: scheme.surfaceContainerLowest,
        appBar: _buildAppBar(theme),
        body: Center(
          child: Text(
            'Customer not found',
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final String phone = '${customer.phone ?? ''}'.trim();
    final String address = '${customer.address ?? ''}'.trim();

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: _buildAppBar(
        theme,
        actions: [
          CustomerPdfButton(
            name: customer.name,
            phone: phone,
            address: address,
            totalReceived: customer.totalInAmount.toDouble(),
            totalGiven: customer.totalOutAmount.toDouble(),
            expenses: expenses,
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileCard(
                    name: customer.name,
                    phone: phone,
                    address: address,
                    onCall: phone.isEmpty ? null : () => _callNumber(phone),
                    onCopy: phone.isEmpty ? null : () => _copyNumber(phone),
                  ),
                  const SizedBox(height: 14),
                  _SummaryCard(
                    totalReceived: customer.totalInAmount.toDouble(),
                    totalGiven: customer.totalOutAmount.toDouble(),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Text(
                        'Transactions',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${expenses.length} total',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
          if (expenses.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyExpenses(),
            )
          else
            SliverPadding(
              // Extra bottom space so the last card is not hidden by the button.
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
              sliver: SliverList.separated(
                itemCount: expenses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final expense = expenses[index];
                  return _TransactionTile(
                    expense: expense,
                    onEdit: () => _onEditTransaction(expense),
                    onDelete: () => _onDeleteTransaction(expense),
                  );
                },
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        elevation: 2,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        onPressed: () {
          // Open Add Expense screen.
          context.push(
            '/add-expense/${widget.customerId}',
          );
        },
        icon: const Icon(Icons.add),
        label: Text(
          'Add Expense',
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme, {List<Widget>? actions}) {
    return AppBar(
      title: Text(
        'Customer Details',
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      actions: actions,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    );
  }
}

/// ------------------------------------------------------------
/// COLORS AND HELPERS
/// ------------------------------------------------------------

class _Palette {
  static Color received(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF4ADE80)
          : const Color(0xFF15803D);

  static Color given(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFF87171)
          : const Color(0xFFB91C1C);
}

String _money(num value) {
  final parts = value.abs().toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '$whole.${parts[1]}';
}

String _formatDate(dynamic value) {
  final date = value is DateTime ? value : DateTime.tryParse('$value');
  if (date == null) return '$value';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// ------------------------------------------------------------
/// PROFILE CARD
/// ------------------------------------------------------------

class _ProfileCard extends StatelessWidget {
  final String name;
  final String phone;
  final String address;
  final VoidCallback? onCall;
  final VoidCallback? onCopy;

  const _ProfileCard({
    required this.name,
    required this.phone,
    required this.address,
    required this.onCall,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: scheme.primaryContainer,
                child: Text(
                  initial,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          if (phone.isNotEmpty || address.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 6),
          ],
          if (phone.isNotEmpty)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onCall,
              onLongPress: onCopy,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                child: Row(
                  children: [
                    Icon(Icons.phone_outlined,
                        size: 20, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        phone,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            _Palette.received(context).withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.call,
                        size: 18,
                        color: _Palette.received(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (address.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 20, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      address,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// SUMMARY CARD (Total Received / Total Given / Balance)
/// ------------------------------------------------------------

class _SummaryCard extends StatelessWidget {
  final double totalReceived;
  final double totalGiven;

  const _SummaryCard({
    required this.totalReceived,
    required this.totalGiven,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // You gave more than you received: the customer owes you.
    final balance = totalGiven - totalReceived;
    final String balanceText;
    if (balance.abs() < 0.005) {
      balanceText = 'Settled up';
    } else if (balance > 0) {
      balanceText = 'Balance to receive from customer'; // given is more
    } else {
      balanceText = 'Balance to pay to customer'; // received is more
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            // Balance banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.primary,
                    Color.lerp(scheme.primary, Colors.black, 0.28)!,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    balanceText,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _money(balance),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            // Received and given
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _StatBlock(
                      label: 'Total Received',
                      amount: totalReceived,
                      icon: Icons.south_west_rounded,
                      color: _Palette.received(context),
                    ),
                  ),
                  VerticalDivider(width: 1, color: scheme.outlineVariant),
                  Expanded(
                    child: _StatBlock(
                      label: 'Total Given',
                      amount: totalGiven,
                      icon: Icons.north_east_rounded,
                      color: _Palette.given(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBlock extends StatelessWidget {
  final String label;
  final double amount;
  final IconData icon;
  final Color color;

  const _StatBlock({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _money(amount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ------------------------------------------------------------
/// TRANSACTION TILE
/// ------------------------------------------------------------

enum _TxAction { edit, delete }

class _TransactionTile extends StatelessWidget {
  final ExpenseEntity expense;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.expense,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // 'take' = money received, 'give' = money given.
    final isReceived = '${expense.type}'.toLowerCase().contains('take');
    final color =
        isReceived ? _Palette.received(context) : _Palette.given(context);
    final note = '${expense.note ?? ''}'.trim();

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isReceived
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    size: 20,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.isEmpty
                            ? (isReceived ? 'Received' : 'Given')
                            : note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(expense.date),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${isReceived ? '+' : '-'} ${_money(expense.amount)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                PopupMenuButton<_TxAction>(
                  icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                  tooltip: 'Options',
                  onSelected: (action) {
                    switch (action) {
                      case _TxAction.edit:
                        onEdit();
                      case _TxAction.delete:
                        onDelete();
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: _TxAction.edit,
                      child: ListTile(
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ),
                    PopupMenuItem(
                      value: _TxAction.delete,
                      child: ListTile(
                        leading:
                            Icon(Icons.delete_outline, color: scheme.error),
                        title: Text(
                          'Delete',
                          style: TextStyle(color: scheme.error),
                        ),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ------------------------------------------------------------
/// EMPTY STATE
/// ------------------------------------------------------------

class _EmptyExpenses extends StatelessWidget {
  const _EmptyExpenses();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 44,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No transactions yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Add an expense to start tracking transactions.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
