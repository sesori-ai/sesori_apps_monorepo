import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

/// The pages beside Sesori's chat that a later update fills.
enum SesoriPlaceholder() {
  agents,
  calendar,
}

class const SesoriPlaceholderScreen({super.key, required final SesoriPlaceholder page}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final (title, body) = switch (page) {
      SesoriPlaceholder.agents => (loc.sesoriAgents, loc.sesoriAgentsPlaceholder),
      SesoriPlaceholder.calendar => (loc.sesoriCalendar, loc.sesoriCalendarPlaceholder),
    };
    return PregoGlassScaffold(
      title: title,
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: SesoriStatusView(leading: null, title: body, body: null, actions: const []),
        ),
      ],
    );
  }
}
