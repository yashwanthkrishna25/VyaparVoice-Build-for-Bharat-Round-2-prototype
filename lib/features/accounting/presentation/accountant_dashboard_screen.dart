import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

class AccountantDashboardScreen extends ConsumerWidget {
  const AccountantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    if (!state.can(AppPermission.viewAccounting)) {
      return Scaffold(
        backgroundColor: VyaparColors.softCream,
        appBar: AppBar(title: const Text('Accountant / Munim')),
        body: const VyaparEmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Access Restricted',
          message:
              'Your current role does not have permission to view Accountant financial statements.',
        ),
      );
    }

    final revenue = state.totalRevenuePaise;
    final cogs = state.totalCogsPaise;
    final grossProfit = state.grossProfitPaise;
    final expenses = state.totalExpensesPaise;
    final opProfit = state.estimatedOperatingProfitPaise;
    final overdueCustomers = state.shopCustomers
        .where((c) => c.isOverdue7Days)
        .toList();

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Accountant / Munim Dashboard',
              subtitle:
                  '${state.activeShop?.name ?? ""} • Verified Financial Ledger',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [VyaparColors.deepTeal, VyaparColors.darkTeal],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'GROSS REVENUE (TOTAL SALES)',
                          style: TextStyle(
                            color: VyaparColors.lightAqua,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatInrFromPaise(revenue),
                          style: const TextStyle(
                            color: VyaparColors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _DarkStat(
                                label: 'Gross Profit (Est.)',
                                value: formatInrFromPaise(grossProfit),
                              ),
                            ),
                            Expanded(
                              child: _DarkStat(
                                label: 'Operating Profit (Est.)',
                                value: formatInrFromPaise(opProfit),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Note: Gross Profit = Net Sales − COGS (${formatInrFromPaise(cogs)}). Operating Profit = Gross Profit − Recorded Expenses (${formatInrFromPaise(expenses)}).',
                          style: TextStyle(
                            color: VyaparColors.white.withValues(alpha: 0.78),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: VyaparCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Customer Udhaar',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatInrFromPaise(
                                  state.totalCustomerUdhaarPaise,
                                ),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: VyaparColors.tangerineDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: VyaparCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Supplier Payables',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: VyaparColors.slateMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatInrFromPaise(
                                  state.totalSupplierPayablesPaise,
                                ),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: VyaparColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  VyaparCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Khata Aging (> 7 Days Overdue)',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (overdueCustomers.isEmpty)
                          const Text(
                            'No customers currently overdue > 7 days.',
                            style: TextStyle(color: VyaparColors.slateMuted),
                          )
                        else
                          ...overdueCustomers.map(
                            (c) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              trailing: Text(
                                formatInrFromPaise(c.outstandingPaise),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: VyaparColors.error,
                                ),
                              ),
                            ),
                          ),
                      ],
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

class _DarkStat extends StatelessWidget {
  const _DarkStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: VyaparColors.white.withValues(alpha: 0.75),
            fontSize: 11,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: VyaparColors.white,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
      ],
    );
  }
}
