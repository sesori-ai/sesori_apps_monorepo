import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/agent_page_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../in_app_tool_texts.dart";
import "page_draft_arguments_mapper.dart";
import "page_tool.dart";

/// `send_page`: asking the user on a page in the Sesori app.
class PageToolGroup({required final AgentPageService _pages}) implements SesoriToolGroup {
  static const PageDraftArgumentsMapper _drafts = PageDraftArgumentsMapper();
  static final SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(
    nestedPlaces: PageDraftArgumentsMapper.nestedPlaces,
    kindFields: const {},
  );

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.pages;

  @override
  String get title => "Pages";

  @override
  String get summary => "Agents can ask you questions on a page in the app.";

  @override
  String get instructions =>
      "send_page asks the user on a page in the Sesori app. It returns at once and Sesori messages this session "
      "with the user's answer, so don't poll for it.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in PageTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  /// Nothing to start: the app's own services run any background work.
  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (PageTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case PageTool.sendPage:
        final args = _arguments.parse(json: arguments, fromJson: SendPageArguments.fromJson);
        return _pageSent(
          result: await _pages.send(
            caller: caller,
            draft: _drafts.draft(title: args.title, intro: args.intro, sections: args.sections, secrets: false),
          ),
        );
    }
  }

  SesoriToolResult _pageSent({required AgentPageSendResult result}) {
    return switch (result) {
      AgentPageSent(:final page) => SesoriToolSuccess(text: "Sent “${page.title}” to the user. $answerFollowsText"),
      AgentPageCallerGone() => const SesoriToolFailure(text: callerGoneText),
      AgentPageRejected(:final problem) => SesoriToolFailure(text: _drafts.problemText(problem: problem)),
    };
  }
}
