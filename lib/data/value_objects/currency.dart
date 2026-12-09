import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'currency.g.dart';

@JsonSerializable()
class Currency extends Equatable {
  final String code;

  @JsonKey(readValue: _fallBackToCode)
  final String sign;

  @JsonKey(includeToJson: false)
  final String? name;

  const Currency({required this.code, required this.sign, this.name});

  static const cad = Currency(code: 'CAD', sign: '\$', name: 'Canadian Dollar');

  static const _legacySignCodes = {'\$': 'CAD', '€': 'EUR'};

  factory Currency.fromJson(Map<String, dynamic> json) =>
      _$CurrencyFromJson(json);

  /// Parses the nested `currency` map of a Firestore record. Older records
  /// only have a top-level `currencySign`, passed as [legacySign].
  static Currency fromFirestore(Object? data, {String? legacySign}) {
    if (data is Map) return Currency.fromJson(Map<String, dynamic>.from(data));

    if (legacySign != null) {
      return Currency(
        code: _legacySignCodes[legacySign] ?? cad.code,
        sign: legacySign,
      );
    }

    return cad;
  }

  Map<String, dynamic> toJson() => _$CurrencyToJson(this);

  String render(double value) => '$sign${value.toStringAsFixed(2)}';

  @override
  List<Object?> get props => [code, sign];

  @override
  String toString() => '$code ($sign)';

  static Object? _fallBackToCode(Map json, String key) =>
      json[key] ?? json['code'];
}
