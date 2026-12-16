import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poortak/common/models/bazaar_checkout_item.dart';
import 'package:poortak/common/resources/data_state.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_bloc.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_event.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/bazaar_quote_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/bazaar_quote_reject_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/repositories/shopping_cart_repository.dart';
import 'package:poortak/featueres/feature_shopping_cart/utils/cafebazaar_payment_errors.dart';
import 'package:poortak/locator.dart';

class CartPointsDiscountState {
  final bool panelOpen;
  final bool eligible;
  final int pointsToSpend;
  final int maxPoints;
  final BazaarCheckoutItem? item;
  final BazaarQuoteData? quote;
  final bool isQuoting;
  final String? error;
  final String? errorCode;
  final bool serviceUnavailable;
  final int? pointValueInRials;

  const CartPointsDiscountState({
    this.panelOpen = false,
    this.eligible = false,
    this.pointsToSpend = 0,
    this.maxPoints = 0,
    this.item,
    this.quote,
    this.isQuoting = false,
    this.error,
    this.errorCode,
    this.serviceUnavailable = false,
    this.pointValueInRials,
  });

  bool get hasActiveDiscount =>
      pointsToSpend > 0 && quote != null && !serviceUnavailable;

  CartPointsDiscountState copyWith({
    bool? panelOpen,
    bool? eligible,
    int? pointsToSpend,
    int? maxPoints,
    BazaarCheckoutItem? item,
    bool clearItem = false,
    BazaarQuoteData? quote,
    bool clearQuote = false,
    bool? isQuoting,
    String? error,
    bool clearError = false,
    String? errorCode,
    bool clearErrorCode = false,
    bool? serviceUnavailable,
    int? pointValueInRials,
    bool clearPointValue = false,
  }) {
    return CartPointsDiscountState(
      panelOpen: panelOpen ?? this.panelOpen,
      eligible: eligible ?? this.eligible,
      pointsToSpend: pointsToSpend ?? this.pointsToSpend,
      maxPoints: maxPoints ?? this.maxPoints,
      item: clearItem ? null : (item ?? this.item),
      quote: clearQuote ? null : (quote ?? this.quote),
      isQuoting: isQuoting ?? this.isQuoting,
      error: clearError ? null : (error ?? this.error),
      errorCode: clearErrorCode ? null : (errorCode ?? this.errorCode),
      serviceUnavailable: serviceUnavailable ?? this.serviceUnavailable,
      pointValueInRials: clearPointValue
          ? null
          : (pointValueInRials ?? this.pointValueInRials),
    );
  }
}

class CartPointsDiscountCubit extends Cubit<CartPointsDiscountState> {
  final ShoppingCartRepository _repository;
  Timer? _debounce;
  int _quoteGeneration = 0;
  String? _committedNonce;

  CartPointsDiscountCubit({required ShoppingCartRepository repository})
      : _repository = repository,
        super(const CartPointsDiscountState());

  void configureEligibility({
    required bool eligible,
    BazaarCheckoutItem? item,
    required int maxPoints,
  }) {
    final sameItem = state.item?.bazaarSku == item?.bazaarSku &&
        state.item?.productType == item?.productType;
    if (!eligible) {
      _debounce?.cancel();
      _releaseCurrentQuote();
      emit(const CartPointsDiscountState());
      return;
    }
    if (!sameItem) {
      _releaseCurrentQuote();
    }

    final clampedMax = maxPoints < 0 ? 0 : maxPoints;
    final points = sameItem
        ? state.pointsToSpend.clamp(0, clampedMax)
        : 0;
    emit(
      state.copyWith(
        eligible: true,
        item: item,
        maxPoints: clampedMax,
        pointsToSpend: points,
        clearQuote: !sameItem || points == 0,
        clearError: !sameItem,
        clearErrorCode: !sameItem,
        serviceUnavailable: sameItem ? state.serviceUnavailable : false,
        panelOpen: sameItem ? state.panelOpen : false,
      ),
    );
    if (sameItem && points > 0 && state.quote == null && !state.isQuoting) {
      _requestQuote(points);
    }
  }

  void togglePanel() {
    if (!state.eligible) return;
    emit(state.copyWith(panelOpen: !state.panelOpen));
  }

  /// One-tap: spend all remaining points and quote immediately (no debounce).
  Future<void> applyAllPoints() async {
    if (!state.eligible || state.maxPoints <= 0) return;
    _debounce?.cancel();
    _releaseCurrentQuote();
    final max = state.maxPoints;
    emit(
      state.copyWith(
        pointsToSpend: max,
        clearQuote: true,
        clearError: true,
        clearErrorCode: true,
        serviceUnavailable: false,
        isQuoting: true,
        panelOpen: false,
      ),
    );
    await _requestQuote(max);
  }

