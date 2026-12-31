import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

const int _maxTextLength = 500;
const String _suggestedTextLabel = "Use suggested text";

sealed class const AcpElicitationForm();

final class const AcpSupportedElicitationForm({
  required final List<PluginQuestionInfo> questions,
  required final List<AcpElicitationField> _fields,
}) extends AcpElicitationForm {
  Map<String, Object?> buildResponse({required List<List<String>> answers}) {
    final content = <String, Object?>{};
    for (var index = 0; index < _fields.length; index++) {
      final selected = index < answers.length ? answers[index] : const <String>[];
      final field = _fields[index];
      final entries = field.encode(selected: selected);
      if (entries.isEmpty && field.required) return const {"action": "decline"};
      content.addAll(entries);
    }
    return {"action": "accept", "content": content};
  }
}

final class const AcpUnsupportedElicitationForm({
  /// Privacy-safe structural reason. Never contains labels, defaults, or text.
  required final String reason,
}) extends AcpElicitationForm;

/// Finds the free-text property an agent pairs with the choice property
/// [choiceKey] for an answer outside the listed choices, or null when none.
/// Returning [choiceKey] itself sends that answer as the choice's own value.
typedef AcpCustomAnswerKeyResolver = String? Function({required String choiceKey, required Set<String> propertyKeys});

sealed class const AcpElicitationField({required final String key, required final bool required}) {
  /// The response properties for [selected]; empty when unanswered.
  Map<String, Object> encode({required List<String> selected});
}

/// A field that answers with at most one property, its own [key].
sealed class const _SingleValueField({required super.key, required super.required}) extends AcpElicitationField {
  Object? encodeValue({required List<String> selected});

  @override
  Map<String, Object> encode({required List<String> selected}) {
    final value = encodeValue(selected: selected);
    return value == null ? const {} : {key: value};
  }
}

final class const _StringField({required super.key, required super.required, required final String? suggestedText})
    extends _SingleValueField {
  @override
  Object? encodeValue({required List<String> selected}) {
    if (selected.isEmpty) return null;
    final value = selected.first;
    if (value == _suggestedTextLabel && suggestedText != null) return suggestedText;
    return value;
  }
}

final class const _NumberField({
  required super.key,
  required super.required,
  required final bool integer,
  required final String? suggestedText,
}) extends _SingleValueField {
  /// Unparsable or non-finite text (NaN, Infinity, 1e999) encodes as null: the
  /// property is omitted, or the form declined when it is required. JSON cannot
  /// carry a non-finite number.
  @override
  Object? encodeValue({required List<String> selected}) {
    if (selected.isEmpty) return null;
    final suggested = suggestedText;
    final text = (selected.first == _suggestedTextLabel && suggested != null ? suggested : selected.first).trim();
    if (integer) return int.tryParse(text);
    final number = num.tryParse(text);
    return number != null && number.isFinite ? number : null;
  }
}

final class const _BooleanField({required super.key, required super.required}) extends _SingleValueField {
  @override
  Object? encodeValue({required List<String> selected}) {
    if (selected.isEmpty) return null;
    return switch (selected.first) {
      "Yes" => true,
      "No" => false,
      _ => null,
    };
  }
}

/// A single or multiple choice. With a [customKey], an answer that is not one
/// of the choices is sent as that free-text property instead; when
/// [customKey] is this field's own [key], it is sent as this field's value.
final class const _ChoiceField({
  required super.key,
  required super.required,
  required final bool multiple,
  required final Map<String, String> valuesByLabel,
  required final String? customKey,
}) extends AcpElicitationField {
  @override
  Map<String, Object> encode({required List<String> selected}) {
    final values = <String>[];
    final customAnswers = <String>[];
    for (final label in selected) {
      final value = valuesByLabel[label];
      if (value != null) {
        values.add(value);
      } else {
        customAnswers.add(label);
      }
    }
    final customKey = this.customKey;
    if (customAnswers.isNotEmpty && customKey == null) return const {};
    final customText = customAnswers.join(", ").trim();
    if (customKey == key) {
      final answers = [...values, if (customText.isNotEmpty) customText];
      if (answers.isEmpty) return const {};
      return {key: multiple ? answers : answers.first};
    }
    return {
      if (values.isNotEmpty) key: multiple ? values : values.first,
      if (customKey != null && customText.isNotEmpty) customKey: customText,
    };
  }
}

