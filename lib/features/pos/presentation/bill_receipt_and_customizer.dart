import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

/// Displays the shop's uploaded custom logo (when configured) or defaults cleanly
/// to the built-in VyaparVoice brand asset.
class ShopLogoImage extends StatelessWidget {
  const ShopLogoImage({
    super.key,
    required this.shop,
    this.customLogoBase64Override,
    this.size = 56,
    this.borderRadius = 12,
  });

  final ShopProfile? shop;
  final String? customLogoBase64Override;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final b64 = customLogoBase64Override ?? shop?.customLogoBase64;
    if (b64 != null && b64.isNotEmpty) {
      try {
        final bytes = base64Decode(b64);
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallbackAsset(),
          ),
        );
      } catch (_) {
        return _fallbackAsset();
      }
    }
    return _fallbackAsset();
  }

  Widget _fallbackAsset() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/images/vyapar_voice_logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.storefront_rounded,
          size: size * 0.78,
          color: VyaparColors.deepTeal,
        ),
      ),
    );
  }
}

/// Builds a valid NPCI UPI deep link (`upi://pay?...`) for scannable QR codes
/// and PhonePe / Paytm / GPay / FamPay app launches.
String buildUpiPayUri({
  required String upiId,
  required String payeeName,
  required int amountPaise,
  String? note,
}) {
  final cleanUpi = (upiId.trim().isEmpty || upiId == 'Not configured')
      ? 'shop@upi'
      : upiId.trim();
  final params = <String, String>{
    'pa': cleanUpi,
    'pn': payeeName.trim().isEmpty ? 'VyaparVoice Shop' : payeeName.trim(),
    'cu': 'INR',
  };
  if (amountPaise > 0) {
    params['am'] = (amountPaise / 100).toStringAsFixed(2);
  }
  if (note != null && note.trim().isNotEmpty) {
    params['tn'] = note.trim();
  }
  return Uri(scheme: 'upi', host: 'pay', queryParameters: params).toString();
}

/// Reusable scannable UPI QR widget backed by `qr_flutter`.
class VyaparUpiQrCode extends StatelessWidget {
  const VyaparUpiQrCode({
    super.key,
    required this.upiId,
    required this.payeeName,
    required this.amountPaise,
    this.size = 116,
    this.note,
  });

  final String upiId;
  final String payeeName;
  final int amountPaise;
  final double size;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final uri = buildUpiPayUri(
      upiId: upiId,
      payeeName: payeeName,
      amountPaise: amountPaise,
      note: note,
    );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: VyaparColors.borderLight),
      ),
      child: QrImageView(
        data: uri,
        version: QrVersions.auto,
        size: size,
        backgroundColor: Colors.white,
        gapless: true,
      ),
    );
  }
}

