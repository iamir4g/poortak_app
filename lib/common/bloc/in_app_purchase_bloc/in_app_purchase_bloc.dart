import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poortak/common/bloc/in_app_purchase_bloc/bazaar_quote_policy.dart';
import 'package:poortak/common/models/bazaar_checkout_item.dart';
import 'package:poortak/common/models/bazaar_purchase_result.dart';
import 'package:poortak/common/resources/data_state.dart';
import 'package:poortak/common/services/cafe_bazaar_purchase_service.dart';
import 'package:poortak/config/app_flavor.dart';
import 'package:poortak/config/env.dart';
import 'package:poortak/featueres/feature_profile/data/models/payment_history_model.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_bloc.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_event.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/bazaar_quote_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/repositories/shopping_cart_repository.dart';
import 'package:poortak/featueres/feature_shopping_cart/utils/cafebazaar_payment_errors.dart';
import 'package:poortak/locator.dart';

part 'in_app_purchase_event.dart';
part 'in_app_purchase_state.dart';

class InAppPurchaseBloc extends Bloc<InAppPurchaseEvent, InAppPurchaseState> {
  final CafeBazaarPurchaseService _service;
  final ShoppingCartRepository _cartRepository;

  InAppPurchaseBloc({
    required CafeBazaarPurchaseService service,
    required ShoppingCartRepository cartRepository,
  })  : _service = service,
        _cartRepository = cartRepository,
        super(const InAppPurchaseInitial()) {
    on<ConnectInAppPurchaseEvent>(_onConnect);
    on<PurchaseProductsEvent>(_onPurchaseProducts);
    on<DisconnectInAppPurchaseEvent>(_onDisconnect);
  }

  Future<void> _onConnect(
    ConnectInAppPurchaseEvent event,
    Emitter<InAppPurchaseState> emit,
  ) async {
    if (!AppFlavor.useBazaarIap) {
      emit(const InAppPurchaseUnavailable());
      return;
    }

    emit(const InAppPurchaseConnecting());
    try {
      await _service.connect();
      emit(const InAppPurchaseConnected());
    } catch (e) {
      debugPrint('🛒 [Bazaar] bloc connect error: $e');
      emit(InAppPurchaseError(e.toString()));
    }
  }