/// Maps the standard ACP v1 `elicitation/create` form shape to Sesori questions.
///
/// When [customAnswerKeyFor] pairs a choice property with a free-text one, the
/// two become one question whose free-text answer fills the paired property.
class const AcpElicitationMapper({required final AcpCustomAnswerKeyResolver? customAnswerKeyFor}) {
  AcpElicitationForm parse({required Map<String, dynamic> params}) {
    final mode = params["mode"];
    if (mode != "form") {
      return AcpUnsupportedElicitationForm(
        reason: "unsupported elicitation mode: ${_token(mode)}",
      );
    }
    final schema = _map(params["requestedSchema"]);
    if (schema == null || schema["type"] != "object") {
      return AcpUnsupportedElicitationForm(
        reason: "unsupported schema type: ${_token(schema?["type"])}",
      );
    }
    final properties = _map(schema["properties"]);
    if (properties == null || properties.isEmpty) {
      return const AcpUnsupportedElicitationForm(reason: "form has no properties");
    }
    final rawRequired = schema["required"];
    if (rawRequired != null &&
        (rawRequired is! List ||
            rawRequired.whereType<String>().length != rawRequired.length ||
            rawRequired.whereType<String>().any((key) => !properties.containsKey(key)))) {
      return const AcpUnsupportedElicitationForm(reason: "invalid required properties");
    }
    final requiredKeys = rawRequired is List ? rawRequired.whereType<String>().toSet() : const <String>{};

    final requestMessage = _bounded(_string(params["message"]) ?? "Input requested");
    final schemaTitle = _bounded(_string(schema["title"]) ?? requestMessage);
    // Before pairing, which folds a text property into its choice.
    for (final value in properties.values) {
      final property = _map(value);
      if (property != null && !_isReadable(property)) {
        return const AcpUnsupportedElicitationForm(reason: "secret field or unsupported text format");
      }
    }
    final customKeys = _customAnswerKeys(properties: properties);
    final pairedKeys = {
      for (final MapEntry(key: choiceKey, value: customKey) in customKeys.entries)
        if (customKey != choiceKey) customKey,
    };
    final questions = <PluginQuestionInfo>[];
    final fields = <AcpElicitationField>[];
    for (final entry in properties.entries) {
      if (pairedKeys.contains(entry.key)) continue;
      final property = _map(entry.value);
      if (property == null) {
        return const AcpUnsupportedElicitationForm(reason: "property is not an object");
      }
      final mapped = _mapProperty(
        key: entry.key,
        property: property,
        requestMessage: requestMessage,
        schemaTitle: schemaTitle,
        required: requiredKeys.contains(entry.key),
        customKey: customKeys[entry.key],
      );
      if (mapped == null) {
        return AcpUnsupportedElicitationForm(
          reason: "unsupported property type: ${_token(property["type"])}",
        );
      }
      questions.add(mapped.question);
      fields.add(mapped.field);
    }
    return AcpSupportedElicitationForm(questions: questions, fields: fields);
  }

