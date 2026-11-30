import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';

class StaffManagementScreen extends ConsumerWidget {
  const StaffManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final canManageStaff = state.can(AppPermission.manageStaff);
    final canAssignRoles = state.can(AppPermission.assignRoles);
    final members = state.shopMembers;

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Team & Security Hub',
              subtitle:
                  '${members.where((m) => m.isActive).length} Active Staff • Role-Based Access',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                if (canManageStaff)
                  IconButton(
                    key: const ValueKey('invite_staff_btn'),
                    icon: const Icon(
                      Icons.person_add_alt_1_rounded,
                      color: VyaparColors.white,
                    ),
                    onPressed: () => _showInviteStaffDialog(context, ref),
                  ),
              ],
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: members.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, idx) {
                  final m = members[idx];
                  final perms = RolePermissionMatrix.defaultPermissionsFor(
                    m.role,
                  );
                  return VyaparCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${m.role.displayName} • ${m.name}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                  Text(
                                    m.phone,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: VyaparColors.slateMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            VyaparBadge(
                              label: m.isActive ? 'Active' : 'Suspended',
                              backgroundColor: m.isActive
                                  ? VyaparColors.successSurface
                                  : VyaparColors.errorSurface,
                              textColor: m.isActive
                                  ? VyaparColors.success
                                  : VyaparColors.error,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: perms.take(4).map((p) {
                            return VyaparBadge(
                              label: p.label,
                              backgroundColor: VyaparColors.lightAqua,
                            );
                          }).toList(),
                        ),
                        if (canManageStaff && m.role != ShopRole.owner) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              if (canAssignRoles)
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        _showPermissionSheet(context, ref, m),
                                    child: const Text('Customize Rights'),
                                  ),
                                ),
                              if (canAssignRoles) const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => ref
                                      .read(shopControllerProvider.notifier)
                                      .toggleStaffActive(m.userId),
                                  child: Text(
                                    m.isActive ? 'Suspend' : 'Reactivate',
                                    style: TextStyle(
                                      color: m.isActive
                                          ? VyaparColors.error
                                          : VyaparColors.success,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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

  Future<void> _showInviteStaffDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final pinCtrl = TextEditingController(text: '4567');
    var role = ShopRole.cashier;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Invite Staff Member'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Staff Name *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pinCtrl,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    counterText: '',
                    labelText: '4-Digit PIN *',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<ShopRole>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Assign Role'),
                  items: ShopRole.values
                      .where((r) => r != ShopRole.owner)
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.displayName),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => role = v);
                  },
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
                  setModalState(() => dialogError = 'Enter staff name.');
                  return;
                }
                if (!RegExp(r'^\d{4}$').hasMatch(pinCtrl.text.trim())) {
                  setModalState(
                    () => dialogError = 'Enter a valid 4-digit numeric PIN.',
                  );
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .inviteStaffMember(
                        name: nameCtrl.text,
                        phone: phoneCtrl.text,
                        role: role,
                        staffPin: pinCtrl.text.trim(),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Add Staff'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPermissionSheet(
    BuildContext context,
    WidgetRef ref,
    ShopMember member,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: VyaparColors.white,
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final fresh = ref
              .watch(shopControllerProvider)
              .shopMembers
              .firstWhere((m) => m.userId == member.userId);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.7,
            builder: (_, ctrl) => ListView(
              controller: ctrl,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Permissions • ${fresh.name} (${fresh.role.displayName})',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ...AppPermission.values
                    .where(
                      (p) =>
                          p != AppPermission.assignRoles &&
                          p != AppPermission.emergencyLockTerminals &&
                          p != AppPermission.manageSettlementAccounts,
                    )
                    .map((perm) {
                      final allowed = fresh.can(perm);
                      return SwitchListTile(
                        title: Text(perm.label),
                        value: allowed,
                        onChanged: (val) => ref
                            .read(shopControllerProvider.notifier)
                            .toggleMemberCustomPermission(
                              memberId: fresh.userId,
                              permission: perm,
                              allowed: val,
                            ),
                      );
                    }),
              ],
            ),
          );
        },
      ),
    );
  }
}