  Future<void> _onPurchaseProducts(
    PurchaseProductsEvent event,
    Emitter<InAppPurchaseState> emit,
  ) async {
    if (!AppFlavor.useBazaarIap) {
      emit(const InAppPurchaseError(
        'پرداخت درون‌برنامه‌ای بازار فقط در نسخه اندروید کافه بازار فعال است',
      ));
      return;
    }

    final items = <BazaarCheckoutItem>[];
    final seenSkus = <String>{};
    for (final item in event.items) {
      final sku = item.bazaarSku.trim();
      final type = item.productType.trim();
      if (sku.isEmpty || type.isEmpty) continue;
      if (seenSkus.add(sku)) {
        items.add(BazaarCheckoutItem(bazaarSku: sku, productType: type));
      }
    }

    if (items.isEmpty) {
      emit(const InAppPurchaseError(
        'شناسه یا نوع محصول بازار برای این آیتم‌ها تنظیم نشده',
      ));
      return;
    }

    emit(InAppPurchasePurchasing(items.first.bazaarSku));
    try {
      await _service.ensureConnected();
      final alreadyOwned = await _service.getPurchasedProducts();
      final purchases = <BazaarPurchaseResult>[];
      Datum? lastPayment;
      final requestedPoints = event.pointsToSpend ?? 0;

      for (var i = 0; i < items.length; i++) {
        final item = items[i];
        final sku = item.bazaarSku;
        emit(InAppPurchasePurchasing(sku));

        BazaarPurchaseResult? existing;
        for (final owned in alreadyOwned) {
          if (owned.productId == sku) {
            existing = owned;
            break;
          }
        }

        final needsQuote = shouldRequestBazaarQuote(
          pointsToSpend: requestedPoints,
          requireOwnershipQuote: event.requireOwnershipQuote,
          alreadyOwned: existing != null,
          isSingleSkuFirstItem: i == 0 && items.length == 1,
        );

        String? nonce;
        String dynamicPriceToken = '';

        if (needsQuote) {
          final reused = _tryReuseQuote(event);
          if (reused != null) {
            nonce = reused.$1;
            dynamicPriceToken = reused.$2;
            debugPrint(
              '🛒 [Bazaar] reusing cart quote — '
              'nonce=(set) tokenLen=${dynamicPriceToken.length} '
              'tokenPrefix=${dynamicPriceToken.length > 12 ? dynamicPriceToken.substring(0, 12) : dynamicPriceToken}…',
            );
          } else {
            final allowFree = Env.allowFreePurchaseEnabled;
            final quoteResult = await _cartRepository.createBazaarQuote(
              productType: item.productType,
              bazaarSku: sku,
              pointsToSpend: requestedPoints,
              allowFreePurchase: allowFree,
              referrerCode: allowFree ? event.referrerCode : null,
            );
            if (quoteResult is! DataSuccess<BazaarQuoteData> ||
                quoteResult.data == null) {
              final code = quoteResult.errorCode;
              if (shouldUseFreeCheckoutForQuoteFailure(
                requireOwnershipQuote: event.requireOwnershipQuote,
                pointsToSpend: requestedPoints,
                errorCode: code,
              )) {
                emit(const InAppPurchaseFreeCheckoutRequired());
                return;
              }
              if (code == CafeBazaarPaymentErrors.serviceUnavailable &&
                  !event.requireOwnershipQuote) {
                debugPrint(
                  '🛒 [Bazaar] quote unavailable — falling back to full price',
                );
              } else if (code == CafeBazaarPaymentErrors.serviceUnavailable &&
                  event.requireOwnershipQuote) {
                emit(InAppPurchaseError(
                  'سرویس قیمت‌گذاری بازار در دسترس نیست. کمی بعد دوباره تلاش کنید',
                  errorCode: code,
                ));
                return;
              } else {
                emit(InAppPurchaseError(
                  quoteResult.error ??
                      CafeBazaarPaymentErrors.userMessageFor(code),
                  errorCode: code,
                ));
                return;
              }
            } else {
              final quoted = quoteResult.data!;
              if (quoted.isFree) {
                final paymentId = quoted.paymentId ?? '';
                if (paymentId.isEmpty) {
                  emit(const InAppPurchaseError(
                    'ثبت خرید رایگان تأیید نشد. با پشتیبانی تماس بگیرید',
                  ));
                  return;
                }
                emit(InAppPurchaseFreeSuccess(paymentId));
                return;
              }
              if (quoted.finalPrice <= 0) {
                emit(const InAppPurchaseFreeCheckoutRequired());
                return;
              }
              if (quoted.isExpired) {
                emit(const InAppPurchaseError(
                  'تخفیف امتیاز منقضی شد؛ دوباره محاسبه کنید',
                  errorCode: CafeBazaarPaymentErrors.dynamicPriceInvalid,
                ));
                return;
              }
              nonce = quoted.nonce.trim();
              dynamicPriceToken = quoted.token.trim();
              debugPrint(
                '🛒 [Bazaar] fresh quote — '
                'tokenLen=${dynamicPriceToken.length} '
                'tokenPrefix=${dynamicPriceToken.length > 12 ? dynamicPriceToken.substring(0, 12) : dynamicPriceToken}…',
              );
            }
          }
        }

        late final BazaarPurchaseResult result;
        if (existing != null) {
          debugPrint('🛒 [Bazaar] already owned: $sku — fulfilling via direct');
          result = existing;
          // Owned purchases cannot carry a fresh dynamic-price discount.
          nonce = null;
          dynamicPriceToken = '';
        } else {
          try {
            result = await _service.purchase(
              sku,
              payload: event.payload ?? '',
              dynamicPriceToken: dynamicPriceToken,
            );
          } catch (e) {
            if (dynamicPriceToken.isNotEmpty &&
                nonce != null &&
                _isUserCancelled(e)) {
              await _rejectQuoteQuietly(nonce);
            }
            if (dynamicPriceToken.isNotEmpty &&
                CafeBazaarPaymentErrors.shouldFallbackFullPrice(e) &&
                shouldFallbackFullPriceOnDynamicPriceFailure(
                  requireOwnershipQuote: event.requireOwnershipQuote,
                )) {
              debugPrint(
                '🛒 [Bazaar] dynamic price rejected/unsupported — '
                'full-price fallback. error=$e',
              );
              nonce = null;
              result = await _service.purchase(
                sku,
                payload: event.payload ?? '',
              );
            } else if (event.requireOwnershipQuote &&
                dynamicPriceToken.isNotEmpty &&
                CafeBazaarPaymentErrors.shouldFallbackFullPrice(e)) {
              emit(const InAppPurchaseError(
                'تخفیف مالکیت روی بازار اعمال نشد. دوباره تلاش کنید یا با پشتیبانی تماس بگیرید',
              ));
              return;
            } else {
              rethrow;
            }
          }
        }

        if (result.productId.trim() != sku) {
          emit(InAppPurchaseError(
            'محصول خریداری‌شده با سبد خرید مطابقت ندارد '
            '(${result.productId} ≠ $sku)',
          ));
          return;
        }

        final settle = await _cartRepository.verifyBazaarPurchase(
          result,
          productType: item.productType,
          referrerCode: event.referrerCode,
          nonce: nonce,
        );

        if (settle is DataFailed<Datum?>) {
          emit(InAppPurchaseError(
            '${settle.error ?? CafeBazaarPaymentErrors.userMessageFor(settle.errorCode)}\n'
            'در صورت کسر وجه با پشتیبانی تماس بگیرید.',
            errorCode: settle.errorCode,
          ));
          return;
        }

        if (settle is DataSuccess<Datum?>) {
          lastPayment = settle.data ?? lastPayment;
        }
        purchases.add(result);
      }

      emit(InAppPurchaseSuccess(purchases, payment: lastPayment));
    } catch (e) {
      debugPrint('🛒 [Bazaar] purchase error: $e');
      emit(InAppPurchaseError(_friendlyError(e)));
    }
  }

