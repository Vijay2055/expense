import 'package:expense_app/features/Expense/domain/enitty/customer_summary_entity.dart';
import 'package:flutter/material.dart';

class CustomerCard extends StatelessWidget {
  final CustomerSummaryEntity customer;
  final bool isSelected;
  final bool isSelecting;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const CustomerCard({
    super.key,
    required this.customer,
    this.isSelected = false,
    this.isSelecting = false,
    this.onTap,
    this.onLongPress,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Adjust these field names if your entity uses different ones.
    final double totalIn = customer.totalInAmount;
    final double totalOut = customer.totalOutAmount;
    final double balance = totalIn - totalOut;
    final bool isPositive = balance >= 0;

    final balanceColor =
        isPositive ? Colors.green.shade700 : Colors.red.shade700;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected ? scheme.primaryContainer : scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? scheme.primary : scheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                _Avatar(name: customer.name, isSelected: isSelected),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        customer.phone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      balance.abs().toStringAsFixed(2),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: balanceColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPositive ? 'You will get' : 'You will give',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (!isSelecting)
                  PopupMenuButton<_CardAction>(
                    icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                    tooltip: 'More',
                    onSelected: (action) {
                      switch (action) {
                        case _CardAction.edit:
                          onEdit?.call();
                        case _CardAction.delete:
                          onDelete?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: _CardAction.edit,
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ),
                      ),
                      PopupMenuItem(
                        value: _CardAction.delete,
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
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _CardAction { edit, delete }

class _Avatar extends StatelessWidget {
  final String name;
  final bool isSelected;

  const _Avatar({required this.name, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: CircleAvatar(
        key: ValueKey(isSelected),
        radius: 24,
        backgroundColor:
            isSelected ? scheme.primary : scheme.secondaryContainer,
        child: isSelected
            ? Icon(Icons.check, color: scheme.onPrimary)
            : Text(
                initial,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSecondaryContainer,
                ),
              ),
      ),
    );
  }
}
