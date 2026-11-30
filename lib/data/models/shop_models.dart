import '../../core/security/rbac.dart';

enum SyncStatus { synced, pendingSync, syncFailed, localOnly }

enum PaymentMethod {
  cash('Cash'),
  upi('UPI'),
  credit('Udhaar / Credit'),
  split('Split (Cash + UPI / Credit)');

  const PaymentMethod(this.label);
  final String label;

  static PaymentMethod fromName(String value) {
    return PaymentMethod.values.firstWhere(
      (m) => m.name == value,
      orElse: () => PaymentMethod.cash,
    );
  }
}

class ShopProfile {
  const ShopProfile({
    required this.shopId,
    required this.name,
    required this.ownerName,
    required this.ownerPhone,
    required this.category,
    required this.address,
    required this.city,
    required this.state,
    required this.pinCode,
    required this.preferredLanguageLocale,
    required this.createdAt,
    this.gstin,
    this.settlementBankName = 'Not configured',
    this.settlementAccountMasked = '----',
    this.settlementUpiId = 'Not configured',
    this.billHeaderTagline = '',
    this.billFooterNote = 'Thank You! Visit Again',
    this.showLogoOnBill = true,
    this.showGstOnBill = true,
    this.showUpiQrOnBill = true,
    this.billTemplateStyle = 'thermal',
    this.customLogoBase64,
    this.terminalsLocked = false,
    this.isSampleData = false,
  });

  final String shopId;
  final String name;
  final String ownerName;
  final String ownerPhone;
  final String category;
  final String address;
  final String city;
  final String state;
  final String pinCode;
  final String? gstin;
  final String preferredLanguageLocale;
  final String settlementBankName;
  final String settlementAccountMasked;
  final String settlementUpiId;
  final String billHeaderTagline;
  final String billFooterNote;
  final bool showLogoOnBill;
  final bool showGstOnBill;
  final bool showUpiQrOnBill;
  final String billTemplateStyle;
  final String? customLogoBase64;
  final bool terminalsLocked;
  final bool isSampleData;
  final DateTime createdAt;