/// Opens the One-Time Shop Bill / Invoice Customizer dialog (and lets users
/// edit shop name, logo visibility, address, GSTIN, UPI QR, tagline & footer anytime).
Future<bool> showBillTemplateCustomizerDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final shop = ref.read(shopControllerProvider).activeShop;
  if (shop == null) return false;

  final nameCtrl = TextEditingController(text: shop.name);
  final phoneCtrl = TextEditingController(text: shop.ownerPhone);
  final addrCtrl = TextEditingController(text: shop.address);
  final cityCtrl = TextEditingController(text: shop.city);
  final stateCtrl = TextEditingController(text: shop.state);
  final pinCtrl = TextEditingController(text: shop.pinCode);
  final gstinCtrl = TextEditingController(text: shop.gstin ?? '');
  final upiCtrl = TextEditingController(
    text: shop.settlementUpiId == 'Not configured' ? '' : shop.settlementUpiId,
  );
  final taglineCtrl = TextEditingController(text: shop.billHeaderTagline);
  final footerCtrl = TextEditingController(text: shop.billFooterNote);
  var showLogo = shop.showLogoOnBill;
  var showGst = shop.showGstOnBill;
  var showQr = shop.showUpiQrOnBill;
  var style = shop.billTemplateStyle;
  String? pickedLogoB64 = shop.customLogoBase64;
  var clearLogo = false;
  String? error;
  var saved = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => AlertDialog(
        title: const Text('Customize Shop Bill Template'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Set your shop details & logo once — all future POS & Voice bills use this automatically (you can edit anytime).',
                  style: TextStyle(
                    fontSize: 12,
                    color: VyaparColors.slateMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: VyaparColors.softMintLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: VyaparColors.borderLight),
                  ),
                  child: Row(
                    children: [
                      ShopLogoImage(
                        shop: shop,
                        customLogoBase64Override: clearLogo
                            ? ''
                            : pickedLogoB64,
                        size: 52,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ElevatedButton.icon(
                              key: const ValueKey('upload_shop_logo_btn'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                minimumSize: const Size(0, 36),
                              ),
                              onPressed: () async {
                                final file = await FilePicker.pickFile(
                                  type: FileType.image,
                                );
                                if (file == null) return;
                                final bytes = await file.readAsBytes();
                                if (bytes.length > 1500 * 1024) {
                                  setModalState(
                                    () => error =
                                        'Logo image must be under 1.5 MB.',
                                  );
                                  return;
                                }
                                setModalState(() {
                                  pickedLogoB64 = base64Encode(bytes);
                                  clearLogo = false;
                                  showLogo = true;
                                  error = null;
                                });
                              },
                              icon: const Icon(Icons.upload_rounded, size: 16),
                              label: const Text(
                                'Upload Logo',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                            if (pickedLogoB64 != null &&
                                pickedLogoB64!.isNotEmpty &&
                                !clearLogo)
                              TextButton(
                                onPressed: () => setModalState(() {
                                  pickedLogoB64 = null;
                                  clearLogo = true;
                                }),
                                child: const Text(
                                  'Reset Default',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('80mm Thermal Receipt'),
                      selected: style == 'thermal',
                      onSelected: (_) => setModalState(() => style = 'thermal'),
                    ),
                    ChoiceChip(
                      label: const Text('GST Tax Invoice (A4)'),
                      selected: style == 'gst_a4',
                      onSelected: (_) => setModalState(() => style = 'gst_a4'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Shop Name *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: taglineCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Header Tagline / FSSAI / Prop. (Optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: gstinCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'GSTIN (Optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Shop Phone *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Street Address',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cityCtrl,
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: stateCtrl,
                        decoration: const InputDecoration(labelText: 'State'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 90,
                      child: TextField(
                        controller: pinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'PIN'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: upiCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Shop UPI ID (for QR Code)',
                    hintText: 'yourshop@okicici',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: footerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bill Footer Note',
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Shop Logo on Bill'),
                  value: showLogo,
                  onChanged: (v) => setModalState(() => showLogo = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show CGST / SGST Breakdown'),
                  value: showGst,
                  onChanged: (v) => setModalState(() => showGst = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Scannable UPI QR Code'),
                  value: showQr,
                  onChanged: (v) => setModalState(() => showQr = v),
                ),
                if (error != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    error!,
                    style: const TextStyle(
                      color: VyaparColors.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            key: const ValueKey('save_bill_template_btn'),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) {
                setModalState(() => error = 'Shop Name is required.');
                return;
              }
              try {
                await ref
                    .read(shopControllerProvider.notifier)
                    .updateBillCustomization(
                      shopName: nameCtrl.text,
                      phone: phoneCtrl.text,
                      address: addrCtrl.text,
                      city: cityCtrl.text,
                      stateName: stateCtrl.text,
                      pinCode: pinCtrl.text,
                      upiId: upiCtrl.text,
                      gstin: gstinCtrl.text,
                      billHeaderTagline: taglineCtrl.text,
                      billFooterNote: footerCtrl.text,
                      showLogoOnBill: showLogo,
                      showGstOnBill: showGst,
                      showUpiQrOnBill: showQr,
                      billTemplateStyle: style,
                      customLogoBase64: pickedLogoB64,
                      clearCustomLogo: clearLogo,
                    );
                saved = true;
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                setModalState(() => error = e.toString());
              }
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save Bill Setup'),
          ),
        ],
      ),
    ),
  );

  return saved;
}

/// Shows the customized GST / Thermal Tax Invoice receipt dialog with real UPI
/// QR code and a direct **Edit Bill** action so the shopkeeper can tweak template info anytime.
Future<void> showVyaparReceiptDialog(
  BuildContext context,
  WidgetRef ref,
  SaleRecord sale,
) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Consumer(
      builder: (ctx, innerRef, _) {
        final state = innerRef.watch(shopControllerProvider);
        final shop = state.activeShop;
        if (shop == null) return const SizedBox.shrink();

        final upiId = shop.settlementUpiId == 'Not configured'
            ? 'vyaparvoice@upi'
            : shop.settlementUpiId;
        final isGstA4 = shop.billTemplateStyle == 'gst_a4';

        // Compute inclusive CGST/SGST display breakdown when enabled.
        final baseExclGstPaise = shop.showGstOnBill
            ? (sale.totalPaise / 1.05).round()
            : sale.totalPaise;
        final gstTotalPaise = sale.totalPaise - baseExclGstPaise;
        final halfGst = gstTotalPaise ~/ 2;
        final otherHalfGst = gstTotalPaise - halfGst;
        final dateStr = DateFormat(
          'dd-MMM-yyyy  hh:mm a',
        ).format(sale.createdAt);

        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          title: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: VyaparColors.success,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bill ${sale.invoiceNumber} Saved',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          content: SizedBox(
            width: 390,
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isGstA4
                        ? VyaparColors.charcoal.withValues(alpha: 0.45)
                        : VyaparColors.borderLight,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (shop.showLogoOnBill) ...[
                      ShopLogoImage(shop: shop, size: 58, borderRadius: 12),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      shop.name.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                        color: VyaparColors.charcoal,
                      ),
                    ),
                    if (shop.billHeaderTagline.isNotEmpty)
                      Text(
                        shop.billHeaderTagline,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: VyaparColors.charcoal,
                        ),
                      ),
                    if (shop.gstin != null && shop.gstin!.isNotEmpty)
                      Text(
                        'GSTIN: ${shop.gstin}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: VyaparColors.charcoal,
                        ),
                      ),
                    Text(
                      [
                        if (shop.address.isNotEmpty) shop.address,
                        if (shop.city.isNotEmpty) shop.city,
                        if (shop.state.isNotEmpty) shop.state,
                        if (shop.pinCode.isNotEmpty) shop.pinCode,
                      ].join(', '),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        color: VyaparColors.slateMuted,
                      ),
                    ),
                    Text(
                      'Ph: ${shop.ownerPhone}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: VyaparColors.slateMuted,
                      ),
                    ),
                    const Divider(height: 16),
                    Text(
                      isGstA4 ? 'GST TAX INVOICE' : 'BILL / RECEIPT',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Bill: ${sale.invoiceNumber}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            dateStr,
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: VyaparColors.slateMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Customer: ${sale.customerName ?? 'Walk-in Customer'} • ${sale.paymentMethod.label}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    const Divider(height: 14),
                    Row(
                      children: const [
                        Expanded(
                          flex: 5,
                          child: Text(
                            'Item',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Qty',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            'Amount',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ...sale.items.map((item) {
                      final qtyTxt =
                          item.quantity == item.quantity.roundToDouble()
                          ? item.quantity.toInt().toString()
                          : item.quantity.toString();
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.5),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                item.productName,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$qtyTxt ${item.unit}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                formatInrFromPaise(item.lineTotalPaise),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 14),
                    if (sale.discountPaise > 0)
                      _BillRow(
                        'Discount',
                        '-${formatInrFromPaise(sale.discountPaise)}',
                      ),
                    if (shop.showGstOnBill) ...[
                      _BillRow(
                        'Taxable Subtotal',
                        formatInrFromPaise(baseExclGstPaise),
                      ),
                      _BillRow('CGST (2.5%)', formatInrFromPaise(halfGst)),
                      _BillRow('SGST (2.5%)', formatInrFromPaise(otherHalfGst)),
                    ],
                    const SizedBox(height: 4),
                    _BillRow(
                      'GRAND TOTAL PAYABLE',
                      formatInrFromPaise(sale.totalPaise),
                      bold: true,
                    ),
                    if (shop.showUpiQrOnBill) ...[
                      const Divider(height: 18),
                      Text(
                        'SCAN TO PAY ${formatInrFromPaise(sale.totalPaise)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: VyaparColors.deepTeal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      VyaparUpiQrCode(
                        upiId: upiId,
                        payeeName: shop.name,
                        amountPaise: sale.totalPaise,
                        note: 'Bill ${sale.invoiceNumber}',
                        size: 118,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Payee: ${shop.name}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'UPI ID: $upiId',
                        style: const TextStyle(
                          fontSize: 11,
                          color: VyaparColors.slateMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'GPay  •  PhonePe  •  Paytm  •  BHIM  •  FamPay',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: VyaparColors.deepTeal,
                        ),
                      ),
                    ],
                    const Divider(height: 16),
                    Text(
                      shop.billFooterNote,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: VyaparColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton.icon(
              key: const ValueKey('edit_bill_info_btn'),
              onPressed: () => showBillTemplateCustomizerDialog(ctx, innerRef),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit Bill'),
            ),
            TextButton.icon(
              onPressed: () async {
                final text = [
                  shop.name,
                  if (shop.gstin != null && shop.gstin!.isNotEmpty)
                    'GSTIN: ${shop.gstin}',
                  'Bill: ${sale.invoiceNumber} ($dateStr)',
                  ...sale.items.map(
                    (i) =>
                        '${i.productName} x ${i.quantity} ${i.unit} = ${formatInrFromPaise(i.lineTotalPaise)}',
                  ),
                  'Total: ${formatInrFromPaise(sale.totalPaise)}',
                  'UPI: $upiId',
                  shop.billFooterNote,
                ].join('\n');
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Bill text copied!')),
                  );
                }
              },
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Copy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    ),
  );
}

class _BillRow extends StatelessWidget {
  const _BillRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? 12.5 : 11.5,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 13 : 11.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: bold ? VyaparColors.deepTeal : VyaparColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}
