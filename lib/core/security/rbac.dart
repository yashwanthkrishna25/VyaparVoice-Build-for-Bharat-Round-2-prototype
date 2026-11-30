/// Role-Based Access Control (RBAC) roles and granular shop permissions.
enum ShopRole {
  owner(
    wireName: 'owner',
    displayName: 'Owner / Admin',
    hindiTitle: 'मालिक',
    subtitle: 'Full shop control, finances, staff & security',
    badgeLabel: 'Full Access',
  ),
  storeManager(
    wireName: 'store_manager',
    displayName: 'Store Manager',
    hindiTitle: 'प्रबंधक',
    subtitle: 'Daily sales, products, customers & operational oversight',
    badgeLabel: 'Operations Lead',
  ),
  cashier(
    wireName: 'cashier',
    displayName: 'Cashier',
    hindiTitle: 'कैशियर',
    subtitle: 'Fast POS billing, cash/UPI collection & receipts',
    badgeLabel: 'Counter POS',
  ),
  inventoryManager(
    wireName: 'inventory_manager',
    displayName: 'Inventory Manager',
    hindiTitle: 'गोदाम प्रभारी',
    subtitle: 'Stock inward, suppliers, purchase & low-stock alerts',
    badgeLabel: 'Godown Unit',
  ),
  accountant(
    wireName: 'accountant',
    displayName: 'Accountant / Munim',
    hindiTitle: 'मुनीम',
    subtitle: 'Expenses, receivables, payables, GST & financial reports',
    badgeLabel: 'Bahi-Khata',
  );

  const ShopRole({
    required this.wireName,
    required this.displayName,
    required this.hindiTitle,
    required this.subtitle,
    required this.badgeLabel,
  });

  final String wireName;
  final String displayName;
  final String hindiTitle;
  final String subtitle;
  final String badgeLabel;

  static ShopRole fromWireName(String value) {
    return ShopRole.values.firstWhere(
      (r) => r.wireName == value,
      orElse: () => ShopRole.cashier,
    );
  }
}

enum AppPermission {
  viewDashboard('view_dashboard', 'View Business Dashboard'),
  manageStaff('manage_staff', 'Invite & Manage Staff'),
  assignRoles('assign_roles', 'Assign Roles & Permissions'),
  viewProducts('view_products', 'View Products & Stock'),
  editProducts('edit_products', 'Add & Edit Products'),
  manageInventory('manage_inventory', 'Adjust Stock & Purchases'),
  createSale('create_sale', 'Create POS / Cash / UPI Sales'),
  createCreditSale('create_credit_sale', 'Record Udhaar / Credit Sales'),
  receivePayment('receive_payment', 'Receive Customer Payments'),
  viewCustomers('view_customers', 'View Customer Balances'),
  manageCustomers('manage_customers', 'Add & Edit Customers'),
  recordExpense('record_expense', 'Record Shop Expenses'),
  manageSuppliers('manage_suppliers', 'Manage Suppliers & Payables'),
  viewAccounting('view_accounting', 'View Accounting & GST Reports'),
  viewProfitMargins('view_profit_margins', 'View Profit & Cost Margins'),
  manageShopSettings('manage_shop_settings', 'Configure Shop & Security'),
  manageSettlementAccounts(
    'manage_settlement_accounts',
    'Manage Settlement Bank/UPI',
  ),
  viewAuditLogs('view_audit_logs', 'View Audit & Staff Activity Logs'),
  exportReports('export_reports', 'Export Financial Statements'),
  emergencyLockTerminals(
    'emergency_lock_terminals',
    'Emergency Lock Staff Terminals',
  );

  const AppPermission(this.wireName, this.label);

  final String wireName;
  final String label;
}

/// Authoritative permission matrix shared by UI gating and validation guards.
///
/// Mirrors Firestore Security Rules and Cloud Functions authorization checks.
class RolePermissionMatrix {
  RolePermissionMatrix._();

  static final Map<ShopRole, Set<AppPermission>> _defaults = {
    ShopRole.owner: Set<AppPermission>.from(AppPermission.values),
    ShopRole.storeManager: {
      AppPermission.viewDashboard,
      AppPermission.viewProducts,
      AppPermission.editProducts,
      AppPermission.manageInventory,
      AppPermission.createSale,
      AppPermission.createCreditSale,
      AppPermission.receivePayment,
      AppPermission.viewCustomers,
      AppPermission.manageCustomers,
      AppPermission.recordExpense,
      AppPermission.manageSuppliers,
      AppPermission.viewAccounting,
      AppPermission.viewAuditLogs,
      AppPermission.exportReports,
    },
    ShopRole.cashier: {
      AppPermission.viewDashboard,
      AppPermission.viewProducts,
      AppPermission.createSale,
      AppPermission.createCreditSale,
      AppPermission.receivePayment,
      AppPermission.viewCustomers,
    },
    ShopRole.inventoryManager: {
      AppPermission.viewDashboard,
      AppPermission.viewProducts,
      AppPermission.editProducts,
      AppPermission.manageInventory,
      AppPermission.manageSuppliers,
      AppPermission.exportReports,
    },
    ShopRole.accountant: {
      AppPermission.viewDashboard,
      AppPermission.viewProducts,
      AppPermission.viewCustomers,
      AppPermission.recordExpense,
      AppPermission.manageSuppliers,
      AppPermission.viewAccounting,
      AppPermission.viewProfitMargins,
      AppPermission.viewAuditLogs,
      AppPermission.exportReports,
    },
  };

  static Set<AppPermission> defaultPermissionsFor(ShopRole role) {
    return Set<AppPermission>.unmodifiable(_defaults[role] ?? const {});
  }

  static bool hasPermission({
    required ShopRole role,
    required AppPermission permission,
    Set<String> customAllowed = const {},
    Set<String> customDenied = const {},
    bool isReadOnly = false,
  }) {
    if (isReadOnly && _isMutatingPermission(permission)) {
      return false;
    }
    if (customDenied.contains(permission.wireName)) {
      return false;
    }
    if (role != ShopRole.owner &&
        (permission == AppPermission.assignRoles ||
            permission == AppPermission.manageSettlementAccounts ||
            permission == AppPermission.emergencyLockTerminals)) {
      return false;
    }
    if (customAllowed.contains(permission.wireName)) {
      return true;
    }
    return (_defaults[role] ?? const {}).contains(permission);
  }

  static bool _isMutatingPermission(AppPermission p) {
    return switch (p) {
      AppPermission.viewDashboard ||
      AppPermission.viewProducts ||
      AppPermission.viewCustomers ||
      AppPermission.viewAccounting ||
      AppPermission.viewProfitMargins ||
      AppPermission.viewAuditLogs ||
      AppPermission.exportReports => false,
      _ => true,
    };
  }
}
