// GENERATED FILE - DO NOT EDIT BY HAND
// Source: anomalyco/opencode@v2.6.6 (bd15a6c20e7fc1af357e209f5627f184e644c40c)

import 'package:meta/meta.dart';

@immutable
class ModelPromotion {
  const ModelPromotion({
    required this.factor,
    required this.until,
  });

  factory ModelPromotion.fromJson(Map<String, dynamic> json) {
    return ModelPromotion(
      factor: (json["factor"] as num).toDouble(),
      until: json["until"] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      "factor": factor,
      "until": until,
    };
  }

  /// Returns a copy with non-null arguments replacing existing values.
  /// Nullable fields cannot be set to null through this helper; null means keep.
  ModelPromotion copyWith({
    double? factor,
    String? until,
  }) {
    return ModelPromotion(
      factor: factor ?? this.factor,
      until: until ?? this.until,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelPromotion &&
          other.factor == factor &&
          other.until == until);

  @override
  int get hashCode => Object.hash(factor, until);

  final double factor;
  final String until;
}
