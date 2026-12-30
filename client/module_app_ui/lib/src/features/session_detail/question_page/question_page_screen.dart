import "dart:async";
import "dart:math" as math;

import "package:flutter/services.dart" show LogicalKeyboardKey;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../../platform/external_link_opener.dart";
import "../../../widgets/markdown_styles.dart";
import "../../../widgets/top_bar_leading_clearance.dart";
import "../../../widgets/voice_field_input.dart";
import "../../../widgets/voice_fields.dart";
import "../../../widgets/voice_text_field.dart";
import "../file_preview/file_preview_screen.dart";
import "../session_detail_markdown_link_handler.dart";
import "../session_detail_presentation_scope.dart";
import "question_page_image.dart";
import "question_page_numbers.dart";
import "question_page_question.dart";
import "question_page_scroll_anchor.dart";
import "question_page_sent_answers.dart";

typedef PendingPageCubitFactory = PendingPageCubit Function({required String requestId, required String sessionId});

const _openDuration = Duration(milliseconds: 320);
const _closeDuration = Duration(milliseconds: 240);
const _contentDuration = Duration(milliseconds: 200);
const _scrollDuration = Duration(milliseconds: 320);
const _headerHeight = 52.0;
const _barHeight = 64.0;
const _pillHeight = 28.0;

/// Above this text scale a problem gets its own line above the bar's buttons,
/// since beside them it would have next to no width.
const _sharedLineTextScale = 1.35;

/// From this window width the page opens as a wide overlay over the session
/// rather than covering it.
const _wideOverlayMinWidth = 960.0;
const _wideOverlayGap = PregoSpacing.x4l;

