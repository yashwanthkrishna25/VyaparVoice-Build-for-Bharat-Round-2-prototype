import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final canRecord = state.can(AppPermission.recordExpense);
    final expenses = state.shopExpenses;

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Shop Expenses',
              subtitle:
                  'Total Recorded: ${formatInrFromPaise(state.totalExpensesPaise)}',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  tooltip: 'Open Voice Assistant',
                  icon: const Icon(
                    Icons.mic_rounded,
                    color: VyaparColors.tangerineOrange,
                  ),
                  onPressed: () => context.push('/voice'),
                ),
                if (canRecord)
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: VyaparColors.white,
                    ),
                    onPressed: () => _showAddExpenseDialog(context, ref),
                  ),
              ],
            ),
            Expanded(
              child: expenses.isEmpty
                  ? VyaparEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No Expenses Recorded',
                      message:
                          'Record rent, electricity, transport, or staff expenses for accurate profit estimates.',
                      actionLabel: canRecord ? 'Add Expense' : null,
                      onAction: canRecord
                          ? () => _showAddExpenseDialog(context, ref)
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: expenses.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final exp = expenses[idx];
                        return VyaparCard(
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: VyaparColors.warningSurface,
                                child: Icon(
                                  Icons.payments_outlined,
                                  color: VyaparColors.tangerineDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      exp.category,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${exp.description} • ${exp.paymentMethod.label}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                    Text(
                                      '${DateFormat('d MMM, hh:mm a').format(exp.createdAt)} • By ${exp.recordedByName}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                formatInrFromPaise(exp.amountPaise),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: VyaparColors.error,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddExpenseDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final categoryCtrl = TextEditingController(text: 'Electricity');
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var method = PaymentMethod.cash;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Record Shop Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: categoryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category (Rent, Electricity, Transport...)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹) *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [PaymentMethod.cash, PaymentMethod.upi].map((m) {
                  return ChoiceChip(
                    label: Text(m.label),
                    selected: method == m,
                    onSelected: (_) => setModalState(() => method = m),
                  );
                }).toList(),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: const TextStyle(
                    color: VyaparColors.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final rupees = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (rupees <= 0) {
                  setModalState(
                    () => dialogError = 'Enter a valid expense amount > ₹0.',
                  );
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .recordExpense(
                        category: categoryCtrl.text.trim().isEmpty
                            ? 'Shop Expense'
                            : categoryCtrl.text,
                        amountPaise: (rupees * 100).round(),
                        paymentMethod: method,
                        description: descCtrl.text.trim().isEmpty
                            ? categoryCtrl.text
                            : descCtrl.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Save Expense'),
            ),
          ],
        ),
      ),
    );
  }
}

class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final canManage = state.can(AppPermission.manageSuppliers);
    final suppliers = state.shopSuppliers;

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Suppliers & Payables',
              subtitle:
                  'Total Dena Baaki: ${formatInrFromPaise(state.totalSupplierPayablesPaise)}',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  tooltip: 'Open Voice Assistant',
                  icon: const Icon(
                    Icons.mic_rounded,
                    color: VyaparColors.tangerineOrange,
                  ),
                  onPressed: () => context.push('/voice'),
                ),
                if (canManage)
                  IconButton(
                    icon: const Icon(
                      Icons.add_business_outlined,
                      color: VyaparColors.white,
                    ),
                    onPressed: () => _showAddSupplierDialog(context, ref),
                  ),
              ],
            ),
            Expanded(
              child: suppliers.isEmpty
                  ? VyaparEmptyState(
                      icon: Icons.local_shipping_outlined,
                      title: 'No Suppliers Added',
                      message:
                          'Add wholesale suppliers to track purchases and payables.',
                      actionLabel: canManage ? 'Add Supplier' : null,
                      onAction: canManage
                          ? () => _showAddSupplierDialog(context, ref)
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: suppliers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final s = suppliers[idx];
                        return VyaparCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    Text(
                                      '${s.category} • ${s.phone}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Payable: ${formatInrFromPaise(s.outstandingPayablePaise)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: VyaparColors.tangerineDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (canManage && s.outstandingPayablePaise > 0)
                                ElevatedButton(
                                  onPressed: () =>
                                      _showPaySupplierDialog(context, ref, s),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(84, 42),
                                  ),
                                  child: const Text('Pay'),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddSupplierDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Wholesaler');
    final payableCtrl = TextEditingController(text: '0');
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Supplier'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Supplier Name *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: payableCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Opening Payable (₹)',
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      color: VyaparColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setModalState(() => dialogError = 'Supplier name required.');
                  return;
                }
                final payable = double.tryParse(payableCtrl.text.trim()) ?? 0;
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .addSupplier(
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
                        category: catCtrl.text,
                        openingPayablePaise: (payable < 0 ? 0 : payable * 100)
                            .round(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPaySupplierDialog(
    BuildContext context,
    WidgetRef ref,
    Supplier supplier,
  ) async {
    final ctrl = TextEditingController(
      text: (supplier.outstandingPayablePaise / 100).toStringAsFixed(0),
    );
    String? dialogError;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Pay ${supplier.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Amount (₹)',
                  helperText:
                      'Max payable: ${formatInrFromPaise(supplier.outstandingPayablePaise)}',
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: const TextStyle(
                    color: VyaparColors.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final rupees = double.tryParse(ctrl.text.trim()) ?? 0;
                if (rupees <= 0) {
                  setModalState(() => dialogError = 'Enter amount > ₹0.');
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .paySupplier(
                        supplierId: supplier.id,
                        amountPaise: (rupees * 100).round(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Confirm Pay'),
            ),
          ],
        ),
      ),
    );
  }
}