  ShopProfile copyWith({
    String? name,
    String? ownerName,
    String? ownerPhone,
    String? category,
    String? address,
    String? city,
    String? state,
    String? pinCode,
    String? gstin,
    String? preferredLanguageLocale,
    String? settlementBankName,
    String? settlementAccountMasked,
    String? settlementUpiId,
    String? billHeaderTagline,
    String? billFooterNote,
    bool? showLogoOnBill,
    bool? showGstOnBill,
    bool? showUpiQrOnBill,
    String? billTemplateStyle,
    String? customLogoBase64,
    bool clearCustomLogo = false,
    bool? terminalsLocked,
  }) {
    return ShopProfile(
      shopId: shopId,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      category: category ?? this.category,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      pinCode: pinCode ?? this.pinCode,
      gstin: gstin ?? this.gstin,
      preferredLanguageLocale:
          preferredLanguageLocale ?? this.preferredLanguageLocale,
      settlementBankName: settlementBankName ?? this.settlementBankName,
      settlementAccountMasked:
          settlementAccountMasked ?? this.settlementAccountMasked,
      settlementUpiId: settlementUpiId ?? this.settlementUpiId,
      billHeaderTagline: billHeaderTagline ?? this.billHeaderTagline,
      billFooterNote: billFooterNote ?? this.billFooterNote,
      showLogoOnBill: showLogoOnBill ?? this.showLogoOnBill,
      showGstOnBill: showGstOnBill ?? this.showGstOnBill,
      showUpiQrOnBill: showUpiQrOnBill ?? this.showUpiQrOnBill,
      billTemplateStyle: billTemplateStyle ?? this.billTemplateStyle,
      customLogoBase64: clearCustomLogo
          ? null
          : (customLogoBase64 ?? this.customLogoBase64),
      terminalsLocked: terminalsLocked ?? this.terminalsLocked,
      isSampleData: isSampleData,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'shopId': shopId,
    'name': name,
    'ownerName': ownerName,
    'ownerPhone': ownerPhone,
    'category': category,
    'address': address,
    'city': city,
    'state': state,
    'pinCode': pinCode,
    'gstin': gstin,
    'preferredLanguageLocale': preferredLanguageLocale,
    'settlementBankName': settlementBankName,
    'settlementAccountMasked': settlementAccountMasked,
    'settlementUpiId': settlementUpiId,
    'billHeaderTagline': billHeaderTagline,
    'billFooterNote': billFooterNote,
    'showLogoOnBill': showLogoOnBill,
    'showGstOnBill': showGstOnBill,
    'showUpiQrOnBill': showUpiQrOnBill,
    'billTemplateStyle': billTemplateStyle,
    'customLogoBase64': customLogoBase64,
    'terminalsLocked': terminalsLocked,
    'isSampleData': isSampleData,
    'createdAt': createdAt.toIso8601String(),
  };

  factory ShopProfile.fromJson(Map<String, dynamic> json) => ShopProfile(
    shopId: json['shopId'] as String,
    name: json['name'] as String,
    ownerName: json['ownerName'] as String,
    ownerPhone: json['ownerPhone'] as String,
    category: json['category'] as String,
    address: json['address'] as String,
    city: json['city'] as String,
    state: json['state'] as String,
    pinCode: json['pinCode'] as String,
    gstin: json['gstin'] as String?,
    preferredLanguageLocale:
        (json['preferredLanguageLocale'] as String?) ?? 'hi-IN',
    settlementBankName:
        (json['settlementBankName'] as String?) ?? 'Not configured',
    settlementAccountMasked:
        (json['settlementAccountMasked'] as String?) ?? '----',
    settlementUpiId: (json['settlementUpiId'] as String?) ?? 'Not configured',
    billHeaderTagline: (json['billHeaderTagline'] as String?) ?? '',
    billFooterNote:
        (json['billFooterNote'] as String?) ?? 'Thank You! Visit Again',
    showLogoOnBill: (json['showLogoOnBill'] as bool?) ?? true,
    showGstOnBill: (json['showGstOnBill'] as bool?) ?? true,
    showUpiQrOnBill: (json['showUpiQrOnBill'] as bool?) ?? true,
    billTemplateStyle: (json['billTemplateStyle'] as String?) ?? 'thermal',
    customLogoBase64: json['customLogoBase64'] as String?,
    terminalsLocked: (json['terminalsLocked'] as bool?) ?? false,
    isSampleData: (json['isSampleData'] as bool?) ?? false,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class ShopMember {
  const ShopMember({
    required this.userId,
    required this.shopId,
    required this.name,
    required this.phone,
    required this.role,
    required this.staffPin,
    this.isActive = true,
    this.isReadOnly = false,
    this.customAllowedPermissions = const {},
    this.customDeniedPermissions = const {},
    this.lastActiveAt,
  });

  final String userId;
  final String shopId;
  final String name;
  final String phone;
  final ShopRole role;
  final String staffPin;
  final bool isActive;
  final bool isReadOnly;
  final Set<String> customAllowedPermissions;
  final Set<String> customDeniedPermissions;
  final DateTime? lastActiveAt;

  bool can(AppPermission permission) {
    if (!isActive) return false;
    return RolePermissionMatrix.hasPermission(
      role: role,
      permission: permission,
      customAllowed: customAllowedPermissions,
      customDenied: customDeniedPermissions,
      isReadOnly: isReadOnly,
    );
  }

  ShopMember copyWith({
    String? name,
    String? phone,
    ShopRole? role,
    String? staffPin,
    bool? isActive,
    bool? isReadOnly,
    Set<String>? customAllowedPermissions,
    Set<String>? customDeniedPermissions,
    DateTime? lastActiveAt,
  }) {
    return ShopMember(
      userId: userId,
      shopId: shopId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      staffPin: staffPin ?? this.staffPin,
      isActive: isActive ?? this.isActive,
      isReadOnly: isReadOnly ?? this.isReadOnly,
      customAllowedPermissions:
          customAllowedPermissions ?? this.customAllowedPermissions,
      customDeniedPermissions:
          customDeniedPermissions ?? this.customDeniedPermissions,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'userId': userId,
    'shopId': shopId,
    'name': name,
    'phone': phone,
    'role': role.wireName,
    'staffPin': staffPin,
    'isActive': isActive,
    'isReadOnly': isReadOnly,
    'customAllowedPermissions': customAllowedPermissions.toList(),
    'customDeniedPermissions': customDeniedPermissions.toList(),
    'lastActiveAt': lastActiveAt?.toIso8601String(),
  };

  factory ShopMember.fromJson(Map<String, dynamic> json) => ShopMember(
    userId: json['userId'] as String,
    shopId: json['shopId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    role: ShopRole.fromWireName(json['role'] as String),
    staffPin: (json['staffPin'] as String?) ?? '1234',
    isActive: (json['isActive'] as bool?) ?? true,
    isReadOnly: (json['isReadOnly'] as bool?) ?? false,
    customAllowedPermissions:
        ((json['customAllowedPermissions'] as List?) ?? [])
            .map((e) => e.toString())
            .toSet(),
    customDeniedPermissions: ((json['customDeniedPermissions'] as List?) ?? [])
        .map((e) => e.toString())
        .toSet(),
    lastActiveAt: json['lastActiveAt'] != null
        ? DateTime.parse(json['lastActiveAt'] as String)
        : null,
  );
}

class Customer {
  const Customer({
    required this.id,
    required this.shopId,
    required this.name,
    required this.openingBalancePaise,
    required this.outstandingPaise,
    required this.createdAt,
    this.phone,
    this.address,
    this.creditLimitPaise,
    this.notes,
    this.lastTransactionAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String? phone;
  final String? address;
  final int openingBalancePaise;
  final int outstandingPaise;
  final int? creditLimitPaise;
  final String? notes;
  final DateTime createdAt;
  final DateTime? lastTransactionAt;

  bool get isOverdue7Days {
    if (outstandingPaise <= 0 || lastTransactionAt == null) return false;
    return DateTime.now().difference(lastTransactionAt!).inDays >= 7;
  }

  Customer copyWith({
    String? name,
    String? phone,
    String? address,
    int? outstandingPaise,
    int? creditLimitPaise,
    String? notes,
    DateTime? lastTransactionAt,
  }) {
    return Customer(
      id: id,
      shopId: shopId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      openingBalancePaise: openingBalancePaise,
      outstandingPaise: outstandingPaise ?? this.outstandingPaise,
      creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      lastTransactionAt: lastTransactionAt ?? this.lastTransactionAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'name': name,
    'phone': phone,
    'address': address,
    'openingBalancePaise': openingBalancePaise,
    'outstandingPaise': outstandingPaise,
    'creditLimitPaise': creditLimitPaise,
    'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'lastTransactionAt': lastTransactionAt?.toIso8601String(),
  };

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String?,
    address: json['address'] as String?,
    openingBalancePaise: (json['openingBalancePaise'] as int?) ?? 0,
    outstandingPaise: (json['outstandingPaise'] as int?) ?? 0,
    creditLimitPaise: json['creditLimitPaise'] as int?,
    notes: json['notes'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    lastTransactionAt: json['lastTransactionAt'] != null
        ? DateTime.parse(json['lastTransactionAt'] as String)
        : null,
  );
}

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.shopId,
    required this.customerId,
    required this.reference,
    required this.description,
    required this.debitPaise,
    required this.creditPaise,
    required this.runningBalancePaise,
    required this.createdByUserId,
    required this.createdByName,
    required this.createdAt,
    required this.idempotencyKey,
    this.isReversal = false,
    this.reversedEntryId,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String shopId;
  final String customerId;
  final String reference;
  final String description;
  final int debitPaise;
  final int creditPaise;
  final int runningBalancePaise;
  final String createdByUserId;
  final String createdByName;
  final DateTime createdAt;
  final String idempotencyKey;
  final bool isReversal;
  final String? reversedEntryId;
  final SyncStatus syncStatus;

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'customerId': customerId,
    'reference': reference,
    'description': description,
    'debitPaise': debitPaise,
    'creditPaise': creditPaise,
    'runningBalancePaise': runningBalancePaise,
    'createdByUserId': createdByUserId,
    'createdByName': createdByName,
    'createdAt': createdAt.toIso8601String(),
    'idempotencyKey': idempotencyKey,
    'isReversal': isReversal,
    'reversedEntryId': reversedEntryId,
    'syncStatus': syncStatus.name,
  };

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    customerId: json['customerId'] as String,
    reference: json['reference'] as String,
    description: json['description'] as String,
    debitPaise: (json['debitPaise'] as int?) ?? 0,
    creditPaise: (json['creditPaise'] as int?) ?? 0,
    runningBalancePaise: (json['runningBalancePaise'] as int?) ?? 0,
    createdByUserId: json['createdByUserId'] as String,
    createdByName: json['createdByName'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    idempotencyKey: json['idempotencyKey'] as String,
    isReversal: (json['isReversal'] as bool?) ?? false,
    reversedEntryId: json['reversedEntryId'] as String?,
    syncStatus: SyncStatus.values.firstWhere(
      (s) => s.name == json['syncStatus'],
      orElse: () => SyncStatus.localOnly,
    ),
  );
}

class Product {
  const Product({
    required this.id,
    required this.shopId,
    required this.name,
    required this.sku,
    required this.category,
    required this.unit,
    required this.purchaseCostPaise,
    required this.sellingPricePaise,
    required this.currentStock,
    required this.minStock,
    this.barcode,
    this.supplierName,
    this.gstPercent = 0,
    this.expiryDate,
  });

  final String id;
  final String shopId;
  final String name;
  final String sku;
  final String? barcode;
  final String category;
  final String unit;
  final int purchaseCostPaise;
  final int sellingPricePaise;
  final double currentStock;
  final double minStock;
  final String? supplierName;
  final int gstPercent;
  final DateTime? expiryDate;

  bool get isLowStock => currentStock <= minStock;
  bool get isOutOfStock => currentStock <= 0;

  Product copyWith({
    String? name,
    String? sku,
    String? barcode,
    String? category,
    String? unit,
    int? purchaseCostPaise,
    int? sellingPricePaise,
    double? currentStock,
    double? minStock,
    String? supplierName,
    int? gstPercent,
  }) {
    return Product(
      id: id,
      shopId: shopId,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      barcode: barcode ?? this.barcode,
      category: category ?? this.category,
      unit: unit ?? this.unit,
      purchaseCostPaise: purchaseCostPaise ?? this.purchaseCostPaise,
      sellingPricePaise: sellingPricePaise ?? this.sellingPricePaise,
      currentStock: currentStock ?? this.currentStock,
      minStock: minStock ?? this.minStock,
      supplierName: supplierName ?? this.supplierName,
      gstPercent: gstPercent ?? this.gstPercent,
      expiryDate: expiryDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'name': name,
    'sku': sku,
    'barcode': barcode,
    'category': category,
    'unit': unit,
    'purchaseCostPaise': purchaseCostPaise,
    'sellingPricePaise': sellingPricePaise,
    'currentStock': currentStock,
    'minStock': minStock,
    'supplierName': supplierName,
    'gstPercent': gstPercent,
    'expiryDate': expiryDate?.toIso8601String(),
  };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    name: json['name'] as String,
    sku: json['sku'] as String,
    barcode: json['barcode'] as String?,
    category: json['category'] as String,
    unit: json['unit'] as String,
    purchaseCostPaise: (json['purchaseCostPaise'] as int?) ?? 0,
    sellingPricePaise: (json['sellingPricePaise'] as int?) ?? 0,
    currentStock: ((json['currentStock'] as num?) ?? 0).toDouble(),
    minStock: ((json['minStock'] as num?) ?? 5).toDouble(),
    supplierName: json['supplierName'] as String?,
    gstPercent: (json['gstPercent'] as int?) ?? 0,
    expiryDate: json['expiryDate'] != null
        ? DateTime.parse(json['expiryDate'] as String)
        : null,
  );
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.shopId,
    required this.productId,
    required this.productName,
    required this.deltaQty,
    required this.previousStock,
    required this.newStock,
    required this.reason,
    required this.reference,
    required this.createdByUserId,
    required this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String shopId;
  final String productId;
  final String productName;
  final double deltaQty;
  final double previousStock;
  final double newStock;
  final String reason;
  final String reference;
  final String createdByUserId;
  final String createdByName;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'productId': productId,
    'productName': productName,
    'deltaQty': deltaQty,
    'previousStock': previousStock,
    'newStock': newStock,
    'reason': reason,
    'reference': reference,
    'createdByUserId': createdByUserId,
    'createdByName': createdByName,
    'createdAt': createdAt.toIso8601String(),
  };

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    productId: json['productId'] as String,
    productName: json['productName'] as String,
    deltaQty: ((json['deltaQty'] as num?) ?? 0).toDouble(),
    previousStock: ((json['previousStock'] as num?) ?? 0).toDouble(),
    newStock: ((json['newStock'] as num?) ?? 0).toDouble(),
    reason: json['reason'] as String,
    reference: json['reference'] as String,
    createdByUserId: json['createdByUserId'] as String,
    createdByName: json['createdByName'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class SaleLineItem {
  const SaleLineItem({
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.unitPricePaise,
    required this.costPricePaise,
    this.productId,
  });

  final String? productId;
  final String productName;
  final double quantity;
  final String unit;
  final int unitPricePaise;
  final int costPricePaise;

  int get lineTotalPaise => (unitPricePaise * quantity).round();
  int get lineCostPaise => (costPricePaise * quantity).round();

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'productName': productName,
    'quantity': quantity,
    'unit': unit,
    'unitPricePaise': unitPricePaise,
    'costPricePaise': costPricePaise,
  };

  factory SaleLineItem.fromJson(Map<String, dynamic> json) => SaleLineItem(
    productId: json['productId'] as String?,
    productName: json['productName'] as String,
    quantity: ((json['quantity'] as num?) ?? 1).toDouble(),
    unit: (json['unit'] as String?) ?? 'pcs',
    unitPricePaise: (json['unitPricePaise'] as int?) ?? 0,
    costPricePaise: (json['costPricePaise'] as int?) ?? 0,
  );
}

class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.shopId,
    required this.invoiceNumber,
    required this.items,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.taxPaise,
    required this.totalPaise,
    required this.cashPaise,
    required this.upiPaise,
    required this.creditPaise,
    required this.paymentMethod,
    required this.source,
    required this.createdByUserId,
    required this.createdByName,
    required this.createdAt,
    required this.idempotencyKey,
    this.customerId,
    this.customerName,
    this.syncStatus = SyncStatus.localOnly,
  });

  final String id;
  final String shopId;
  final String invoiceNumber;
  final String? customerId;
  final String? customerName;
  final List<SaleLineItem> items;
  final int subtotalPaise;
  final int discountPaise;
  final int taxPaise;
  final int totalPaise;
  final int cashPaise;
  final int upiPaise;
  final int creditPaise;
  final PaymentMethod paymentMethod;
  final String source;
  final String createdByUserId;
  final String createdByName;
  final DateTime createdAt;
  final String idempotencyKey;
  final SyncStatus syncStatus;

  int get cogsPaise => items.fold(0, (sum, item) => sum + item.lineCostPaise);

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'invoiceNumber': invoiceNumber,
    'customerId': customerId,
    'customerName': customerName,
    'items': items.map((e) => e.toJson()).toList(),
    'subtotalPaise': subtotalPaise,
    'discountPaise': discountPaise,
    'taxPaise': taxPaise,
    'totalPaise': totalPaise,
    'cashPaise': cashPaise,
    'upiPaise': upiPaise,
    'creditPaise': creditPaise,
    'paymentMethod': paymentMethod.name,
    'source': source,
    'createdByUserId': createdByUserId,
    'createdByName': createdByName,
    'createdAt': createdAt.toIso8601String(),
    'idempotencyKey': idempotencyKey,
    'syncStatus': syncStatus.name,
  };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    invoiceNumber: json['invoiceNumber'] as String,
    customerId: json['customerId'] as String?,
    customerName: json['customerName'] as String?,
    items: ((json['items'] as List?) ?? [])
        .map((e) => SaleLineItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    subtotalPaise: (json['subtotalPaise'] as int?) ?? 0,
    discountPaise: (json['discountPaise'] as int?) ?? 0,
    taxPaise: (json['taxPaise'] as int?) ?? 0,
    totalPaise: (json['totalPaise'] as int?) ?? 0,
    cashPaise: (json['cashPaise'] as int?) ?? 0,
    upiPaise: (json['upiPaise'] as int?) ?? 0,
    creditPaise: (json['creditPaise'] as int?) ?? 0,
    paymentMethod: PaymentMethod.fromName(json['paymentMethod'] as String),
    source: (json['source'] as String?) ?? 'POS',
    createdByUserId: json['createdByUserId'] as String,
    createdByName: json['createdByName'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    idempotencyKey: json['idempotencyKey'] as String,
    syncStatus: SyncStatus.values.firstWhere(
      (s) => s.name == json['syncStatus'],
      orElse: () => SyncStatus.localOnly,
    ),
  );
}

class Supplier {
  const Supplier({
    required this.id,
    required this.shopId,
    required this.name,
    required this.phone,
    required this.category,
    required this.outstandingPayablePaise,
    this.lastPurchaseAt,
  });

  final String id;
  final String shopId;
  final String name;
  final String phone;
  final String category;
  final int outstandingPayablePaise;
  final DateTime? lastPurchaseAt;

  Supplier copyWith({int? outstandingPayablePaise, DateTime? lastPurchaseAt}) {
    return Supplier(
      id: id,
      shopId: shopId,
      name: name,
      phone: phone,
      category: category,
      outstandingPayablePaise:
          outstandingPayablePaise ?? this.outstandingPayablePaise,
      lastPurchaseAt: lastPurchaseAt ?? this.lastPurchaseAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'name': name,
    'phone': phone,
    'category': category,
    'outstandingPayablePaise': outstandingPayablePaise,
    'lastPurchaseAt': lastPurchaseAt?.toIso8601String(),
  };

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String,
    category: json['category'] as String,
    outstandingPayablePaise: (json['outstandingPayablePaise'] as int?) ?? 0,
    lastPurchaseAt: json['lastPurchaseAt'] != null
        ? DateTime.parse(json['lastPurchaseAt'] as String)
        : null,
  );
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.shopId,
    required this.category,
    required this.amountPaise,
    required this.paymentMethod,
    required this.description,
    required this.recordedByUserId,
    required this.recordedByName,
    required this.createdAt,
    required this.idempotencyKey,
  });

  final String id;
  final String shopId;
  final String category;
  final int amountPaise;
  final PaymentMethod paymentMethod;
  final String description;
  final String recordedByUserId;
  final String recordedByName;
  final DateTime createdAt;
  final String idempotencyKey;

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'category': category,
    'amountPaise': amountPaise,
    'paymentMethod': paymentMethod.name,
    'description': description,
    'recordedByUserId': recordedByUserId,
    'recordedByName': recordedByName,
    'createdAt': createdAt.toIso8601String(),
    'idempotencyKey': idempotencyKey,
  };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    category: json['category'] as String,
    amountPaise: (json['amountPaise'] as int?) ?? 0,
    paymentMethod: PaymentMethod.fromName(json['paymentMethod'] as String),
    description: json['description'] as String,
    recordedByUserId: json['recordedByUserId'] as String,
    recordedByName: json['recordedByName'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    idempotencyKey: json['idempotencyKey'] as String,
  );
}