  /// Clear applied points / quote.
  void clearPoints() {
    _debounce?.cancel();
    _quoteGeneration++;
    _releaseCurrentQuote();
    emit(
      state.copyWith(
        pointsToSpend: 0,
        clearQuote: true,
        clearError: true,
        clearErrorCode: true,
        serviceUnavailable: false,
        isQuoting: false,
        panelOpen: false,
        clearPointValue: true,
      ),
    );
  }

  /// Toggle: apply all if none active, otherwise clear.
  Future<void> toggleApplyAllPoints() async {
    if (!state.eligible) return;
    if (state.hasActiveDiscount || state.pointsToSpend > 0) {
      clearPoints();
      return;
    }
    await applyAllPoints();
  }

  void setPointsToSpend(int value) {
    if (!state.eligible) return;
    final clamped = value.clamp(0, state.maxPoints);
    _releaseCurrentQuote();
    emit(
      state.copyWith(
        pointsToSpend: clamped,
        clearQuote: clamped == 0,
        clearError: true,
        clearErrorCode: true,
        serviceUnavailable: false,
        isQuoting: clamped > 0,
      ),
    );
    _debounce?.cancel();
    if (clamped == 0) {
      emit(state.copyWith(isQuoting: false, clearQuote: true));
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _requestQuote(clamped);
    });
  }

  Future<void> retryQuote() async {
    if (state.pointsToSpend <= 0) return;
    await _requestQuote(state.pointsToSpend);
  }

  Future<void> _requestQuote(int pointsToSpend) async {
    final item = state.item;
    if (item == null || pointsToSpend <= 0) {
      emit(state.copyWith(isQuoting: false, clearQuote: true));
      return;
    }

    final generation = ++_quoteGeneration;
    _committedNonce = null;
    emit(
      state.copyWith(
        isQuoting: true,
        clearError: true,
        clearErrorCode: true,
        serviceUnavailable: false,
      ),
    );

    final result = await _repository.createBazaarQuote(
      productType: item.productType,
      bazaarSku: item.bazaarSku,
      pointsToSpend: pointsToSpend,
    );

    if (generation != _quoteGeneration || isClosed) {
      if (result is DataSuccess<BazaarQuoteData> && result.data != null) {
        _releaseNonce(result.data!.nonce);
      }
      return;
    }

    if (result is DataSuccess<BazaarQuoteData> && result.data != null) {
      final quote = result.data!;
      emit(
        state.copyWith(
          isQuoting: false,
          quote: quote,
          pointsToSpend: quote.pointsSpent,
          pointValueInRials: quote.pointValueInRials,
          clearError: true,
          clearErrorCode: true,
          serviceUnavailable: false,
        ),
      );
      return;
    }

    final code = result.errorCode;
    if (code == CafeBazaarPaymentErrors.serviceUnavailable) {
      emit(
        state.copyWith(
          isQuoting: false,
          clearQuote: true,
          serviceUnavailable: true,
          error: result.error,
          errorCode: code,
          pointsToSpend: 0,
        ),
      );
      return;
    }

    if (code == CafeBazaarPaymentErrors.insufficientPoints) {
      emit(
        state.copyWith(
          isQuoting: false,
          clearQuote: true,
          error: result.error,
          errorCode: code,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isQuoting: false,
        clearQuote: true,
        error: result.error ?? 'خطا در محاسبه تخفیف امتیاز',
        errorCode: code,
      ),
    );
  }

  /// Call right before dispatching a Bazaar purchase that consumes the current
  /// quote. A committed quote is never released, because the server would
  /// refuse the token that the purchase is about to use.
  void commitQuoteForPayment() {
    _committedNonce = state.quote?.nonce.trim();
  }

  void reset() {
    _debounce?.cancel();
    _quoteGeneration++;
    _releaseCurrentQuote();
    _committedNonce = null;
    emit(const CartPointsDiscountState());
  }

  /// Releases the held points of the quote in state and drops it from state.
  void _releaseCurrentQuote() {
    final quote = state.quote;
    if (quote == null) return;
    _releaseNonce(quote.nonce);
    emit(state.copyWith(clearQuote: true));
  }

  /// Fire-and-forget release of a server-side point hold. Failures are
  /// ignored because the hold self-expires at the quote's expiry.
  void _releaseNonce(String? nonce) {
    final trimmed = nonce?.trim() ?? '';
    if (trimmed.isEmpty || trimmed == _committedNonce) return;
    unawaited(_rejectQuietly(trimmed));
  }

  Future<void> _rejectQuietly(String nonce) async {
    var result = await _repository.rejectBazaarQuote(nonce);
    if (result is DataFailed<BazaarQuoteRejectData>) {
      result = await _repository.rejectBazaarQuote(nonce);
    }
    if (result is DataSuccess<BazaarQuoteRejectData> &&
        (result.data?.releasedPoints ?? 0) > 0) {
      debugPrint('🛒 [Bazaar] released ${result.data!.releasedPoints} points');
      locator<UserPointsTotalBloc>().add(LoadUserPointsTotalEvent());
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    _releaseNonce(state.quote?.nonce);
    return super.close();
  }
}