  /// Returns `(nonce, token)` when the event carries a still-valid quote.
  (String, String)? _tryReuseQuote(PurchaseProductsEvent event) {
    final nonce = event.quoteNonce?.trim() ?? '';
    final token = event.quoteToken?.trim() ?? '';
    if (nonce.isEmpty || token.isEmpty) return null;
    final expiresAt = event.quoteExpiresAt;
    if (expiresAt != null &&
        DateTime.now().toUtc().isAfter(expiresAt.toUtc())) {
      debugPrint('🛒 [Bazaar] reused quote expired — will re-quote');
      return null;
    }
    return (nonce, token);
  }

  Future<void> _onDisconnect(
    DisconnectInAppPurchaseEvent event,
    Emitter<InAppPurchaseState> emit,
  ) async {
    await _service.disconnect();
    emit(const InAppPurchaseUnavailable());
  }

  bool _isUserCancelled(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('cancel') ||
        text.contains('لغو') ||
        text.contains('purchase_cancelled');
  }

  /// Releases held points when a quoted Bazaar purchase is cancelled. Best
  /// effort: the hold also self-releases at the quote's expiry, so failures
  /// are only logged. Nothing is shown to the user.
  Future<void> _rejectQuoteQuietly(String nonce) async {
    for (var attempt = 1; attempt <= 2; attempt++) {
      final result = await _cartRepository.rejectBazaarQuote(nonce);
      if (result is DataSuccess) {
        debugPrint('🛒 [Bazaar] quote rejected attempt=$attempt');
        if (result.data != null && result.data!.releasedPoints > 0) {
          locator<UserPointsTotalBloc>().add(LoadUserPointsTotalEvent());
        }
        return;
      }
      debugPrint(
        '🛒 [Bazaar] quote reject failed attempt=$attempt: '
        '${(result as DataFailed).error}',
      );
    }
  }

  String _friendlyError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('cancel') ||
        text.contains('لغو') ||
        text.contains('purchase_cancelled')) {
      return 'خرید لغو شد';
    }
    if (text.contains('نامعتبر') ||
        text.contains('failed_to_begin_flow') ||
        text.contains('dynamic')) {
      return 'توکن تخفیف بازار پذیرفته نشد';
    }
    if (text.contains('not connected') || text.contains('bazaar')) {
      return 'لطفا برنامه کافه بازار را نصب و وارد حساب شوید';
    }
    if (error is PlatformException) {
      return error.message ?? error.code;
    }
    return error.toString();
  }
}
