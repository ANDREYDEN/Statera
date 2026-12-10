import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'currency_info.g.dart';

@JsonSerializable()
class CurrencyInfo extends Equatable {
  final String code;

  /// Falls back to the [code] when a record has no sign.
  @JsonKey(readValue: _fallBackToCode)
  final String sign;

  const CurrencyInfo({required this.code, required this.sign});

  static const cad = CurrencyInfo(code: 'CAD', sign: '\$');

  static const _legacySignCodes = {'\$': 'CAD', '€': 'EUR'};

  factory CurrencyInfo.fromJson(Map<String, dynamic> json) =>
      _$CurrencyInfoFromJson(json);

  /// Parses the nested `currency` map of a Firestore record. Older records
  /// only have a top-level `currencySign`, passed as [legacySign].
  static CurrencyInfo fromFirestore(Object? data, {String? legacySign}) {
    if (data is Map) {
      return CurrencyInfo.fromJson(Map<String, dynamic>.from(data));
    }

    if (legacySign != null) {
      return CurrencyInfo(
        code: _legacySignCodes[legacySign] ?? cad.code,
        sign: legacySign,
      );
    }

    return cad;
  }

  Map<String, dynamic> toJson() => _$CurrencyInfoToJson(this);

  String render(double value) => '$sign${value.toStringAsFixed(2)}';

  @override
  List<Object?> get props => [code, sign];

  @override
  String toString() => '$code ($sign)';

  static Object? _fallBackToCode(Map json, String key) =>
      json[key] ?? json['code'];
}
