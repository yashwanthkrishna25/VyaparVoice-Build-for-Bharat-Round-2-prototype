import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/language_picker_pill.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

enum _LedgerFilter { all, dueOnly, overdue7Days }

class CustomerLedgerScreen extends ConsumerStatefulWidget {
  const CustomerLedgerScreen({super.key});

  @override
  ConsumerState<CustomerLedgerScreen> createState() =>
      _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends ConsumerState<CustomerLedgerScreen> {
  String _search = '';
  _LedgerFilter _filter = _LedgerFilter.all;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final canManageCustomers = state.can(AppPermission.manageCustomers);
    final canReceivePayment = state.can(AppPermission.receivePayment);

    final customers = state.shopCustomers.where((c) {
      if (_search.isNotEmpty &&
          !c.name.toLowerCase().contains(_search.toLowerCase()) &&
          !(c.phone ?? '').contains(_search)) {
        return false;
      }
      return switch (_filter) {
        _LedgerFilter.all => true,
        _LedgerFilter.dueOnly => c.outstandingPaise > 0,
        _LedgerFilter.overdue7Days => c.isOverdue7Days,
      };
    }).toList();

    return Column(
      children: [
        VyaparTealHeader(
          title: strings.khataTitle,
          subtitle: 'Debit = Udhaar • Credit = Payment Received',
          actions: [
            const LanguagePickerPill(onDarkHeader: true),
            if (canManageCustomers)
              IconButton(
                key: const ValueKey('add_customer_btn'),
                tooltip: 'Add Customer',
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => _showAddCustomerDialog(context),
              ),
          ],
          bottom: Row(
            children: [
              Expanded(
                child: _HeaderAmountBox(
                  label: strings.lenaBaaki,
                  amount: formatInrFromPaise(state.totalCustomerUdhaarPaise),
                  color: VyaparColors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderAmountBox(
                  label: strings.denaBaaki,
                  amount: formatInrFromPaise(state.totalSupplierPayablesPaise),
                  color: VyaparColors.lightAqua,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: strings.searchCustomersHint,
                ),
                onChanged: (v) => setState(() => _search = v.trim()),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(strings.filterAll),
                      selected: _filter == _LedgerFilter.all,
                      onSelected: (_) =>
                          setState(() => _filter = _LedgerFilter.all),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(strings.filterDue),
                      selected: _filter == _LedgerFilter.dueOnly,
                      onSelected: (_) =>
                          setState(() => _filter = _LedgerFilter.dueOnly),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(strings.filterOverdue),
                      selected: _filter == _LedgerFilter.overdue7Days,
                      onSelected: (_) =>
                          setState(() => _filter = _LedgerFilter.overdue7Days),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: customers.isEmpty
              ? VyaparEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'No Matching Customers',
                  message:
                      'Add a customer to track credit sales, payments, and running Udhaar balance.',
                  actionLabel: canManageCustomers ? 'Add Customer' : null,
                  onAction: canManageCustomers
                      ? () => _showAddCustomerDialog(context)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: customers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final customer = customers[idx];
                    return VyaparCard(
                      onTap: () => _openCustomerStatement(context, customer),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: VyaparColors.lightAqua,
                                child: Text(
                                  customer.name.isNotEmpty
                                      ? customer.name[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: VyaparColors.deepTeal,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customer.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: VyaparColors.charcoal,
                                      ),
                                    ),
                                    Text(
                                      customer.phone ?? 'No phone added',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    formatInrFromPaise(
                                      customer.outstandingPaise,
                                    ),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: customer.outstandingPaise > 0
                                          ? (customer.isOverdue7Days
                                                ? VyaparColors.error
                                                : VyaparColors.tangerineDark)
                                          : VyaparColors.success,
                                    ),
                                  ),
                                  if (customer.isOverdue7Days)
                                    const VyaparBadge(
                                      label: 'Overdue > 7d',
                                      backgroundColor:
                                          VyaparColors.errorSurface,
                                      textColor: VyaparColors.error,
                                    ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _openCustomerStatement(context, customer),
                                  icon: const Icon(
                                    Icons.receipt_long_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    strings.statement,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (customer.outstandingPaise > 0) ...[
                                IconButton.outlined(
                                  tooltip: strings.copyReminder,
                                  icon: const Icon(
                                    Icons.share_outlined,
                                    size: 18,
                                  ),
                                  onPressed: () async {
                                    final amount = formatInrFromPaise(
                                      customer.outstandingPaise,
                                    );
                                    final shopName =
                                        state.activeShop?.name ?? 'Shop';
                                    final msg = strings.tr(
                                      en: 'Namaste ${customer.name}, friendly reminder from $shopName: your pending balance is $amount.',
                                      hi: 'नमस्ते ${customer.name} जी, $shopName से विनम्र निवेदन है कि आपका $amount बकाया है।',
                                      te: 'నమస్తే ${customer.name} గారు, $shopName నుండి గుర్తు: మీ బాకీ మొత్తం $amount ఉంది.',
                                    );
                                    await Clipboard.setData(
                                      ClipboardData(text: msg),
                                    );
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Reminder copied: $msg',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: ElevatedButton.icon(
                                  key: ValueKey('receive_pay_${customer.id}'),
                                  onPressed:
                                      (canReceivePayment &&
                                          customer.outstandingPaise > 0)
                                      ? () => _showReceivePaymentDialog(
                                          context,
                                          customer,
                                        )
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: VyaparColors.freshGreen,
                                  ),
                                  icon: const Icon(
                                    Icons.payments_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    strings.receivePay,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _showAddCustomerDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final openingCtrl = TextEditingController(text: '0');
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Customer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const ValueKey('new_customer_name'),
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Customer Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (Optional)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: openingCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Opening Balance (₹)',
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
              key: const ValueKey('save_customer_dialog_btn'),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setModalState(() => dialogError = 'Enter customer name.');
                  return;
                }
                final openingRupees =
                    double.tryParse(openingCtrl.text.trim()) ?? 0;
                if (openingRupees < 0) {
                  setModalState(
                    () => dialogError = 'Opening balance cannot be negative.',
                  );
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .addCustomer(
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
                        openingBalancePaise: (openingRupees * 100).round(),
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

  Future<void> _showReceivePaymentDialog(
    BuildContext context,
    Customer customer,
  ) async {
    final amountCtrl = TextEditingController(
      text: (customer.outstandingPaise / 100).toStringAsFixed(0),
    );
    var method = PaymentMethod.cash;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Receive Payment • ${customer.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Outstanding: ${formatInrFromPaise(customer.outstandingPaise)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('payment_amount_input'),
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount Received (₹)',
                  errorText: errorMsg,
                ),
              ),
              const SizedBox(height: 10),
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_receive_payment_btn'),
              onPressed: () async {
                final rupees = double.tryParse(amountCtrl.text.trim());
                if (rupees == null || rupees <= 0) {
                  setModalState(() => errorMsg = 'Enter valid amount');
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .receiveCustomerPayment(
                        customerId: customer.id,
                        amountPaise: (rupees * 100).round(),
                        method: method,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => errorMsg = e.toString());
                }
              },
              child: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );
  }

  void _openCustomerStatement(BuildContext context, Customer customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VyaparColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final state = ref.watch(shopControllerProvider);
          final entries = state.ledgerForCustomer(customer.id);
          final canReverse = state.can(AppPermission.manageCustomers);

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${customer.name} • Statement',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'Audit rule: Historical entries are never deleted; corrections create reversal entries.',
                    style: TextStyle(
                      fontSize: 12,
                      color: VyaparColors.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: entries.isEmpty
                        ? const Center(child: Text('No ledger entries yet.'))
                        : ListView.separated(
                            controller: scrollCtrl,
                            itemCount: entries.length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 16),
                            itemBuilder: (_, i) {
                              final entry = entries[i];
                              final isCredit = entry.creditPaise > 0;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${entry.reference} • ${entry.description}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '${DateFormat('d MMM, hh:mm a').format(entry.createdAt)} • By ${entry.createdByName}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: VyaparColors.slateMuted,
                                          ),
                                        ),
                                        Text(
                                          'Running Bal: ${formatInrFromPaise(entry.runningBalancePaise)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: VyaparColors.deepTeal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        isCredit
                                            ? '-${formatInrFromPaise(entry.creditPaise)}'
                                            : '+${formatInrFromPaise(entry.debitPaise)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: isCredit
                                              ? VyaparColors.success
                                              : VyaparColors.tangerineDark,
                                        ),
                                      ),
                                      if (canReverse && !entry.isReversal)
                                        TextButton(
                                          onPressed: () async {
                                            try {
                                              await ref
                                                  .read(
                                                    shopControllerProvider
                                                        .notifier,
                                                  )
                                                  .reverseLedgerEntry(entry.id);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Reversed ${entry.reference}',
                                                    ),
                                                  ),
                                                );
                                              }
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.toString()),
                                                  ),
                                                );
                                              }
                                            }
                                          },
                                          child: const Text(
                                            'Reverse',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderAmountBox extends StatelessWidget {
  const _HeaderAmountBox({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: VyaparColors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: VyaparColors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
