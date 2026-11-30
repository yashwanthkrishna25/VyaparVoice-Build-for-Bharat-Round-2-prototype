import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/shop_models.dart';
import '../../features/voice/domain/models/voice_intent.dart';
import '../../features/voice/domain/models/voice_language.dart';

/// Holds active OTP session handles for Web (`ConfirmationResult`) or Android (`verificationId`).
class PhoneOtpSession {
  const PhoneOtpSession({
    required this.phone,
    this.verificationId,
    this.webConfirmation,
    this.resendToken,
    this.autoVerified = false,
  });

  final String phone;
  final String? verificationId;
  final ConfirmationResult? webConfirmation;
  final int? resendToken;
  final bool autoVerified;
}

final phoneOtpSessionProvider =
    NotifierProvider<PhoneOtpSessionNotifier, PhoneOtpSession?>(
      PhoneOtpSessionNotifier.new,
    );

class PhoneOtpSessionNotifier extends Notifier<PhoneOtpSession?> {
  @override
  PhoneOtpSession? build() => null;

  void setSession(PhoneOtpSession? session) => state = session;
}

final firebaseCloudServiceProvider = Provider<FirebaseCloudService>(
  (ref) => FirebaseCloudService(),
);

/// Bridges Flutter client to Firebase Auth (Phone OTP), Cloud Firestore, and Cloud Functions.
class FirebaseCloudService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseFunctions get _functions =>
      FirebaseFunctions.instanceFor(region: 'asia-south1');

  User? get currentUser {
    try {
      return _auth.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<PhoneOtpSession> sendPhoneOtp(String phoneNumber) async {
    if (kIsWeb) {
      final confirmation = await _auth.signInWithPhoneNumber(phoneNumber);
      return PhoneOtpSession(phone: phoneNumber, webConfirmation: confirmation);
    }

    final completer = Completer<PhoneOtpSession>();
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpSession(phone: phoneNumber, autoVerified: true),
          );
        }
      },
      verificationFailed: (FirebaseAuthException error) {
        if (!completer.isCompleted) {
          completer.completeError(StateError(error.message ?? error.code));
        }
      },
      codeSent: (String verificationId, int? resendToken) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpSession(
              phone: phoneNumber,
              verificationId: verificationId,
              resendToken: resendToken,
            ),
          );
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        if (!completer.isCompleted) {
          completer.complete(
            PhoneOtpSession(phone: phoneNumber, verificationId: verificationId),
          );
        }
      },
    );
    return completer.future;
  }

  Future<UserCredential> verifyOtp({
    required PhoneOtpSession session,
    required String smsCode,
  }) async {
    if (session.webConfirmation != null) {
      return session.webConfirmation!.confirm(smsCode);
    }
    if (session.verificationId == null) {
      throw StateError('Missing verificationId. Request OTP again.');
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: session.verificationId!,
      smsCode: smsCode,
    );
    return _auth.signInWithCredential(credential);
  }

  /// Registers shop & owner membership in Firestore when user is signed into Firebase Auth.
  Future<void> syncRegisteredShop({
    required ShopProfile shop,
    required ShopMember owner,
  }) async {
    final user = currentUser;
    if (user == null) return;

    final shopRef = _firestore.collection('shops').doc(shop.shopId);
    final batch = _firestore.batch();
    batch.set(shopRef, {
      ...shop.toJson(),
      'ownerUid': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(shopRef.collection('shop_members').doc(user.uid), {
      ...owner.toJson(),
      'userId': user.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// Calls `processVoiceIntent` Cloud Function (Gemini) and parses structured JSON safely.
  Future<ProposedTransaction?> callGeminiVoiceIntent({
    required String shopId,
    required String transcript,
    required VoiceLanguage language,
    required String idempotencyKey,
  }) async {
    if (currentUser == null) return null;

    final callable = _functions.httpsCallable('processVoiceIntent');
    final response = await callable.call<Map<String, dynamic>>({
      'shopId': shopId,
      'transcript': transcript,
      'language': language.localeId,
    });

    final data = response.data;
    final intent = VoiceIntent.fromWireName(
      (data['intent'] as String?) ?? 'UNKNOWN',
    );
    final rawItems = (data['items'] as List?) ?? const [];
    final items = rawItems.map((item) {
      final m = Map<String, dynamic>.from(item as Map);
      return TransactionItem(
        name: (m['name'] as String?) ?? 'Item',
        quantity: (m['quantity'] as num?)?.toDouble(),
        unit: m['unit'] as String?,
      );
    }).toList();

    return ProposedTransaction(
      idempotencyKey: idempotencyKey,
      intent: intent,
      language: VoiceLanguage.fromLocale(
        (data['language'] as String?) ?? language.localeId,
      ),
      transcript: transcript,
      customerName: data['customer_name'] as String?,
      items: items,
      amountPaise: (data['amount_paise'] as num?)?.toInt(),
      missingFields: ((data['missing_fields'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      requiresConfirmation: (data['requires_confirmation'] as bool?) ?? true,
      isPreviewOnly: false,
    );
  }
}
