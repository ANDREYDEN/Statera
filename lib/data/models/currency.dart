import 'package:json_annotation/json_annotation.dart';
import 'package:statera/data/value_objects/currency_info.dart';

part 'currency.g.dart';

@JsonSerializable(createToJson: false)
class Currency {
  final String code;
  final String name;
  @JsonKey(readValue: _fallBackToCode)
  final String sign;
  final double rate;

  const Currency({
    required this.code,
    required this.name,
    required this.sign,
    required this.rate,
  });

  factory Currency.fromJson(Map<String, dynamic> json) =>
      _$CurrencyFromJson(json);

  CurrencyInfo get info => CurrencyInfo(code: code, sign: sign);

  static Object? _fallBackToCode(Map json, String key) =>
      json[key] ?? json['code'];
}