/// Slides the page [requestId] up over the session, whether it waits for an
/// answer or has settled: its cubit's lookup decides how it opens. Its cubit
/// comes from [scope] and lives as long as the route. The page names the
/// session [context] shows as its source, and [title] until its lookup names
/// it. Once its own Submit or Reject is accepted, the page tells that session's cubit
/// the request settled, so its needs-you card never comes back while the page
/// leaves, and slides down. Open it through
/// [SessionDetailPresentationScope.openPage].
Future<void> showQuestionPage({
  required BuildContext context,
  required SessionDetailPresentationScope scope,
  required String requestId,
  required String sessionId,
  required String? title,
}) {
  final sessionCubit = context.read<SessionDetailCubit>();
  final source = switch (sessionCubit.state.hydratedSession) {
    final session? => [PregoBrandLogo.displayNameFor(session.pluginId), ?session.title].join(" · "),
    null => null,
  };
  return _pushQuestionPage(
    context: context,
    content: ({required close, required leave}) => scope.around(
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {
        close();
        scope.openSession(projectId: projectId, sessionId: sessionId, sessionTitle: sessionTitle, readOnly: readOnly);
      },
      // The session's cubit comes along, so file links in the page's Markdown
      // open their preview as they do in the transcript.
      child: BlocProvider.value(
        value: sessionCubit,
        child: BlocProvider(
          create: (_) => scope.createPendingPageCubit(requestId: requestId, sessionId: sessionId),
          child: Builder(
            builder: (context) => QuestionPageLinks(
              onTapLink: buildSessionDetailMarkdownLinkTapHandler(context: context),
              child: QuestionPageScreen(
                title: title,
                source: source,
                onClose: close,
                onSettledHere: () {
                  sessionCubit.acknowledgeQuestionSettlement(requestId: requestId);
                  leave();
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Slides a page Sesori filed up over Sesori's home, as [showQuestionPage]
/// does over a session. [createCubit] makes the page's cubit, which lives as
/// long as the route; the page slides down once its own Submit is accepted.
/// Web and mail links in its Markdown open through [openExternalLink]. A link
/// to a file by its full path opens in this computer's default app when the
/// bridge runs here, and otherwise in a preview [createFilePreviewCubit] loads
/// from the bridge.
Future<void> showInboxQuestionPage({
  required BuildContext context,
  required PendingPageCubit Function() createCubit,
  required FilePreviewCubitFactory createFilePreviewCubit,
  required String title,
  required String? source,
  required ExternalLinkOpener openExternalLink,
}) => _pushQuestionPage(
  context: context,
  content: ({required close, required leave}) => BlocProvider(
    create: (_) => createCubit(),
    // The route's own context, so a blocked link's alert and a file's preview
    // show over the page.
    child: Builder(
      builder: (context) => QuestionPageLinks(
        onTapLink: buildPageLinkTapHandler(
          context: context,
          openExternalLink: openExternalLink,
          openFile: ({required raw}) => context.read<PendingPageCubit>().openFileReference(raw: raw),
          createFilePreviewCubit: createFilePreviewCubit,
        ),
        child: QuestionPageScreen(title: title, source: source, onClose: close, onSettledHere: leave),
      ),
    ),
  ),
);

/// Web and mail links open through [openExternalLink]; a file link, which
/// needs its full path, opens through [openFile], as a page's or the inbox
/// lists' cubit opens it.
MarkdownTapLinkCallback buildPageLinkTapHandler({
  required BuildContext context,
  required ExternalLinkOpener openExternalLink,
  required Future<FileReferenceOpenOutcome?> Function({required String raw}) openFile,
  required FilePreviewCubitFactory createFilePreviewCubit,
}) {
  final openLink = buildMarkdownLinkTapHandler(context: context, openExternalLink: openExternalLink);
  // ignore: no_slop_linter/prefer_required_named_parameters, callback signature is defined by MarkdownBody.onTapLink
  return (String text, String? href, String title) {
    if (href == null || !isFileLink(href: href)) {
      openLink(text, href, title);
      return;
    }
    unawaited(
      openFileLink(
        context: context,
        open: () => openFile(raw: href),
        showPreview: ({required reference}) => showPageFilePreview(
          context: context,
          reference: reference,
          createCubit: createFilePreviewCubit,
          openExternalLink: openExternalLink,
        ),
        cantOpenReason: context.loc.questionPageFileLinkNeedsFullPath,
      ),
    );
  };
}

/// Pushes a page's route. [content] gets [close], which pops it, and [leave],
/// which takes it away whether it is on top or not: the page may already be
/// leaving, closed while its Submit was in flight, or sit under a route it
/// opened, such as a file preview.
Future<void> _pushQuestionPage({
  required BuildContext context,
  required Widget Function({required VoidCallback close, required VoidCallback leave}) content,
}) {
  final reducedMotion = context.isReducedMotion;
  // ignore: no_slop_linter/avoid_navigator_of, the page is a transient route over the screen below
  final navigator = Navigator.of(context);
  late final PageRouteBuilder<void> route;
  void leave() {
    if (route.isCurrent) {
      navigator.pop();
    } else if (route.isActive) {
      navigator.removeRoute(route);
    }
  }

  route = PageRouteBuilder<void>(
    // The screen below stays drawn: the wide overlay shows it around the page.
    opaque: false,
    transitionDuration: reducedMotion ? Duration.zero : _openDuration,
    reverseTransitionDuration: reducedMotion ? Duration.zero : _closeDuration,
    pageBuilder: (_, _, _) => content(close: navigator.pop, leave: leave),
    transitionsBuilder: (_, animation, _, child) => _QuestionPageFrame(
      animation: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic),
      onClose: navigator.pop,
      child: child,
    ),
  );
  // ignore: no_slop_linter/avoid_raw_go_router, the page carries an in-memory cubit that cannot be represented in a URL
  return navigator.push<void>(route);
}

/// Slides the page up from the bottom edge: over the whole session on a
/// narrow window, or as a wide panel over a dimmed session on a wide one.
class const _QuestionPageFrame({
  required final Animation<double> animation,
  required final VoidCallback onClose,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final slide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(animation);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _wideOverlayMinWidth) {
          return SlideTransition(position: slide, child: child);
        }
        final top = math.max(_wideOverlayGap, MediaQuery.paddingOf(context).top + PregoSpacing.lg);
        return Stack(
          fit: StackFit.expand,
          children: [
            FadeTransition(
              opacity: animation,
              child: GestureDetector(
                key: const Key("question-page-scrim"),
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.55 : 0.14),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.only(top: top),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: PregoModalWidth.code.pixels,
                  child: SlideTransition(
                    position: slide,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(PregoRadius.x3l)),
                      // The panel sits below the status bar and a desktop
                      // window's controls, so its header needs no room for them.
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: TopBarLeadingClearance.remove(child: child),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// An agent's question page: its title and source in a fixed header, its
/// sections in a scrolling body, and a sticky bar with the progress and
/// Submit. A settled page is the same screen with its controls disabled, so
/// one settling while open changes nothing on screen but the bar.
class const QuestionPageScreen({
  super.key,

  /// The page's title as known before its lookup, such as from its marker;
  /// null when unknown, as for a page reopened from the transcript.
  required final String? title,

  /// The session the page came from, such as "Claude Code · Fix the login".
  required final String? source,
  required final VoidCallback onClose,

  /// Closes the page once the bridge accepts its Submit or Reject.
  required final VoidCallback onSettledHere,
}) extends StatefulWidget {
  @override
  State<QuestionPageScreen> createState() => _QuestionPageScreenState();
}

class _QuestionPageScreenState() extends State<QuestionPageScreen> {
  final _scroll = ScrollController();
  final _questionKeys = <String, GlobalKey>{};
  final _answerFields = <String, TextEditingController>{};
  final _noteFields = <String, TextEditingController>{};
  TextEditingController? _closingNote;

  /// The refine sheet's message, which starts from the unsent one: closing the
  /// sheet or the page, or a failed send, loses nothing.
  late final TextEditingController _refineNote;

  /// The reject sheet's note, kept in the same way.
  late final TextEditingController _rejectNote;

  /// The version of the page on screen when the user opened the menu or tapped
  /// a button of the bar, also while a sheet opened from there is up. Whatever
  /// they send from there is about this version.
  PendingPage? _actedOn;

  late final PendingPageCubit _cubit = context.read<PendingPageCubit>();
  late final VoiceFields? _voiceFields;

  /// Takes the words spoken here, until the page's round ends.
  VoiceSurface? _voiceSurface;

  /// The last title the page had, so it stays in the header once the page
  /// goes missing.
  late String? _title = widget.title;

  @override
  void initState() {
    super.initState();
    _voiceFields = VoiceFieldsScope.maybeRead(context);
    _refineNote = TextEditingController(text: _cubit.refineNote);
    _rejectNote = TextEditingController(text: _cubit.rejectNote);
    // Until the cubit closes, which can be after this screen did.
    _cubit.stream.listen((state) => _endVoiceRound(state: state));
  }

  @override
  void dispose() {
    if ((_voiceSurface, _voiceFields) case (final surface?, final fields?)) {
      _cubit.outliveUntil(wordsIn: fields.wordsIn(surface: surface));
    }
    _scroll.dispose();
    _refineNote.dispose();
    _rejectNote.dispose();
    for (final controller in [..._answerFields.values, ..._noteFields.values, ?_closingNote]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The field's controller, made on first use with the draft's text, which
  /// the field then owns.
  TextEditingController _field({
    required Map<String, TextEditingController> fields,
    required String questionId,
    required String? text,
  }) => fields[questionId] ??= TextEditingController(text: text);

  /// Sets the fields to [draft]'s texts, after the page became another version
  /// or turned read-only or back, a read-only page got the answers really sent,
  /// or the page came back after it was missing. Typing never needs it: the draft follows the fields.
  void _syncFields({required PageDraft draft}) {
    void sync({required TextEditingController field, required String? text}) {
      if (field.text != (text ?? "")) field.text = text ?? "";
    }

    for (final MapEntry(key: id, value: field) in _answerFields.entries) {
      sync(
        field: field,
        text: _answerText(answer: draft.answers[id]),
      );
    }
    for (final MapEntry(key: id, value: field) in _noteFields.entries) {
      sync(field: field, text: draft.answers[id]?.note);
    }
    if (_closingNote case final field?) sync(field: field, text: draft.note);
    final cubit = context.read<PendingPageCubit>();
    sync(field: _refineNote, text: cubit.refineNote);
    sync(field: _rejectNote, text: cubit.rejectNote);
  }

  static String? _answerText({required PageAnswer? answer}) => switch (answer?.value) {
    PageTextAnswer(:final text) => text,
    PageAnswerUnknown() ||
    PageChoiceAnswer() ||
    PageChoicesAnswer() ||
    PageSecretKeyAnswer() ||
    PageSecretLoginAnswer() ||
    PageSecretProvided() ||
    null => null,
  };

  VoiceSurface _surfaceOf({required PendingPage page}) {
    if (_voiceSurface case final surface?) return surface;
    final surface = VoiceSurface(item: page.id, take: _addWords);
    _voiceFields?.open(surface: surface);
    return _voiceSurface = surface;
  }

  /// Whatever the page says after it settled is a new round, also when it
  /// comes back here.
  void _endVoiceRound({required PendingPageState state}) {
    if (state is! PageReadOnly && state is! PageSettledHere && state is! PageMissing) return;
    _voiceSurface?.close();
    _voiceSurface = null;
  }

  /// Puts [words] spoken for [field] in at its cursor, or into "Anything else?"
  /// once an update took its box off the page. After the screen closed they go
  /// to the end of the unsent text.
  bool _addWords({required VoiceFieldId field, required String words}) {
    final cubit = _cubit;
    final state = cubit.state;
    if (state is! PageEditing) return false;
    final PageEditing(:page, :draft) = state;
    final id = field.id;
    final question = page.sections.expand((section) => section.questions).where((q) => q.id == id).firstOrNull;
    final (controller, text, save) = switch ((field.kind, question?.kind)) {
      (VoiceFieldKind.answer, PageTextInput()) => (
        _answerFields[id],
        _answerText(answer: draft.answers[id]),
        (String text) => cubit.setText(questionId: id, text: text),
      ),
      (VoiceFieldKind.questionNote, PageSingleChoice() || PageMultipleChoice()) => (
        _noteFields[id],
        draft.answers[id]?.note,
        (String text) => cubit.setQuestionNote(questionId: id, note: text),
      ),
      (VoiceFieldKind.refineNote, _) => (
        _refineNote,
        cubit.refineNote,
        (String text) => cubit.setRefineNote(note: text),
      ),
      (VoiceFieldKind.rejectNote, _) => (
        _rejectNote,
        cubit.rejectNote,
        (String text) => cubit.setRejectNote(note: text),
      ),
      (VoiceFieldKind.answer || VoiceFieldKind.questionNote || VoiceFieldKind.note, _) => (
        _closingNote,
        draft.note,
        (String text) => cubit.setNote(note: text),
      ),
    };
    final box = mounted ? controller : null;
    final value = insertSpokenWords(
      value: box?.value ?? TextEditingValue(text: text ?? ""),
      words: words,
      maxLength: null,
    );
    box?.value = value;
    // Text set from here never reaches the field's own onChanged.
    save(value.text);
    return true;
  }

  /// Whether the user still speaks into a field of the page, which says so.
  bool _isSpeaking() => switch ((_voiceSurface, _voiceFields)) {
    (final surface?, final fields?) => fields.holdsBack(context: context, surface: surface),
    _ => false,
  };

  /// Runs [action] for a tap on a button of the bar, which showed [page].
  Future<void> _act({required PendingPage page, required Future<void> Function() action}) async {
    _actedOn = page;
    if (!_isSpeaking() && _isStillActedOn()) await action();
  }

  /// Whether the page still is the version the user acted on. Asked before
  /// anything is sent: once it changed under a menu or sheet, nothing is, and
  /// the page says that it was updated.
  bool _isStillActedOn() {
    final cubit = context.read<PendingPageCubit>();
    if (cubit.state case PageEditing(:final page) when page != _actedOn) {
      cubit.showPageChanged();
      return false;
    }
    return true;
  }

  /// Ends the page with the answers it has, from the menu.
  Future<void> _skipRest() async {
    if (!_isSpeaking() && _isStillActedOn()) await context.read<PendingPageCubit>().submit();
  }

  /// Asks for one message about the whole page and sends it back with that.
  Future<void> _refine() async {
    final cubit = context.read<PendingPageCubit>();
    if (cubit.state case PageEditing(:final page, :final draft, :final round)) {
      final topInset = MediaQuery.paddingOf(context).top;
      final kept = draft.withoutSecretValues();
      final left = cubit.unanswered(page: page, draft: kept, replies: round.replies).length;
      final note = await showPregoModalRoute<String>(
        context: context,
        routeSettings: null,
        builder: (_) => _RefineSheet(
          topInset: topInset,
          note: _refineNote,
          onNoteChanged: (note) => cubit.setRefineNote(note: note),
          voiceField: (surface: _surfaceOf(page: page), kind: VoiceFieldKind.refineNote, id: page.id),
          answers: PageDraft.answerableIn(page: page) - left,
          losesSecrets: kept.answers.length < draft.answers.length,
        ),
      );
      if (!mounted || note == null || !_isStillActedOn()) return;
      await cubit.refine(note: note);
    }
  }

  /// Rejects the page. A page whose reject carries a note asks for one
  /// first; otherwise it asks only when the user has picked or written
  /// something that rejecting would throw away.
  Future<void> _reject() async {
    final page = _actedOn;
    if (page == null || _isSpeaking() || !_isStillActedOn()) return;
    final cubit = context.read<PendingPageCubit>();
    final hasInput = switch (cubit.state) {
      PageEditing(:final draft) => draft.hasInput,
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() => false,
    };
    // The question is the sheet's own title, which wraps; a modal's header
    // would cut it to one line.
    final topInset = MediaQuery.paddingOf(context).top;
    final loc = context.loc;
    if (cubit.takesRejectNote) {
      final reject = await showPregoModalRoute<({String? note})>(
        context: context,
        routeSettings: null,
        builder: (_) => _RejectSheet(
          topInset: topInset,
          note: _rejectNote,
          onNoteChanged: (note) => cubit.setRejectNote(note: note),
          voiceField: (surface: _surfaceOf(page: page), kind: VoiceFieldKind.rejectNote, id: page.id),
          title: hasInput ? loc.questionPageRejectConfirmTitle : loc.questionPageRejectTitle,
        ),
      );
      if (!mounted || reject == null || !_isStillActedOn()) return;
      await cubit.reject(note: reject.note);
      return;
    }
    if (hasInput) {
      final confirmed = await showPregoModalRoute<bool>(
        context: context,
        routeSettings: null,
        builder: (_) => _DecisionSheet(
          topInset: topInset,
          title: loc.questionPageRejectConfirmTitle,
          body: null,
          secondary: (key: const Key("question-page-reject-cancel"), label: loc.questionPageRejectConfirmCancel),
          primary: (key: const Key("question-page-reject-confirm"), label: loc.questionPageRejectConfirmAction),
          primaryType: PregoButtonsSolidType.destructive,
        ),
      );
      if (!mounted || confirmed != true || !_isStillActedOn()) return;
    }
    await cubit.reject(note: null);
  }

  /// Submits the page. One that takes parts sends the answers it has while a
  /// question is left, and with none goes to the first. Another asks first
  /// when a question is left unanswered, except where that goes straight to
  /// Submit, which flags it: on a page that needs a decision, and for a
  /// required question on one that requires answers.
  Future<void> _submit() async {
    final cubit = context.read<PendingPageCubit>();
    if (cubit.state case PageEditing(:final page, :final draft, :final round)) {
      final unanswered = cubit.unanswered(page: page, draft: draft, replies: round.replies);
      final blocked = switch (round.replies) {
        QuestionPageReplies.decision => true,
        QuestionPageReplies.whole => cubit.requiresAnswers && unanswered.any((question) => question.isRequired),
        QuestionPageReplies.parts => false,
      };
      if (round.replies == QuestionPageReplies.parts && unanswered.isNotEmpty) {
        await cubit.sendAnswers();
        if (!mounted) return;
        if (cubit.state case PageEditing(feedback: PageFeedbackNothingAnswered(:final firstQuestionId))) {
          _scrollToQuestion(questionId: firstQuestionId);
        }
        return;
      }
      if (unanswered case [final first, ...] when !blocked) {
        final topInset = MediaQuery.paddingOf(context).top;
        final loc = context.loc;
        final submitAnyway = await showPregoModalRoute<bool>(
          context: context,
          routeSettings: null,
          builder: (_) => _DecisionSheet(
            topInset: topInset,
            title: loc.questionPageSubmitGapsTitle(unanswered.length),
            body: loc.questionPageSubmitGapsBody(unanswered.length),
            secondary: (key: const Key("question-page-gaps-go-to-first"), label: loc.questionPageSubmitGapsGoToFirst),
            primary: (key: const Key("question-page-gaps-submit"), label: loc.questionPageSubmitGapsConfirm),
            primaryType: PregoButtonsSolidType.regular,
          ),
        );
        if (!mounted) return;
        switch (submitAnyway) {
          case true:
            if (!_isStillActedOn()) return;
          case false:
            _scrollToQuestion(questionId: first.id);
            return;
          case null:
            return;
        }
      }
    }
    await cubit.submit();
  }

  /// Brings the question [questionId] into view.
  void _scrollToQuestion({required String questionId}) {
    final target = _questionKeys[questionId]?.currentContext;
    if (target == null) return;
    FocusScope.of(context).unfocus();
    Scrollable.ensureVisible(
      target,
      alignment: 0.1,
      duration: context.isReducedMotion ? Duration.zero : _scrollDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final state = context.watch<PendingPageCubit>().state;
    final page = switch (state) {
      PageEditing(:final page) ||
      PageSubmitting(:final page) ||
      PageSettledHere(:final page) ||
      PageReadOnly(:final page) => page,
      PageLoading() || PageMissing() || PageUnsupported() || PageLoadFailed() => null,
    };
    final title = _title = page?.title ?? _title;
    final skipsRest = switch (state) {
      PageEditing(:final page, :final draft, :final round) =>
        round.replies == QuestionPageReplies.parts &&
            switch (context.read<PendingPageCubit>().unanswered(page: page, draft: draft, replies: round.replies)) {
              final left => left.isNotEmpty && left.length < PageDraft.answerableIn(page: page),
            },
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() => false,
    };
    return BlocListener<PendingPageCubit, PendingPageState>(
      listenWhen: (previous, current) {
        final before = _shown(state: previous);
        final now = _shown(state: current);
        if (now != null &&
            (before == null ||
                before.page != now.page ||
                before.readOnly != now.readOnly ||
                (now.readOnly && before.draft != now.draft))) {
          _syncFields(draft: now.draft);
        }
        return current is PageSettledHere ||
            (previous is PageSubmitting && current is PageEditing && current.feedback is PageFeedbackInvalid);
      },
      listener: (_, state) {
        switch (state) {
          // Only an accepted Submit or Reject closes the page; any other
          // outcome keeps it open to say why.
          case PageSettledHere():
            widget.onSettledHere();
          // Brings the first question Submit flagged into view.
          case PageEditing(feedback: PageFeedbackInvalid(questionIds: [final first, ...])):
            _scrollToQuestion(questionId: first);
          case PageLoading() ||
              PageMissing() ||
              PageUnsupported() ||
              PageLoadFailed() ||
              PageEditing() ||
              PageSubmitting() ||
              PageReadOnly():
            break;
        }
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            // Clear of a cutout or, on a foldable, the clock beside the page.
            body: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    title: title,
                    source: widget.source,
                    onClose: widget.onClose,
                    onMenuOpen: () => _actedOn = page,
                    onSkipRest: skipsRest ? _skipRest : null,
                    onReject: switch (state) {
                      PageEditing() => _reject,
                      PageLoading() ||
                      PageMissing() ||
                      PageUnsupported() ||
                      PageLoadFailed() ||
                      PageSubmitting() ||
                      PageSettledHere() ||
                      PageReadOnly() => null,
                    },
                    showsMenu:
                        context.read<PendingPageCubit>().canReject &&
                        (state is PageEditing || state is PageSubmitting || state is PageSettledHere),
                  ),
                  Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
                  Expanded(
                    // Page content stays below the header, whatever it holds.
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: context.isReducedMotion ? Duration.zero : _contentDuration,
                        layoutBuilder: (current, previous) => Stack(
                          fit: StackFit.expand,
                          children: [...previous, ?current],
                        ),
                        child: KeyedSubtree(
                          // Every state that shows the page shares one key, so
                          // settling or submitting never rebuilds it.
                          key: ValueKey(page == null ? state.runtimeType : PendingPage),
                          child: switch (state) {
                            PageLoading() => const Center(child: PregoActivityIndicator(color: null)),
                            PageMissing() => _Message(text: context.loc.questionPageMissing, onRetry: null),
                            PageUnsupported() => _Message(text: context.loc.questionPageUnsupported, onRetry: null),
                            PageLoadFailed() => _Message(
                              text: context.loc.questionPageLoadFailed,
                              onRetry: context.read<PendingPageCubit>().retry,
                            ),
                            PageEditing(:final page, :final draft) ||
                            PageSubmitting(:final page, :final draft) ||
                            PageSettledHere(:final page, :final draft) ||
                            PageReadOnly(:final page, :final draft) => _PageBody(
                              page: page,
                              draft: draft,
                              state: state,
                              scroll: _scroll,
                              questionKeys: _questionKeys,
                              answerField: (id) => _field(
                                fields: _answerFields,
                                questionId: id,
                                text: _answerText(answer: draft.answers[id]),
                              ),
                              noteField: (id) =>
                                  _field(fields: _noteFields, questionId: id, text: draft.answers[id]?.note),
                              closingNote: _closingNote ??= TextEditingController(text: draft.note),
                              voiceSurface: _surfaceOf(page: page),
                              onSubmit: () => _act(page: page, action: _submit),
                              onRefine: () => _act(page: page, action: _refine),
                            ),
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The page [state] shows, whether read-only, and the draft its fields hold;
/// null while it shows none.
({PendingPage page, PageDraft draft, bool readOnly})? _shown({required PendingPageState state}) => switch (state) {
  PageEditing(:final page, :final draft) ||
  PageSubmitting(:final page, :final draft) ||
  PageSettledHere(:final page, :final draft) => (page: page, draft: draft, readOnly: false),
  PageReadOnly(:final page, :final draft) => (page: page, draft: draft, readOnly: true),
  PageLoading() || PageMissing() || PageUnsupported() || PageLoadFailed() => null,
};

/// What [state]'s page says about its rounds with Sesori.
QuestionPageRound _roundOf({required PendingPageState state}) => switch (state) {
  PageEditing(:final round) || PageSubmitting(:final round) || PageSettledHere(:final round) => round,
  PageReadOnly() || PageLoading() || PageMissing() || PageUnsupported() || PageLoadFailed() => QuestionPageRound.whole,
};

class const _Header({
  required final String? title,
  required final String? source,
  required final VoidCallback onClose,

  /// The menu opens over the page as it is now.
  required final VoidCallback onMenuOpen,

  /// Ends the page with the answers it has; null when it is not offered.
  required final VoidCallback? onSkipRest,

  /// Null while the page can't be dismissed, such as during a submit.
  required final VoidCallback? onReject,
  required final bool showsMenu,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final padding = MediaQuery.paddingOf(context);
    final duration = context.isReducedMotion ? Duration.zero : _contentDuration;
    final titleStyle = prego.textTheme.textSm.medium.copyWith(color: prego.colors.textPrimary);
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      constraints: BoxConstraints(minHeight: padding.top + _headerHeight),
      padding: EdgeInsetsDirectional.only(top: padding.top, start: PregoSpacing.xs, end: PregoSpacing.sm),
      alignment: Alignment.center,
      // On a desktop the shell may draw over the top-start corner: the window's
      // controls and the cockpit's title-line buttons.
      child: TopBarLeadingClearance.clear(
        context: context,
        child: Row(
          children: [
            IconButton(
              key: const Key("question-page-close"),
              tooltip: loc.questionPageClose,
              icon: const Icon(TablerRegular.chevron_down, size: PregoIconSize.md),
              // Like the back button on the app's other screens. Set here because
              // the phone theme leaves icon buttons Material's colour.
              style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(prego.colors.textPrimary)),
              onPressed: onClose,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The title fades in once the page has loaded. Its line is
                  // kept while no title is known, so the source line never moves.
                  AnimatedSwitcher(
                    duration: duration,
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                    child: switch (title) {
                      final title? => Text(
                        title,
                        key: ValueKey(title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle,
                      ),
                      null => Text("", style: titleStyle),
                    },
                  ),
                  if (source case final source?)
                    Text(
                      loc.questionPageSource(source),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                    ),
                ],
              ),
            ),
            // The menu keeps its room while hidden, so the title and source keep
            // their cut as the page settles or goes missing.
            AnimatedOpacity(
              opacity: showsMenu ? 1 : 0,
              duration: duration,
              child: IgnorePointer(
                ignoring: !showsMenu,
                child: ExcludeFocus(
                  excluding: !showsMenu,
                  child: ExcludeSemantics(
                    excluding: !showsMenu,
                    child: PregoAnchorMenu(
                      key: const Key("question-page-menu"),
                      flat: true,
                      placement: PregoMenuPlacement.belowRightAligned,
                      entriesBuilder: () => [
                        if (onSkipRest case final onSkipRest?)
                          PregoMenuItem(
                            key: const Key("question-page-skip-rest"),
                            title: loc.questionPageSubmitSkipRest,
                            subtitle: null,
                            isSelected: false,
                            isEnabled: true,
                            leadingIcon: TablerRegular.checks,
                            shortcutLabel: null,
                            onTap: onSkipRest,
                          ),
                        PregoMenuItem(
                          key: const Key("question-page-reject"),
                          title: loc.questionPageReject,
                          subtitle: null,
                          isSelected: false,
                          isEnabled: onReject != null,
                          leadingIcon: TablerRegular.circle_x,
                          shortcutLabel: null,
                          onTap: () => onReject?.call(),
                        ),
                      ],
                      triggerBuilder: (context, openMenu) => PregoButtonsSolid.iconOnly(
                        leadingIcon: TablerRegular.dots,
                        semanticLabel: loc.questionPageActions,
                        showsTooltip: true,
                        hierarchy: PregoButtonsSolidHierarchy.tertiary,
                        size: PregoButtonsSolidSize.sm,
                        onPressed: () {
                          onMenuOpen();
                          openMenu();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short decision in a floating sheet: its [title], which wraps rather than
/// being cut, an optional [body] line, and two actions. Pops `true` for
/// [primary], `false` for [secondary], and null when closed any other way.
class const _DecisionSheet({
  required final double topInset,
  required final String title,
  required final String? body,
  required final ({Key key, String label}) secondary,
  required final ({Key key, String label}) primary,
  required final PregoButtonsSolidType primaryType,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return PregoActionSheet(
      title: title,
      topInset: topInset,
      actions: PregoSheetActions(
        secondary: PregoButtonsSolid(
          key: secondary.key,
          label: secondary.label,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: () => context.popModal(false),
        ),
        primary: PregoButtonsSolid(
          key: primary.key,
          label: primary.label,
          hierarchy: PregoButtonsSolidHierarchy.primary,
          type: primaryType,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: () => context.popModal(true),
        ),
      ),
      child: switch (body) {
        final body? => Text(body, style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary)),
        null => const SizedBox.shrink(),
      },
    );
  }
}

/// Asks whether to reject the page, with an optional note for whoever asked.
/// Pops the note, null when left empty, or nothing when cancelled; [note]
/// keeps what was written either way.
class const _RejectSheet({
  required final double topInset,
  required final String title,
  required final TextEditingController note,
  required final ValueChanged<String> onNoteChanged,
  required final VoiceFieldId voiceField,
}) extends StatefulWidget {
  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState() extends State<_RejectSheet> {
  final _form = GlobalKey<FormState>();

  void _reject() {
    if (VoiceFieldsScope.maybeRead(context)?.holdsBack(context: context, surface: widget.voiceField.surface) ?? false) {
      return;
    }
    // An over-long note shows why under the field instead of failing at the bridge.
    if (!(_form.currentState?.validate() ?? false)) return;
    final note = widget.note.text.trim();
    context.popModal((note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return PregoActionSheet(
      title: widget.title,
      topInset: widget.topInset,
      actions: PregoSheetActions(
        secondary: PregoButtonsSolid(
          key: const Key("question-page-reject-cancel"),
          label: loc.questionPageRejectConfirmCancel,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: () => context.popModal(),
        ),
        primary: PregoButtonsSolid(
          key: const Key("question-page-reject-confirm"),
          label: loc.questionPageRejectConfirmAction,
          hierarchy: PregoButtonsSolidHierarchy.primary,
          type: PregoButtonsSolidType.destructive,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: _reject,
        ),
      ),
      child: Form(
        key: _form,
        child: PregoInputField(
          key: const Key("question-page-reject-note"),
          controller: widget.note,
          onChanged: widget.onNoteChanged,
          overlay: voiceInputFieldOverlay(
            context: context,
            field: widget.voiceField,
            enabled: true,
          ),
          label: loc.questionPageRejectNoteLabel,
          hintText: loc.questionPageRejectNoteHint,
          textCapitalization: TextCapitalization.sentences,
          // A note can take a few lines; Return adds one.
          minLines: 2,
          maxLines: 6,
          validator: (value) => switch ((value ?? "").trim().length) {
            final length when length > maxRejectNoteLength => loc.questionPageRejectNoteTooLong(
              maxRejectNoteLength,
              length,
            ),
            _ => null,
          },
        ),
      ),
    );
  }
}

/// Asks for the one message a page goes back to Sesori with. Pops it, or
/// nothing when cancelled; [note] keeps what was written either way.
class const _RefineSheet({
  required final double topInset,
  required final TextEditingController note,
  required final ValueChanged<String> onNoteChanged,
  required final VoiceFieldId voiceField,

  /// How many answers stay on the page.
  required final int answers,

  /// Whether the page holds secrets the user typed, which do not.
  required final bool losesSecrets,
}) extends StatefulWidget {
  @override
  State<_RefineSheet> createState() => _RefineSheetState();
}

class _RefineSheetState() extends State<_RefineSheet> {
  final _form = GlobalKey<FormState>();

  void _refine() {
    if (VoiceFieldsScope.maybeRead(context)?.holdsBack(context: context, surface: widget.voiceField.surface) ?? false) {
      return;
    }
    if (!(_form.currentState?.validate() ?? false)) return;
    context.popModal(widget.note.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return PregoActionSheet(
      title: loc.questionPageRefineTitle,
      topInset: widget.topInset,
      actions: PregoSheetActions(
        secondary: PregoButtonsSolid(
          key: const Key("question-page-refine-cancel"),
          label: loc.questionPageRejectConfirmCancel,
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: () => context.popModal(),
        ),
        primary: PregoButtonsSolid(
          key: const Key("question-page-refine-confirm"),
          label: loc.sesoriTodoRefine,
          hierarchy: PregoButtonsSolidHierarchy.primary,
          size: PregoButtonsSolidSize.lg,
          fullWidth: true,
          onPressed: _refine,
        ),
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PregoInputField(
              key: const Key("question-page-refine-note"),
              controller: widget.note,
              onChanged: widget.onNoteChanged,
              overlay: voiceInputFieldOverlay(
                context: context,
                field: widget.voiceField,
                enabled: true,
              ),
              label: loc.questionPageRefineLabel,
              hintText: "",
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 6,
              validator: (value) => switch ((value ?? "").trim().length) {
                0 => loc.questionPageRefineNeedsNote,
                final length when length > maxRejectNoteLength => loc.questionPageRejectNoteTooLong(
                  maxRejectNoteLength,
                  length,
                ),
                _ => null,
              },
            ),
            const SizedBox(height: PregoSpacing.md),
            Text(
              [
                loc.questionPageRefineHelper(widget.answers),
                if (widget.losesSecrets) loc.questionPageRefineSecrets,
              ].join(" "),
              key: const Key("question-page-refine-helper"),
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// A settled page's full rejection note or withdrawal reason, which the bar cuts to two lines.
class const _OutcomeSheet({required final double topInset, required final String title, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return PregoActionSheet(
      title: title,
      topInset: topInset,
      actions: PregoButtonsSolid(
        key: const Key("question-page-outcome-close"),
        label: context.loc.questionPageOutcomeClose,
        hierarchy: PregoButtonsSolidHierarchy.secondary,
        size: PregoButtonsSolidSize.lg,
        fullWidth: true,
        onPressed: () => context.popModal(),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height / 2),
        child: SingleChildScrollView(
          child: SelectableText(
            text,
            key: const Key("question-page-outcome-text"),
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class const _Message({required final String text, required final VoidCallback? onRetry}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.x3l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              key: const Key("question-page-message"),
              textAlign: TextAlign.center,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: PregoSpacing.lg),
              PregoButtonsSolid(
                label: context.loc.questionPageRetry,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.md,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What Sesori, or the agent an item was for, did about the user's answer, or
/// what it changed on a page it gave back, under its [heading].
class const QuestionPageResult({super.key, required final String heading, required final String result})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return DecoratedBox(
      key: const Key("question-page-result"),
      decoration: BoxDecoration(
        color: prego.colors.bgSurface3,
        border: Border.all(color: prego.colors.borderSecondary),
        borderRadius: BorderRadius.circular(PregoRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(PregoSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: PregoSpacing.sm,
          children: [
            Text(
              heading,
              style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
            ),
            QuestionPageMarkdown(data: result, textStyle: null, linkStyle: null),
          ],
        ),
      ),
    );
  }
}

class const _PageBody({
  required final PendingPage page,
  required final PageDraft draft,
  required final PendingPageState state,
  required final ScrollController scroll,
  required final Map<String, GlobalKey> questionKeys,
  required final TextEditingController Function(String questionId) answerField,
  required final TextEditingController Function(String questionId) noteField,
  required final TextEditingController closingNote,
  required final VoiceSurface voiceSurface,
  required final VoidCallback onSubmit,
  required final VoidCallback onRefine,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final cubit = context.read<PendingPageCubit>();
    final numbers = questionPageNumbers(sections: page.sections);
    final enabled = state is PageEditing;
    final readOnly = state is PageReadOnly;
    final flagged = switch (state) {
      PageEditing(feedback: PageFeedbackInvalid(:final questionIds)) => questionIds.toSet(),
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageEditing() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() => const <String>{},
    };
    final intro = page.intro;
    final round = _roundOf(state: state);
    final result = switch (state) {
      PageReadOnly(
        reason: PageAnsweredBefore(followUp: QuestionPageActedOn(:final result)) ||
            PageAnsweredElsewhere(followUp: QuestionPageActedOn(:final result)) ||
            PageRejected(followUp: QuestionPageActedOn(:final result)),
      ) =>
        (heading: loc.sesoriInboxResultHeading, text: result),
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageEditing() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() => switch (round.whatChanged) {
        final changed? => (heading: loc.questionPageUpdatedHeading, text: changed),
        null => null,
      },
    };
    final sentEarlier = switch (state) {
      PageReadOnly(:final sentEarlier) => sentEarlier,
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageEditing() ||
      PageSubmitting() ||
      PageSettledHere() => round.sentEarlier,
    };
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            // A sliver viewport, like the chat's, so the overscroll stretch holds
            // when the content lays out again mid-scroll, as a field does when it
            // slides under a resting trackpad cursor. A SingleChildScrollView
            // snaps its overscroll back to the edge on every layout, which
            // jitters while the fingers keep pushing.
            //
            // One selection over the page's text, as in the transcript, so a
            // drag runs from one body into the next; around the scroll view, so
            // a drag past its edge scrolls it, and painted as one highlight
            // through the gaps between the areas.
            // Its own selection: an island under any area around it, though as an
            // overlay route it sits outside the desktop page's.
            child: SelectionContainer.disabled(
              child: PregoReadableSelectionArea(
                child: PregoNestedSelectionHighlight(
                  moved: scroll,
                  child: CustomScrollView(
                    controller: scroll,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(PregoSpacing.xl),
                        sliver: QuestionPageScrollAnchor(
                          page: page,
                          isEditing: !readOnly,
                          questionKeys: questionKeys,
                          // Only the page's text joins the selection around the
                          // scroll view; the options, fields and the rest stay out.
                          child: PregoSelectionOnlyInNestedAreas(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // The title is the page's largest, boldest text; the
                                // intro and bodies are muted and the section headings
                                // small labels, so each question is what the eye lands on.
                                // The title and intro, and each section's heading and
                                // body, are selectable together.
                                PregoReadableSelectionArea(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        page.title,
                                        key: const Key("question-page-title"),
                                        style: prego.textTheme.textXl.bold.copyWith(color: prego.colors.textPrimary),
                                      ),
                                      QuestionPageFold(
                                        shown: result != null,
                                        child: switch (result) {
                                          (:final heading, :final text) => Padding(
                                            padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
                                            child: QuestionPageResult(heading: heading, result: text),
                                          ),
                                          null => const SizedBox.shrink(),
                                        },
                                      ),
                                      if (intro != null) ...[
                                        const SizedBox(height: PregoSpacing.md),
                                        QuestionPageMarkdown(
                                          key: const Key("question-page-intro"),
                                          data: intro,
                                          textStyle: questionPageBodyStyle(prego: prego),
                                          linkStyle: null,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                QuestionPageFold(
                                  shown: sentEarlier.isNotEmpty,
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(top: PregoSpacing.lg),
                                    child: QuestionPageSentAnswers(parts: sentEarlier),
                                  ),
                                ),
                                for (final (sectionIndex, section) in page.sections.indexed) ...[
                                  const SizedBox(height: PregoSpacing.x3l),
                                  // A section's context sits under its only question's title, so the
                                  // question leads; several questions share it at the section's top.
                                  if (section.questions.length != 1)
                                    _SectionContext(section: section, sectionIndex: sectionIndex, ownSelection: true),
                                  for (final (questionIndex, question) in section.questions.indexed) ...[
                                    const SizedBox(height: PregoSpacing.lg),
                                    QuestionPageQuestion(
                                      key: questionKeys[question.id] ??= GlobalKey(
                                        debugLabel: "question-page-${question.id}",
                                      ),
                                      voiceSurface: voiceSurface,
                                      question: question,
                                      number: numbers[sectionIndex][questionIndex],
                                      answer: draft.answers[question.id],
                                      isUpdated: round.updatedQuestionIds.contains(question.id),
                                      enabled: enabled,
                                      issue: switch ((flagged.contains(question.id), draft.answers[question.id])) {
                                        (false, _) => null,
                                        (true, null) => QuestionPageIssue.needsAnswer,
                                        (true, PageAnswer(value: null)) => QuestionPageIssue.needsPick,
                                        (true, _) => QuestionPageIssue.refused,
                                      },
                                      answerController: answerField(question.id),
                                      noteController: noteField(question.id),
                                      showsNote: !readOnly || draft.answers[question.id]?.note != null,
                                      sectionContext: section.questions.length == 1 && _hasContext(section: section)
                                          ? _SectionContext(
                                              section: section,
                                              sectionIndex: sectionIndex,
                                              ownSelection: false,
                                            )
                                          : null,
                                    ),
                                  ],
                                ],
                                // A read-only page shows the closing note only when one was
                                // written; a submitting page keeps it so nothing moves. It
                                // folds away when the page settles while open.
                                QuestionPageFold(
                                  shown: !readOnly || draft.note != null,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      const SizedBox(height: PregoSpacing.x4l),
                                      Text(
                                        loc.questionPageClosingNoteTitle,
                                        style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary),
                                      ),
                                      const SizedBox(height: PregoSpacing.md),
                                      QuestionPageTextField(
                                        key: const Key("question-page-closing-note"),
                                        controller: closingNote,
                                        hint: loc.questionPageClosingNoteHint,
                                        enabled: enabled,
                                        isFlagged: false,
                                        minLines: 2,
                                        onChanged: (note) => cubit.setNote(note: note),
                                        voiceField: (surface: voiceSurface, kind: VoiceFieldKind.note, id: page.id),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _Bar(
            page: page,
            draft: draft,
            state: state,
            bottomInset: bottomInset,
            maxHeight: constraints.maxHeight,
            onSubmit: onSubmit,
            onRefine: onRefine,
          ),
        ],
      ),
    );
  }
}

bool _hasContext({required PageSection section}) =>
    section.heading != null || section.body != null || section.images.isNotEmpty;

/// A section's heading, body and images: the context its questions share.
class const _SectionContext({
  required final PageSection section,
  required final int sectionIndex,

  /// Whether the heading and body get their own selection: true at the
  /// section's top, false under a question's title, where they join its.
  required final bool ownSelection,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.heading case final heading?) ...[
          Text(
            heading,
            key: Key("question-page-section-heading-$sectionIndex"),
            style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.sm),
        ],
        if (section.body case final body?) ...[
          QuestionPageMarkdown(
            key: Key("question-page-section-body-$sectionIndex"),
            data: body,
            textStyle: questionPageBodyStyle(prego: prego),
            linkStyle: null,
          ),
          const SizedBox(height: PregoSpacing.md),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (section.heading != null || section.body != null)
          ownSelection ? PregoReadableSelectionArea(child: text) : text,
        for (final image in section.images) ...[
          QuestionPageImage(image: image, maxHeight: questionPageImageMaxHeight),
          const SizedBox(height: PregoSpacing.md),
        ],
      ],
    );
  }
}

/// The sticky bar: what's left and Submit while the page waits, or how it
/// settled. It keeps one height in every state, so a change never moves the
/// page above it, except a problem longer than its two lines, which grows it.
class const _Bar({
  required final PendingPage page,
  required final PageDraft draft,
  required final PendingPageState state,
  required final double bottomInset,

  /// The height the bar shares with the page above it.
  required final double maxHeight,
  required final VoidCallback onSubmit,
  required final VoidCallback onRefine,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final hasQuestions = page.sections.any(
      (section) => section.questions.any((question) => question.kind is! PageQuestionKindUnknown),
    );
    final duration = context.isReducedMotion ? Duration.zero : _contentDuration;
    // The bar holds two lines, so a note or reason also opens in full on tap.
    final settled = switch (state) {
      PageReadOnly(reason: PageAnsweredBefore(followUp: QuestionPageWithSesori())) => (
        TablerRegular.clock,
        [loc.sesoriInboxWithSesori, loc.questionPageAnswersSent(draft.answers.length)].join(" · "),
        null,
      ),
      PageReadOnly(reason: PageAnsweredBefore()) => (TablerRegular.circle_check, loc.questionPageAnswered, null),
      PageReadOnly(reason: PageWithSesori(sendRefused: true)) => (
        TablerRegular.clock,
        loc.questionPageAlreadyWithSesori,
        null,
      ),
      PageReadOnly(reason: PageWithSesori(:final refineNote?)) => (
        TablerRegular.clock,
        [loc.sesoriInboxWithSesori, loc.sesoriTodoRefineSentNote(refineNote)].join(" · "),
        (title: loc.sesoriTodoRefineSent, text: refineNote),
      ),
      PageReadOnly(reason: PageWithSesori(refineNote: null)) => (
        TablerRegular.clock,
        [loc.sesoriInboxWithSesori, loc.questionPageAnswersSent(draft.answers.length)].join(" · "),
        null,
      ),
      PageReadOnly(reason: PageAnsweredElsewhere(:final followUp)) => (
        followUp is QuestionPageWithSesori ? TablerRegular.clock : TablerRegular.circle_check,
        [
          if (followUp is QuestionPageWithSesori) loc.sesoriInboxWithSesori,
          loc.questionPageAnsweredElsewhere,
        ].join(" · "),
        null,
      ),
      // No outcome is known yet, so nothing suggests the answers were taken.
      PageReadOnly(reason: PageClosedElsewhere()) => (
        TablerRegular.info_circle,
        loc.questionPageClosedElsewhere,
        null,
      ),
      PageReadOnly(reason: PageRejected(:final note, :final followUp)) => (
        followUp is QuestionPageWithSesori ? TablerRegular.clock : TablerRegular.circle_x,
        [
          if (followUp is QuestionPageWithSesori) loc.sesoriInboxWithSesori,
          loc.questionPageRejected,
          ?note,
        ].join(" · "),
        switch (note) {
          final note? => (title: loc.questionPageRejected, text: note),
          null => null,
        },
      ),
      PageReadOnly(reason: PageWithdrawn(:final reason)) => (
        TablerRegular.arrow_back_up,
        loc.questionPageWithdrawn(reason),
        (title: loc.questionPageWithdrawnTitle, text: reason),
      ),
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageEditing() ||
      PageSubmitting() ||
      PageSettledHere() ||
      PageReadOnly() => null,
    };
    final Widget content;
    if (settled case (final icon, final label, final detail)) {
      final row = MouseRegion(
        cursor: detail == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
        child: GestureDetector(
          key: const ValueKey("settled"),
          behavior: HitTestBehavior.opaque,
          onTap: switch (detail) {
            final detail? => () {
              final topInset = MediaQuery.paddingOf(context).top;
              unawaited(
                showPregoModalRoute<void>(
                  context: context,
                  routeSettings: null,
                  builder: (_) => _OutcomeSheet(topInset: topInset, title: detail.title, text: detail.text),
                ),
              );
            },
            null => null,
          },
          child: Semantics(
            button: detail != null,
            child: Row(
              children: [
                Icon(icon, size: PregoIconSize.md, color: prego.colors.textSecondary),
                const SizedBox(width: PregoSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    key: const Key("question-page-settled"),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: prego.textTheme.textSm.medium.copyWith(color: prego.colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      // Without an outcome to open, the row is text to select; with one, it is
      // a control, whose label stays out of the selection.
      content = detail == null ? row : SelectionContainer.disabled(child: row);
    } else {
      final round = _roundOf(state: state);
      final left = context.read<PendingPageCubit>().unanswered(page: page, draft: draft, replies: round.replies).length;
      final total = PageDraft.answerableIn(page: page);
      final problem = _problem(state: state, loc: loc);
      final problemMaxHeight = maxHeight / 3;
      final sending = switch (state) {
        // A sent page leaves looking as it did while sending.
        PageSubmitting(:final action) || PageSettledHere(:final action) => action,
        PageLoading() ||
        PageMissing() ||
        PageUnsupported() ||
        PageLoadFailed() ||
        PageEditing() ||
        PageReadOnly() => null,
      };
      final takesParts = round.replies == QuestionPageReplies.parts;
      final sendsSome = takesParts && left > 0 && left < total;
      final submit = PregoButtonsSolid(
        key: const Key("question-page-submit"),
        label: switch (hasQuestions) {
          true when sendsSome => loc.questionPageSendAnswers(total - left, total),
          true => loc.questionPageSubmit,
          false => loc.questionPageDone,
        },
        hierarchy: PregoButtonsSolidHierarchy.primary,
        size: PregoButtonsSolidSize.md,
        isLoading: switch (sending) {
          PageAction.submit || PageAction.sendAnswers => true,
          PageAction.reject || PageAction.refine || null => false,
        },
        onPressed: state is PageEditing ? onSubmit : null,
      );
      final isLargeText = MediaQuery.textScalerOf(context).scale(1) > _sharedLineTextScale;
      content = takesParts || isLargeText
          ? _StackedActions(
              key: const ValueKey("open"),
              problem: problem,
              problemMaxHeight: problemMaxHeight,
              refine: takesParts
                  ? PregoButtonsSolid(
                      key: const Key("question-page-refine"),
                      label: loc.sesoriTodoRefine,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      isLoading: sending == PageAction.refine,
                      onPressed: state is PageEditing ? onRefine : null,
                    )
                  : null,
              left: hasQuestions && !sendsSome ? _LeftPill(left: left) : null,
              submit: submit,
            )
          : Row(
              key: const ValueKey("open"),
              children: [
                Expanded(
                  child: _Problem(
                    text: problem,
                    maxHeight: problemMaxHeight,
                    alignment: AlignmentDirectional.centerStart,
                  ),
                ),
                const SizedBox(width: PregoSpacing.lg),
                if (hasQuestions) ...[_LeftPill(left: left), const SizedBox(width: PregoSpacing.md)],
                submit,
              ],
            );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: prego.colors.borderSecondary)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, 0, PregoSpacing.xl, bottomInset),
        // A problem never hides behind an ellipsis: a long one, or large
        // text, grows the bar, and scrolls before it would push the buttons
        // off the screen.
        child: PregoAnimatedSize(
          duration: duration,
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: _barHeight,
              maxHeight: math.max(_barHeight, maxHeight - bottomInset),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.md),
              child: AnimatedSwitcher(
                duration: duration,
                layoutBuilder: (current, previous) =>
                    Stack(alignment: AlignmentDirectional.centerStart, children: [...previous, ?current]),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What the last submit or dismiss left wrong, if anything.
  static String? _problem({required PendingPageState state, required AppLocalizations loc}) => switch (state) {
    PageEditing(
      feedback: PageFeedbackFailed(action: PageAction.submit || PageAction.sendAnswers, pageChanged: false),
    ) =>
      loc.questionPageSubmitFailed,
    PageEditing(feedback: PageFeedbackFailed(action: PageAction.submit || PageAction.sendAnswers, pageChanged: true)) =>
      loc.questionPageSubmitFailedChanged,
    PageEditing(feedback: PageFeedbackFailed(action: PageAction.reject, pageChanged: false)) =>
      loc.questionPageRejectFailed,
    PageEditing(feedback: PageFeedbackFailed(action: PageAction.reject, pageChanged: true)) =>
      loc.questionPageRejectFailedChanged,
    PageEditing(feedback: PageFeedbackFailed(action: PageAction.refine, pageChanged: false)) =>
      loc.questionPageRefineFailed,
    PageEditing(feedback: PageFeedbackFailed(action: PageAction.refine, pageChanged: true)) =>
      loc.questionPageRefineFailedChanged,
    PageEditing(feedback: PageFeedbackNothingAnswered()) => loc.questionPageNothingAnswered,
    PageEditing(feedback: PageFeedbackWithSesori()) => loc.questionPageAlreadyWithSesori,
    PageEditing(feedback: PageFeedbackDecisionOnly()) => loc.questionPageDecisionOnly,
    PageEditing(feedback: PageFeedbackUnknownResult()) => loc.questionPageUnknownResult,
    PageEditing(feedback: PageFeedbackSecretNotKept()) => loc.questionPageSecretNotKept,
    PageEditing(feedback: PageFeedbackSecretTooLong()) => loc.questionPageSecretTooLong,
    PageEditing(feedback: PageFeedbackChanged(), :final round) =>
      round.updatedQuestionIds.isEmpty ? loc.questionPageChanged : loc.questionPageChangedMarked,
    PageEditing(feedback: PageFeedbackInvalid(:final questionIds)) when questionIds.isNotEmpty =>
      loc.questionPageInvalid(
        questionIds.length,
      ),
    PageEditing() ||
    PageSubmitting() ||
    PageSettledHere() ||
    PageReadOnly() ||
    PageLoading() ||
    PageMissing() ||
    PageUnsupported() ||
    PageLoadFailed() => null,
  };
}

/// What the last send left wrong, which cross-fades with the message before it.
/// Taller than [maxHeight], it scrolls.
class const _Problem({
  required final String? text,
  required final double maxHeight,
  required final AlignmentDirectional alignment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Semantics(
      liveRegion: true,
      child: AnimatedSwitcher(
        duration: context.isReducedMotion ? Duration.zero : _contentDuration,
        layoutBuilder: (current, previous) => Stack(alignment: alignment, children: [...previous, ?current]),
        child: switch (text) {
          final text? => ConstrainedBox(
            key: ValueKey(text),
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              key: const Key("question-page-problem"),
              primary: false,
              child: Text(
                text,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
              ),
            ),
          ),
          null => const SizedBox.shrink(),
        },
      ),
    );
  }
}

/// The bar of a page that takes parts, and any bar with large text: [refine]
/// at its start, [left] and [submit] at its end, and [problem] above them, so
/// it has the whole width. Actions too wide for one line wrap onto two.
class const _StackedActions({
  super.key,
  required final String? problem,
  required final double problemMaxHeight,

  /// Null on a page that takes one reply.
  required final Widget? refine,

  /// Null while [submit] itself counts the answers.
  required final Widget? left,
  required final Widget submit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // With a keyboard up it gives way to the buttons.
      Flexible(
        child: _Problem(
          text: problem,
          maxHeight: problemMaxHeight,
          alignment: AlignmentDirectional.topStart,
        ),
      ),
      if (problem != null) const SizedBox(height: PregoSpacing.md),
      Wrap(
        alignment: refine == null ? WrapAlignment.end : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: PregoSpacing.md,
        runSpacing: PregoSpacing.md,
        children: [
          ?refine,
          PregoAnimatedSize(
            duration: context.isReducedMotion ? Duration.zero : _contentDuration,
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.centerEnd,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (left case final left?) ...[left, const SizedBox(width: PregoSpacing.md)],
                Flexible(child: submit),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

/// How many questions are [left] unanswered, or a check mark once none is.
/// It cross-fades between counts and eases to each one's width; Submit sits
/// after it at the bar's end, so a change never moves Submit.
class const _LeftPill({required final int left}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final duration = context.isReducedMotion ? Duration.zero : _contentDuration;
    return PregoAnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.centerEnd,
      child: AnimatedSwitcher(
        duration: duration,
        layoutBuilder: (current, previous) =>
            Stack(alignment: AlignmentDirectional.centerEnd, children: [...previous, ?current]),
        child: Container(
          key: ValueKey(left),
          constraints: const BoxConstraints(minWidth: _pillHeight, minHeight: _pillHeight),
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md),
          decoration: BoxDecoration(
            color: prego.colors.bgTertiary,
            borderRadius: BorderRadius.circular(PregoRadius.full),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: left == 0
                ? Icon(
                    TablerRegular.check,
                    key: const Key("question-page-all-answered"),
                    size: PregoIconSize.sm,
                    color: prego.colors.fgSuccessPrimary,
                    semanticLabel: loc.questionPageAllAnswered,
                  )
                : Text(
                    loc.questionPageLeft(left),
                    key: const Key("question-page-left"),
                    style: prego.textTheme.textXs.bold.copyWith(color: prego.colors.textSecondary),
                  ),
          ),
        ),
      ),
    );
  }
}