  /// Choice property key -> the free-text property paired with it, or the
  /// choice's own key when it takes free text itself. A separate pairing
  /// counts only when both sides are well-formed: a choice list and a plain
  /// string, so a malformed pair still maps as two separate questions.
  Map<String, String> _customAnswerKeys({required Map<String, dynamic> properties}) {
    final resolve = customAnswerKeyFor;
    if (resolve == null) return const {};
    final pairs = <String, String>{};
    for (final entry in properties.entries) {
      final property = _map(entry.value);
      if (property == null || !_isChoice(property)) continue;
      final customKey = resolve(choiceKey: entry.key, propertyKeys: properties.keys.toSet());
      if (customKey == entry.key) {
        pairs[entry.key] = entry.key;
        continue;
      }
      if (customKey == null || pairs.containsValue(customKey)) continue;
      final custom = _map(properties[customKey]);
      if (custom == null || custom["type"] != "string" || custom.containsKey("enum") || custom.containsKey("oneOf")) {
        continue;
      }
      pairs[entry.key] = customKey;
    }
    return pairs;
  }

  /// Whether an answer may show as plain text: the property isn't declared
  /// write-only, and its text has no format or one that ACP defines.
  static bool _isReadable(Map<String, dynamic> property) => switch ((property["writeOnly"], property["type"])) {
    (null || false, "string") => switch (property["format"]) {
      null || "email" || "uri" || "date" || "date-time" => true,
      _ => false,
    },
    (null || false, _) => true,
    _ => false,
  };

  static bool _isChoice(Map<String, dynamic> property) => switch (property["type"]) {
    "string" => property.containsKey("enum") || property.containsKey("oneOf"),
    "array" => true,
    _ => false,
  };

  ({PluginQuestionInfo question, AcpElicitationField field})? _mapProperty({
    required String key,
    required Map<String, dynamic> property,
    required String requestMessage,
    required String schemaTitle,
    required bool required,
    required String? customKey,
  }) {
    final title = _bounded(_string(property["title"]) ?? schemaTitle);
    final questionText = _bounded(
      _string(property["description"]) ?? _string(property["title"]) ?? requestMessage,
    );
    final defaultValue = property["default"];
    switch (property["type"]) {
      case "array":
        final items = _map(property["items"]);
        if (items == null) return null;
        final alternatives = items["anyOf"];
        // Titled `items.anyOf`, or untitled `items.enum` of strings.
        final choices = alternatives is List
            ? _constChoices(alternatives: alternatives)
            : items["type"] == "string" && !items.containsKey("oneOf")
            ? _enumChoices(items)
            : null;
        if (choices == null) return null;
        final defaults = defaultValue is List ? defaultValue.whereType<String>().toSet() : const <String>{};
        return _choiceQuestion(
          key: key,
          questionText: questionText,
          title: title,
          choices: choices,
          defaults: defaults,
          multiple: true,
          required: required,
          customKey: customKey,
        );
      case "boolean":
        return (
          question: PluginQuestionInfo(
            question: questionText,
            header: title,
            options: [
              PluginQuestionOption(label: "Yes", description: "", isDefault: defaultValue == true),
              PluginQuestionOption(label: "No", description: "", isDefault: defaultValue == false),
            ],
            multiple: false,
            custom: false,
          ),
          field: _BooleanField(key: key, required: required),
        );
      case "string":
        final choices = _enumChoices(property);
        final hasChoices = property.containsKey("enum") || property.containsKey("oneOf");
        if (hasChoices && choices == null) return null;
        if (choices != null) {
          return _choiceQuestion(
            key: key,
            questionText: questionText,
            title: title,
            choices: choices,
            defaults: {if (defaultValue is String) defaultValue},
            multiple: false,
            required: required,
            customKey: customKey,
          );
        }
        final suggested = _string(defaultValue);
        return (
          question: PluginQuestionInfo(
            question: questionText,
            header: title,
            options: [
              if (suggested != null)
                PluginQuestionOption(
                  label: _suggestedTextLabel,
                  description: _bounded(suggested),
                  isDefault: true,
                ),
            ],
            multiple: false,
            custom: true,
          ),
          field: _StringField(key: key, required: required, suggestedText: suggested),
        );
      case "number" || "integer":
        final suggested = defaultValue is num ? "$defaultValue" : null;
        final bounds = switch ((property["minimum"], property["maximum"])) {
          (final num minimum, final num maximum) => " ($minimum to $maximum)",
          (final num minimum, _) => " (at least $minimum)",
          (_, final num maximum) => " (at most $maximum)",
          _ => "",
        };
        return (
          question: PluginQuestionInfo(
            // questionText is already bounded; re-bounding could cut the bounds.
            question: "$questionText$bounds",
            header: title,
            options: [
              if (suggested != null)
                PluginQuestionOption(label: _suggestedTextLabel, description: suggested, isDefault: true),
            ],
            multiple: false,
            custom: true,
          ),
          field: _NumberField(
            key: key,
            required: required,
            integer: property["type"] == "integer",
            suggestedText: suggested,
          ),
        );
      default:
        return null;
    }
  }

