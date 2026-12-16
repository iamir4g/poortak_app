import 'package:poortak/common/utils/money_utils.dart';

class BazaarQuoteRejectModel {
  final bool ok;
  final BazaarQuoteRejectData data;

  const BazaarQuoteRejectModel({
    required this.ok,
    required this.data,
  });

  factory BazaarQuoteRejectModel.fromJson(Map<String, dynamic> json) {
    return BazaarQuoteRejectModel(
      ok: json['ok'] == true,
      data: BazaarQuoteRejectData.fromJson(
        (json['data'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
    );
  }
}

class BazaarQuoteRejectData {
  final String nonce;
  final int releasedPoints;
  final int remainingPoints;

  const BazaarQuoteRejectData({
    required this.nonce,
    required this.releasedPoints,
    required this.remainingPoints,
  });

  factory BazaarQuoteRejectData.fromJson(Map<String, dynamic> json) {
    return BazaarQuoteRejectData(
      nonce: json['nonce']?.toString() ?? '',
      releasedPoints: MoneyUtils.parseRial(json['releasedPoints']),
      remainingPoints: MoneyUtils.parseRial(json['remainingPoints']),
    );
  }
}