class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.shopId,
    required this.actorUserId,
    required this.actorName,
    required this.actorRole,
    required this.action,
    required this.targetSummary,
    required this.createdAt,
    this.amountPaise,
  });

  final String id;
  final String shopId;
  final String actorUserId;
  final String actorName;
  final ShopRole actorRole;
  final String action;
  final String targetSummary;
  final int? amountPaise;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'actorUserId': actorUserId,
    'actorName': actorName,
    'actorRole': actorRole.wireName,
    'action': action,
    'targetSummary': targetSummary,
    'amountPaise': amountPaise,
    'createdAt': createdAt.toIso8601String(),
  };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
    id: json['id'] as String,
    shopId: json['shopId'] as String,
    actorUserId: json['actorUserId'] as String,
    actorName: json['actorName'] as String,
    actorRole: ShopRole.fromWireName(json['actorRole'] as String),
    action: json['action'] as String,
    targetSummary: json['targetSummary'] as String,
    amountPaise: json['amountPaise'] as int?,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class OfflineSyncItem {
  const OfflineSyncItem({
    required this.id,
    required this.shopId,
    required this.operationType,
    required this.summary,
    required this.idempotencyKey,
    required this.status,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  final String id;
  final String shopId;
  final String operationType;
  final String summary;
  final String idempotencyKey;
  final SyncStatus status;
  final int attempts;
  final String? lastError;
  final DateTime createdAt;

  OfflineSyncItem copyWith({
    SyncStatus? status,
    int? attempts,
    String? lastError,
  }) {
    return OfflineSyncItem(
      id: id,
      shopId: shopId,
      operationType: operationType,
      summary: summary,
      idempotencyKey: idempotencyKey,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'shopId': shopId,
    'operationType': operationType,
    'summary': summary,
    'idempotencyKey': idempotencyKey,
    'status': status.name,
    'attempts': attempts,
    'lastError': lastError,
    'createdAt': createdAt.toIso8601String(),
  };

  factory OfflineSyncItem.fromJson(Map<String, dynamic> json) =>
      OfflineSyncItem(
        id: json['id'] as String,
        shopId: json['shopId'] as String,
        operationType: json['operationType'] as String,
        summary: json['summary'] as String,
        idempotencyKey: json['idempotencyKey'] as String,
        status: SyncStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => SyncStatus.pendingSync,
        ),
        attempts: (json['attempts'] as int?) ?? 0,
        lastError: json['lastError'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