  ({PluginQuestionInfo question, AcpElicitationField field}) _choiceQuestion({
    required String key,
    required String questionText,
    required String title,
    required List<({String label, String value, String description})> choices,
    required Set<String> defaults,
    required bool multiple,
    required bool required,
    required String? customKey,
  }) {
    return (
      question: PluginQuestionInfo(
        question: questionText,
        header: title,
        options: [
          for (final choice in choices)
            PluginQuestionOption(
              label: choice.label,
              description: choice.description,
              isDefault: defaults.contains(choice.value),
            ),
        ],
        multiple: multiple,
        custom: customKey != null,
      ),
      field: _ChoiceField(
        key: key,
        required: required,
        multiple: multiple,
        valuesByLabel: Map.unmodifiable({for (final choice in choices) choice.label: choice.value}),
        customKey: customKey,
      ),
    );
  }

  List<({String label, String value, String description})>? _enumChoices(
    Map<String, dynamic> property,
  ) {
    final rawOneOf = property["oneOf"];
    if (rawOneOf is List) return _constChoices(alternatives: rawOneOf);
    final rawEnum = property["enum"];
    if (rawEnum is! List) return null;
    final values = rawEnum.whereType<String>().toList(growable: false);
    if (values.length != rawEnum.length || values.isEmpty) return null;
    final usedLabels = <String>{};
    return [
      for (final value in values)
        (
          label: _uniqueLabel(base: _bounded(_enumDisplayValue(value)), used: usedLabels),
          value: value,
          description: "",
        ),
    ];
  }

  List<({String label, String value, String description})>? _constChoices({
    required List<dynamic> alternatives,
  }) {
    final choices = <({String label, String value, String description})>[];
    final usedLabels = <String>{};
    for (final raw in alternatives) {
      final item = _map(raw);
      final value = _enumValue(item?["const"]);
      if (item == null || value == null) return null;
      final baseLabel = _bounded(_string(item["title"]) ?? _enumDisplayValue(value));
      final label = _uniqueLabel(base: baseLabel, used: usedLabels);
      choices.add((
        label: label,
        value: value,
        description: _bounded(_string(item["description"]) ?? ""),
      ));
    }
    return choices.isEmpty ? null : choices;
  }

  static String _uniqueLabel({required String base, required Set<String> used}) {
    var label = base;
    var suffix = 2;
    while (!used.add(label)) {
      label = "$base ($suffix)";
      suffix++;
    }
    return label;
  }

  static Map<String, dynamic>? _map(Object? value) => value is Map ? value.cast<String, dynamic>() : null;

  static String? _string(Object? value) => value is String && value.isNotEmpty ? value : null;

  static String? _enumValue(Object? value) => value is String ? value : null;

  static String _enumDisplayValue(String value) => value.isEmpty ? "Empty string" : value;

  static String _token(Object? value) => value is String ? value : value.runtimeType.toString();

  static String _bounded(String value) =>
      value.length <= _maxTextLength ? value : "${value.substring(0, _maxTextLength)}...";
}
