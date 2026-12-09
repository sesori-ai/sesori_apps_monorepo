// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'desktop_side_panel_layout.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DesktopSidePanelLayout _$DesktopSidePanelLayoutFromJson(
  Map<String, dynamic> json,
) => _DesktopSidePanelLayout(
  width: (json['width'] as num?)?.toDouble() ?? 360,
  hidden: json['hidden'] as bool? ?? false,
  tab:
      $enumDecodeNullable(
        _$DesktopSidePanelTabEnumMap,
        json['tab'],
        unknownValue: DesktopSidePanelTab.questions,
      ) ??
      DesktopSidePanelTab.questions,
);

Map<String, dynamic> _$DesktopSidePanelLayoutToJson(
  _DesktopSidePanelLayout instance,
) => <String, dynamic>{
  'width': instance.width,
  'hidden': instance.hidden,
  'tab': _$DesktopSidePanelTabEnumMap[instance.tab]!,
};

const _$DesktopSidePanelTabEnumMap = {
  DesktopSidePanelTab.questions: 'questions',
  DesktopSidePanelTab.todos: 'todos',
  DesktopSidePanelTab.calendar: 'calendar',
  DesktopSidePanelTab.agents: 'agents',
  DesktopSidePanelTab.pullRequests: 'pullRequests',
};
