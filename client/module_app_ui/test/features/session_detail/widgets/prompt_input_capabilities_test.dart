import "dart:async";
import "dart:convert";
import "dart:io";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../helpers/composer_attachment_dispatcher_fixture.dart";

class _NoOpImageClipboard() implements ImageClipboard {
  @override
  Future<Uint8List?> readImage() async => null;

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}

class _PendingComposerFilePicker() implements ComposerFilePicker {
  Completer<ComposerPickResult?> result = Completer();

  @override
  Future<ComposerPickResult?> pick({required ComposerPickSource source}) => result.future;
}

/// A picker the user always dismisses, recording the source of each opening.
class _CountingComposerFilePicker() implements ComposerFilePicker {
  final sources = <ComposerPickSource>[];
  int get picks => sources.length;

  @override
  Future<ComposerPickResult?> pick({required ComposerPickSource source}) async {
    sources.add(source);
    return null;
  }
}

/// Hands over [paths] from Files and nothing from Photos, recording each source.
class _FilesComposerFilePicker({required final List<String> _paths}) implements ComposerFilePicker {
  final sources = <ComposerPickSource>[];

  @override
  Future<ComposerPickResult?> pick({required ComposerPickSource source}) async {
    sources.add(source);
    return switch (source) {
      ComposerPickSource.photos => null,
      ComposerPickSource.files => ComposerPickedHostPaths(paths: _paths, oversizedCount: 0),
    };
  }
}

/// A Files pick whose only file the platform picker held back as over 50 MB,
/// as Android's does.
class const _OversizedComposerFilePicker() implements ComposerFilePicker {
  @override
  Future<ComposerPickResult?> pick({required ComposerPickSource source}) async =>
      const ComposerPickedHostPaths(paths: [], oversizedCount: 1);
}

class const _FailingComposerFilePicker() implements ComposerFilePicker {
  @override
  Future<ComposerPickResult?> pick({required ComposerPickSource source}) async => throw StateError("picker failed");
}

class _FixedImageClipboard({required final Uint8List _bytes}) implements ImageClipboard {
  @override
  Future<Uint8List?> readImage() async => _bytes;

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}

class _PendingDownscaleBuilder() implements ComposerImageDownscaleBuilder {
  final result = Completer<ComposerImageDownscaleResult>();

  @override
  Future<ComposerImageDownscaleResult> downscale({
    required Uint8List bytes,
    required SupportedRasterImageFormat format,
  }) => result.future;
}

/// Hands out one clipboard read per paste, in order; `null` is a text-only paste.
class _QueuedImageClipboard({required final List<Uint8List?> _images}) implements ImageClipboard {
  @override
  Future<Uint8List?> readImage() async => _images.removeAt(0);

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}

/// Lets each downscale settle on its own, in any order.
class _QueuedDownscaleBuilder() implements ComposerImageDownscaleBuilder {
  final results = <Completer<ComposerImageDownscaleResult>>[];

  @override
  Future<ComposerImageDownscaleResult> downscale({
    required Uint8List bytes,
    required SupportedRasterImageFormat format,
  }) {
    final result = Completer<ComposerImageDownscaleResult>();
    results.add(result);
    return result.future;
  }
}

/// Turns every image into [_bytes], as if downscaling produced them.
class const _FixedDownscaleBuilder({required final Uint8List _bytes}) implements ComposerImageDownscaleBuilder {
  @override
  Future<ComposerImageDownscaleResult> downscale({
    required Uint8List bytes,
    required SupportedRasterImageFormat format,
  }) async => ComposerImageDownscaled(bytes: _bytes);
}

/// An image clipboard that counts its reads.
class _CountingImageClipboard({required final Uint8List? _bytes}) implements ImageClipboard {
  int reads = 0;

  @override
  Future<Uint8List?> readImage() async {
    reads++;
    return _bytes;
  }

  @override
  Future<void> writeImage({required Uint8List bytes}) async {}
}

class const _FixedFileClipboard({required final List<String> _paths}) implements FileClipboard {
  @override
  Future<List<String>> readPaths() async => _paths;
}

/// Hands out one copied-file read per paste, in order, and counts the reads.
class _QueuedFileClipboard({required final List<List<String>> _copies}) implements FileClipboard {
  int reads = 0;

  @override
  Future<List<String>> readPaths() async {
    reads++;
    return _copies.removeAt(0);
  }
}

/// Fails the copied-file read only when the test completes it.
class _PendingFailingFileClipboard() implements FileClipboard {
  final failure = Completer<List<String>>();

  @override
  Future<List<String>> readPaths() => failure.future;
}

class _MockVoiceInputCubit() extends MockCubit<VoiceInputState> implements VoiceInputCubit;

/// The composer's labelled buttons keep their tooltip's words off the semantics
/// tree, which is what `find.byTooltip` reads.
Finder _tooltip(String message) => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == message);

void main() {
  testWidgets("starts at the handed-over caret and reports busy while an insert or a word is pending", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final picker = _PendingComposerFilePicker();
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: picker,
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: false,
    );
    final clipboard = _NoOpImageClipboard();
    final busy = <bool>[];
    final selections = <({int base, int extent})>[];
    final busyWhenCleared = <List<bool>>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => clipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: PromptInput(
              initialSelection: (base: 5, extent: 2),
              onBusyChanged: busy.add,
              onSelectionChanged: selections.add,
              isBusy: false,
              hasMessages: false,
              canSend: true,
              lockedNote: null,
              submitAction: null,
              onSend: ({required draft, required command, required attachments}) {},
              onVoiceTranscriptionFinished: null,
              onDraftChanged: (_) {},
              onDraftCleared: () => busyWhenCleared.add([...busy]),
              onAbort: () {},
              surfaceStyleController: surfaceStyle,
              sideQuestion: null,
              composerHeader: null,
              composerTrailing: null,
              availableCommands: const [],
              stagedCommand: null,
              onCommandSelected: (_) {},
              onCommandCleared: () {},
              attachmentsSupported: true,
              fileUploadsSupported: false,
              draftIdentity: "handoff-session",
              restorationKey: null,
              initialDraft: ComposerDraft.typed(text: "carry on"),
              initialAttachments: const [],
              onAttachmentsChanged: null,
              autofocus: false,
              onInitialAttachmentsConsumed: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    // A backward selection keeps its active end.
    expect(field.controller?.selection, const TextSelection(baseOffset: 5, extentOffset: 2));

    field.controller?.selection = const TextSelection(baseOffset: 4, extentOffset: 1);
    expect(selections, [(base: 4, extent: 1)]);

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pump();
    expect(busy, [true]);
    picker.result.complete(null);
    await tester.pumpAndSettle();
    expect(busy, [true, false]);

    field.controller?.value = const TextEditingValue(
      text: "carry onw",
      selection: TextSelection.collapsed(offset: 9),
      composing: TextRange(start: 6, end: 9),
    );
    expect(busy, [true, false, true]);
    field.controller?.value = const TextEditingValue(
      text: "carry onward",
      selection: TextSelection.collapsed(offset: 12),
    );
    expect(busy, [true, false, true, false]);

    // Send ends a composed word, but reports it settled only after the sent
    // draft is cleared, so an outcome that report releases is not wiped.
    field.controller?.value = const TextEditingValue(
      text: "carry onward and",
      selection: TextSelection.collapsed(offset: 16),
      composing: TextRange(start: 13, end: 16),
    );
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();
    expect(busyWhenCleared, [
      [true, false, true, false, true],
    ]);
    expect(busy, [true, false, true, false, true, false]);

    // A pick that settles after the composer is gone reports nothing.
    picker.result = Completer();
    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pump();
    expect(busy, [true, false, true, false, true, false, true]);
    await tester.pumpWidget(const SizedBox());
    picker.result.complete(null);
    await tester.pump();
    expect(busy, [true, false, true, false, true, false, true]);
    expect(tester.takeException(), isNull);
  });

  testWidgets("dropped paths stage images and type the rest at the caret on a local bridge", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final drops = StreamController<List<String>>();
    addTearDown(drops.close);
    final root = Directory.systemTemp.createTempSync("composer_drop_test");
    addTearDown(() => root.deleteSync(recursive: true));
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    final imagePath = (File("${root.path}/shot.png")..writeAsBytesSync(png)).path;
    final notesPath = (File("${root.path}/notes.dart")..writeAsStringSync("void main() {}")).path;
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: true,
    );
    final clipboard = _NoOpImageClipboard();
    final reportedAttachments = <List<ComposerAttachment>>[];
    final busy = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.pointer,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => clipboard,
          fileClipboard: null,
          droppedPaths: drops.stream,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: PromptInput(
              initialSelection: (base: 3, extent: 3),
              onBusyChanged: busy.add,
              onSelectionChanged: null,
              isBusy: false,
              hasMessages: false,
              canSend: true,
              lockedNote: null,
              submitAction: null,
              onSend: ({required draft, required command, required attachments}) {},
              onVoiceTranscriptionFinished: null,
              onDraftChanged: (_) {},
              onDraftCleared: () {},
              onAbort: () {},
              surfaceStyleController: surfaceStyle,
              sideQuestion: null,
              composerHeader: null,
              composerTrailing: null,
              availableCommands: const [],
              stagedCommand: null,
              onCommandSelected: (_) {},
              onCommandCleared: () {},
              attachmentsSupported: true,
              fileUploadsSupported: false,
              draftIdentity: "drop-session",
              restorationKey: null,
              initialDraft: ComposerDraft.typed(text: "see and fix"),
              initialAttachments: const [],
              onAttachmentsChanged: reportedAttachments.add,
              autofocus: false,
              onInitialAttachmentsConsumed: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    drops.add([notesPath, imagePath]);
    await tester.pump();
    expect(busy, [true]);
    // Real file reads only finish outside the fake clock.
    for (var tries = 0; tries < 100 && busy.last; tries++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, "see $notesPath and fix");
    expect(reportedAttachments.last.single.filename, "shot.png");
    expect(tester.takeException(), isNull);
  });

  testWidgets("a drop turned away for several reasons gets one notice naming each, and it stays up longer", (
    tester,
  ) async {
    final drops = StreamController<List<String>>();
    addTearDown(drops.close);
    final root = Directory.systemTemp.createTempSync("composer_drop_reasons_test");
    addTearDown(() => root.deleteSync(recursive: true));
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    final imagePath = (File("${root.path}/shot.png")..writeAsBytesSync(png)).path;
    final notesPath = (File("${root.path}/notes.dart")..writeAsStringSync("void main() {}")).path;
    final libPath = (Directory("${root.path}/lib")..createSync()).path;
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.files,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        downscaleBuilder: const ComposerImageDownscaleBuilder(),
        bridgeIsLocal: false,
      ),
      clipboard: _NoOpImageClipboard(),
      fileClipboard: null,
      droppedPaths: drops.stream,
      voiceCubit: null,
      attachmentsSupported: false,
      fileUploadsSupported: false,
      onAttachmentsChanged: (_) {},
      onSend: null,
    );

    drops.add([notesPath, imagePath, libPath]);
    await _settleFileReads(tester);

    expect(
      find.text(
        "A file wasn't added. Only images can be sent to another computer for now.\n"
        "A folder wasn't added. Folders can't be sent to another computer.\n"
        "An image wasn't added. This agent doesn't accept images.",
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 3500));
    expect(find.textContaining("A folder wasn't added."), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(find.textContaining("A folder wasn't added."), findsNothing);
  });

  group("on a bridge on another computer that saves uploads", () {
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    late Directory root;
    late String imagePath;
    late String notesPath;

    setUp(() {
      root = Directory.systemTemp.createTempSync("composer_remote_files_test");
      imagePath = (File("${root.path}/shot.png")..writeAsBytesSync(png)).path;
      notesPath = (File("${root.path}/notes.dart")..writeAsStringSync("void main() {}")).path;
    });

    tearDown(() => root.deleteSync(recursive: true));

    Future<void> pumpRemote({
      required WidgetTester tester,
      required ComposerAttachKind attachKind,
      required ComposerAttachmentDispatcher dispatcher,
      required ImageClipboard clipboard,
      required Stream<List<String>>? droppedPaths,
      required bool? attachmentsSupported,
      required bool? fileUploadsSupported,
      required ValueChanged<List<ComposerAttachment>> onAttachmentsChanged,
      required PromptSubmitCallback? onSend,
    }) => _pumpAttachComposer(
      tester: tester,
      attachKind: attachKind,
      dispatcher: dispatcher,
      clipboard: clipboard,
      fileClipboard: const _FixedFileClipboard(paths: []),
      droppedPaths: droppedPaths,
      voiceCubit: null,
      attachmentsSupported: attachmentsSupported,
      fileUploadsSupported: fileUploadsSupported,
      onAttachmentsChanged: onAttachmentsChanged,
      onSend: onSend,
    );

    ComposerAttachmentDispatcher remoteDispatcher({required ComposerFilePicker filePicker}) =>
        composerAttachmentDispatcherForTest(
          filePicker: filePicker,
          downscaleBuilder: const ComposerImageDownscaleBuilder(),
          bridgeIsLocal: false,
        );

    testWidgets("the plus opens the picker for a harness without images, and is gone when neither is taken", (
      tester,
    ) async {
      final picker = _CountingComposerFilePicker();
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: remoteDispatcher(filePicker: picker),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: false,
        fileUploadsSupported: true,
        onAttachmentsChanged: (_) {},
        onSend: null,
      );
      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach files"));
      await tester.pumpAndSettle();
      expect(picker.picks, 1);

      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: remoteDispatcher(filePicker: picker),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: false,
        fileUploadsSupported: false,
        onAttachmentsChanged: (_) {},
        onSend: null,
      );
      await tester.pumpAndSettle();
      // Only the slash action is left, so it shows without a chevron.
      expect(_tooltip("More actions"), findsNothing);
      expect(_tooltip("Slash commands"), findsOneWidget);
      expect(_tooltip("Attach files"), findsNothing);
    });

    testWidgets("on mobile the plus offers Photos and Files where uploads are saved, and a Files pick stages a file", (
      tester,
    ) async {
      final picker = _FilesComposerFilePicker(paths: [notesPath]);
      final reportedAttachments = <List<ComposerAttachment>>[];
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.photosAndFiles,
        dispatcher: remoteDispatcher(filePicker: picker),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: true,
        fileUploadsSupported: true,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );
      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach photos or files"));
      await tester.pumpAndSettle();
      expect(picker.sources, isEmpty, reason: "The plus only opens the menu.");
      expect(find.text("Photos"), findsOneWidget);

      await tester.tap(find.text("Files"));
      await _settleFileReads(tester);
      await tester.pumpAndSettle();

      expect(picker.sources, [ComposerPickSource.files]);
      final staged = reportedAttachments.last.single;
      if (staged is! ComposerFileAttachment) fail("expected a staged file, got $staged");
      expect(staged.filename, "notes.dart");
      expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);
    });

    testWidgets("a Photos / Files choice made after the composer left the screen opens nothing", (tester) async {
      final picker = _CountingComposerFilePicker();
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.photosAndFiles,
        dispatcher: remoteDispatcher(filePicker: picker),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: true,
        fileUploadsSupported: true,
        onAttachmentsChanged: (_) {},
        onSend: null,
      );
      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach photos or files"));
      await tester.pumpAndSettle();

      // The screen drops the composer while its menu stays up.
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      );
      expect(find.byType(PromptInput), findsNothing);
      await tester.tap(find.text("Files"));
      await tester.pumpAndSettle();

      expect(picker.picks, 0);
      expect(find.text("Files"), findsNothing);
    });

    testWidgets("a Files pick the picker held back for its size shows the size notice for longer", (tester) async {
      final notice = find.text("An attachment wasn't added. Attachments are limited to 50 MB per message.");
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.photosAndFiles,
        dispatcher: remoteDispatcher(filePicker: const _OversizedComposerFilePicker()),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: true,
        fileUploadsSupported: true,
        onAttachmentsChanged: (_) {},
        onSend: null,
      );
      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach photos or files"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Files"));
      await tester.pump();
      await tester.pump();
      expect(notice, findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3500));
      expect(notice, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
    });

    testWidgets("a Files pick that fails shows its notice for longer", (tester) async {
      final notice = find.text("Couldn't add the attachment.");
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.photosAndFiles,
        dispatcher: remoteDispatcher(filePicker: const _FailingComposerFilePicker()),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: true,
        fileUploadsSupported: true,
        onAttachmentsChanged: (_) {},
        onSend: null,
      );
      await tester.tap(_tooltip("More actions"));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach photos or files"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Files"));
      await tester.pump();
      await tester.pump();
      expect(notice, findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3500));
      expect(notice, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
    });

    testWidgets("on mobile the plus opens the gallery straight away until the bridge says it saves uploads", (
      tester,
    ) async {
      final picker = _CountingComposerFilePicker();
      for (final fileUploadsSupported in [false, null]) {
        await pumpRemote(
          tester: tester,
          attachKind: ComposerAttachKind.photosAndFiles,
          dispatcher: remoteDispatcher(filePicker: picker),
          clipboard: _NoOpImageClipboard(),
          droppedPaths: null,
          attachmentsSupported: true,
          fileUploadsSupported: fileUploadsSupported,
          onAttachmentsChanged: (_) {},
          onSend: null,
        );
        await tester.pumpAndSettle();
        await tester.tap(_tooltip("More actions"));
        await tester.pumpAndSettle();
        await tester.tap(_tooltip("Attach image"));
        await tester.pumpAndSettle();
        expect(find.text("Files"), findsNothing, reason: "fileUploadsSupported: $fileUploadsSupported");
      }

      expect(picker.sources, [ComposerPickSource.photos, ComposerPickSource.photos]);
    });

    testWidgets("a dropped file stages as a named tile the close button removes", (tester) async {
      final drops = StreamController<List<String>>();
      addTearDown(drops.close);
      final reportedAttachments = <List<ComposerAttachment>>[];
      final semantics = tester.ensureSemantics();
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: remoteDispatcher(filePicker: const NoOpComposerFilePicker()),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: drops.stream,
        attachmentsSupported: false,
        fileUploadsSupported: true,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );

      drops.add([notesPath]);
      await _settleFileReads(tester);
      await tester.pumpAndSettle();

      final staged = reportedAttachments.last.single;
      if (staged is! ComposerFileAttachment) fail("expected a staged file, got $staged");
      expect(staged.source, ComposerAttachmentSource.drop);
      expect(staged.filename, "notes.dart");
      expect(staged.mime, composerFileAttachmentMime);
      expect(utf8.decode(staged.bytes), "void main() {}");
      expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);
      expect(find.bySemanticsLabel("notes.dart"), findsOneWidget);
      expect(_tooltip("notes.dart"), findsOneWidget);
      expect(find.text("DART"), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, "see attached");

      await tester.tap(_tooltip("Remove attachment"));
      await tester.pumpAndSettle();
      expect(reportedAttachments.last, isEmpty);
      expect(find.byType(PregoFileAttachmentPreview), findsNothing);
      semantics.dispose();
    });

    testWidgets("a pasted image for a harness without images stages as pasted-image.png", (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return switch (call.method) {
          "Clipboard.getData" => <String, Object?>{"text": ""},
          "Clipboard.hasStrings" => <String, Object?>{"value": false},
          _ => null,
        };
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final reportedAttachments = <List<ComposerAttachment>>[];
      await pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: remoteDispatcher(filePicker: const NoOpComposerFilePicker()),
        clipboard: _FixedImageClipboard(bytes: png),
        droppedPaths: null,
        attachmentsSupported: false,
        fileUploadsSupported: true,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );
      await tester.showKeyboard(find.byType(EditableText));
      final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
      Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
      await _settleFileReads(tester);
      await tester.pumpAndSettle();

      final staged = reportedAttachments.last.single;
      if (staged is! ComposerFileAttachment) fail("expected a staged file, got $staged");
      expect(staged.source, ComposerAttachmentSource.paste);
      expect(staged.filename, "pasted-image.png");
      expect(staged.mime, composerFileAttachmentMime);
      expect(staged.bytes, png);
      expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);
    });

    testWidgets("losing uploads drops staged files and keeps images; an unknown answer keeps both", (tester) async {
      final drops = StreamController<List<String>>();
      addTearDown(drops.close);
      final reportedAttachments = <List<ComposerAttachment>>[];
      final dispatcher = remoteDispatcher(filePicker: const NoOpComposerFilePicker());
      Future<void> pumpWith({required bool attachmentsSupported, required bool? fileUploadsSupported}) => pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: dispatcher,
        clipboard: _NoOpImageClipboard(),
        droppedPaths: drops.stream,
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: fileUploadsSupported,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );
      List<Type> stagedKinds() => [
        for (final attachment in reportedAttachments.last) attachment.runtimeType,
      ];

      await pumpWith(attachmentsSupported: true, fileUploadsSupported: true);
      drops.add([notesPath, imagePath]);
      await _settleFileReads(tester);
      await tester.pumpAndSettle();
      expect(stagedKinds(), [ComposerFileAttachment, ComposerImageAttachment]);

      await pumpWith(attachmentsSupported: true, fileUploadsSupported: null);
      await tester.pumpAndSettle();
      expect(stagedKinds(), [ComposerFileAttachment, ComposerImageAttachment]);
      expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);

      await pumpWith(attachmentsSupported: true, fileUploadsSupported: false);
      await tester.pumpAndSettle();
      expect(stagedKinds(), [ComposerImageAttachment]);
      expect(find.byType(PregoFileAttachmentPreview), findsNothing);

      await pumpWith(attachmentsSupported: false, fileUploadsSupported: false);
      await tester.pumpAndSettle();
      expect(reportedAttachments.last, isEmpty);
    });

    group("a Files pick still open when the capabilities change", () {
      const sizeNotice = "An attachment wasn't added. Attachments are limited to 50 MB per message.";
      late _PendingComposerFilePicker picker;
      late List<List<ComposerAttachment>> reportedAttachments;

      Future<void> pumpWith(
        WidgetTester tester, {
        required bool? attachmentsSupported,
        required bool? fileUploadsSupported,
      }) => pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.photosAndFiles,
        dispatcher: remoteDispatcher(filePicker: picker),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: null,
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: fileUploadsSupported,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );

      /// Opens Files on a composer whose bridge saves uploads and leaves the
      /// picker open.
      Future<void> openFilesPick(WidgetTester tester) async {
        picker = _PendingComposerFilePicker();
        reportedAttachments = [];
        await pumpWith(tester, attachmentsSupported: true, fileUploadsSupported: true);
        await tester.tap(_tooltip("More actions"));
        await tester.pumpAndSettle();
        await tester.tap(_tooltip("Attach photos or files"));
        await tester.pumpAndSettle();
        await tester.tap(find.text("Files"));
        await tester.pump();
      }

      /// The picker hands back the notes file and one it held back as over 50 MB.
      Future<void> finishPick(WidgetTester tester) async {
        picker.result.complete(ComposerPickedHostPaths(paths: [notesPath], oversizedCount: 1));
        await _settleFileReads(tester);
        await tester.pump();
      }

      final blips = <String, List<({bool? attachmentsSupported, bool? fileUploadsSupported})>>{
        "lands once the bridge answers the same again": [
          (attachmentsSupported: null, fileUploadsSupported: null),
          (attachmentsSupported: true, fileUploadsSupported: true),
        ],
        "lands while the connection is still coming back": [
          (attachmentsSupported: null, fileUploadsSupported: null),
        ],
      };
      for (final MapEntry(key: name, value: steps) in blips.entries) {
        testWidgets("across a connection blip $name", (tester) async {
          await openFilesPick(tester);
          for (final step in steps) {
            await pumpWith(
              tester,
              attachmentsSupported: step.attachmentsSupported,
              fileUploadsSupported: step.fileUploadsSupported,
            );
          }

          await finishPick(tester);

          final staged = reportedAttachments.lastOrNull?.singleOrNull;
          if (staged is! ComposerFileAttachment) fail("expected the picked file to stage, got $staged");
          expect(staged.filename, "notes.dart");
          expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);
          expect(find.text(sizeNotice), findsOneWidget);
          await tester.pump(const Duration(seconds: 6));
          await tester.pumpAndSettle();
        });
      }

      testWidgets("is discarded when uploads come back as unsupported", (tester) async {
        await openFilesPick(tester);
        await pumpWith(tester, attachmentsSupported: null, fileUploadsSupported: null);
        await pumpWith(tester, attachmentsSupported: true, fileUploadsSupported: false);

        await finishPick(tester);

        expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);
        expect(find.byType(PregoFileAttachmentPreview), findsNothing);
        expect(find.text(sizeNotice), findsNothing);
      });
    });

    testWidgets("a pasted image still preparing when the connection drops stages once ready", (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return switch (call.method) {
          "Clipboard.getData" => <String, Object?>{"text": ""},
          "Clipboard.hasStrings" => <String, Object?>{"value": false},
          _ => null,
        };
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      final downscale = _PendingDownscaleBuilder();
      final dispatcher = composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        downscaleBuilder: downscale,
        bridgeIsLocal: false,
      );
      final reportedAttachments = <List<ComposerAttachment>>[];
      Future<void> pumpWith({required bool? attachmentsSupported, required bool? fileUploadsSupported}) => pumpRemote(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: dispatcher,
        clipboard: _FixedImageClipboard(bytes: png),
        droppedPaths: null,
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: fileUploadsSupported,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: null,
      );
      await pumpWith(attachmentsSupported: true, fileUploadsSupported: true);
      await tester.showKeyboard(find.byType(EditableText));
      final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
      Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
      await tester.pump();

      await pumpWith(attachmentsSupported: null, fileUploadsSupported: null);
      downscale.result.complete(const ComposerImageKept());
      await tester.pumpAndSettle();

      expect(reportedAttachments.lastOrNull?.singleOrNull, isA<ComposerImageAttachment>());
      expect(find.byType(PregoImageAttachmentPreview), findsOneWidget);
    });

    group("during a reconnect, after the bridge said it saves uploads", () {
      late StreamController<List<String>> drops;
      late List<List<ComposerAttachment>> reportedAttachments;
      late List<List<ComposerAttachment>> sends;

      Future<void> pumpWith(
        WidgetTester tester, {
        required ComposerAttachKind attachKind,
        required bool? attachmentsSupported,
        required bool? fileUploadsSupported,
      }) => pumpRemote(
        tester: tester,
        attachKind: attachKind,
        dispatcher: remoteDispatcher(filePicker: _CountingComposerFilePicker()),
        clipboard: _NoOpImageClipboard(),
        droppedPaths: drops.stream,
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: fileUploadsSupported,
        onAttachmentsChanged: reportedAttachments.add,
        onSend: ({required draft, required command, required attachments}) => sends.add(attachments),
      );

      /// A desktop composer whose bridge said it saves uploads, then lost the
      /// connection, with a file dropped meanwhile.
      Future<void> dropWhileReconnecting(WidgetTester tester) async {
        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.files,
          attachmentsSupported: true,
          fileUploadsSupported: true,
        );
        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.files,
          attachmentsSupported: null,
          fileUploadsSupported: null,
        );
        drops.add([notesPath]);
        await _settleFileReads(tester);
        await tester.pumpAndSettle();
      }

      setUp(() {
        drops = StreamController<List<String>>();
        reportedAttachments = [];
        sends = [];
      });

      tearDown(() => drops.close());

      testWidgets("the plus still offers Photos and Files", (tester) async {
        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.photosAndFiles,
          attachmentsSupported: true,
          fileUploadsSupported: true,
        );
        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.photosAndFiles,
          attachmentsSupported: null,
          fileUploadsSupported: null,
        );
        await tester.pumpAndSettle();

        await tester.tap(_tooltip("More actions"));
        await tester.pumpAndSettle();
        await tester.tap(_tooltip("Attach photos or files"));
        await tester.pumpAndSettle();

        expect(find.text("Photos"), findsOneWidget);
        expect(find.text("Files"), findsOneWidget);
      });

      testWidgets("a dropped file stages, and Send waits for the bridge's answer", (tester) async {
        await dropWhileReconnecting(tester);

        final staged = reportedAttachments.lastOrNull?.singleOrNull;
        if (staged is! ComposerFileAttachment) fail("expected the dropped file to stage, got $staged");
        expect(staged.filename, "notes.dart");
        expect(find.textContaining("wasn't added"), findsNothing);

        await tester.tap(find.byIcon(TablerRegular.arrow_up), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(sends, isEmpty, reason: "the bridge hasn't answered yet");

        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.files,
          attachmentsSupported: true,
          fileUploadsSupported: true,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(TablerRegular.arrow_up));
        await tester.pumpAndSettle();
        expect(sends, [
          [staged],
        ]);
      });

      testWidgets("a dropped file is cleared once the bridge answers that it no longer saves uploads", (tester) async {
        await dropWhileReconnecting(tester);
        expect(find.byType(PregoFileAttachmentPreview), findsOneWidget);

        await pumpWith(
          tester,
          attachKind: ComposerAttachKind.files,
          attachmentsSupported: true,
          fileUploadsSupported: false,
        );
        await tester.pumpAndSettle();

        expect(reportedAttachments.last, isEmpty);
        expect(find.byType(PregoFileAttachmentPreview), findsNothing);
        expect(sends, isEmpty);
      });
    });
  });

  testWidgets("a drop that follows another is routed against the budget the first one left", (tester) async {
    final drops = StreamController<List<String>>();
    addTearDown(drops.close);
    final root = Directory.systemTemp.createTempSync("composer_drop_budget_test");
    addTearDown(() => root.deleteSync(recursive: true));
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    final firstPath = (File("${root.path}/first.png")..writeAsBytesSync(png)).path;
    final secondPath = (File("${root.path}/second.png")..writeAsBytesSync(png)).path;
    final reportedAttachments = <List<ComposerAttachment>>[];
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.files,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        // Each image takes 60% of the budget, so only one fits.
        downscaleBuilder: _FixedDownscaleBuilder(bytes: Uint8List(maxComposerPromptAttachmentBytes * 3 ~/ 5)),
        bridgeIsLocal: true,
      ),
      clipboard: _NoOpImageClipboard(),
      fileClipboard: null,
      droppedPaths: drops.stream,
      voiceCubit: null,
      attachmentsSupported: true,
      fileUploadsSupported: false,
      onAttachmentsChanged: reportedAttachments.add,
      onSend: null,
    );

    drops
      ..add([firstPath])
      ..add([secondPath]);
    await _settleFileReads(tester);

    expect([for (final attachment in reportedAttachments.last) attachment.filename], ["first.jpg"]);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, "see attached $secondPath ");
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets("drops pause while recording and resume once it settles", (tester) async {
    final drops = StreamController<List<String>>();
    addTearDown(drops.close);
    final voiceStates = StreamController<VoiceInputState>();
    addTearDown(voiceStates.close);
    final voiceCubit = _MockVoiceInputCubit();
    whenListen(voiceCubit, voiceStates.stream, initialState: const VoiceInputState.idle());
    when(() => voiceCubit.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
    addTearDown(voiceCubit.close);
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.files,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        downscaleBuilder: const ComposerImageDownscaleBuilder(),
        bridgeIsLocal: true,
      ),
      clipboard: _NoOpImageClipboard(),
      fileClipboard: null,
      droppedPaths: drops.stream,
      voiceCubit: voiceCubit,
      attachmentsSupported: true,
      fileUploadsSupported: false,
      onAttachmentsChanged: (_) {},
      onSend: null,
    );
    expect(drops.isPaused, isFalse);

    voiceStates.add(const VoiceInputState.recording());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(drops.isPaused, isTrue);

    voiceStates.add(const VoiceInputState.idle());
    await tester.pumpAndSettle();
    expect(drops.isPaused, isFalse);
  });

  testWidgets("a Files choice from a menu opened before recording started attaches nothing", (tester) async {
    final voiceStates = StreamController<VoiceInputState>();
    addTearDown(voiceStates.close);
    final voiceCubit = _MockVoiceInputCubit();
    whenListen(voiceCubit, voiceStates.stream, initialState: const VoiceInputState.idle());
    when(() => voiceCubit.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
    addTearDown(voiceCubit.close);
    final picker = _CountingComposerFilePicker();
    final reportedAttachments = <List<ComposerAttachment>>[];
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.photosAndFiles,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: picker,
        downscaleBuilder: const ComposerImageDownscaleBuilder(),
        bridgeIsLocal: false,
      ),
      clipboard: _NoOpImageClipboard(),
      fileClipboard: null,
      droppedPaths: null,
      voiceCubit: voiceCubit,
      attachmentsSupported: true,
      fileUploadsSupported: true,
      onAttachmentsChanged: reportedAttachments.add,
      onSend: null,
    );
    await tester.tap(_tooltip("More actions"));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach photos or files"));
    await tester.pumpAndSettle();
    expect(find.text("Files"), findsOneWidget);

    voiceStates.add(const VoiceInputState.recording());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text("Files"), warnIfMissed: false);
    await tester.pump();

    expect(picker.picks, 0);
    expect(reportedAttachments.expand((attachments) => attachments), isEmpty);
    expect(find.text("Finish recording before adding files"), findsOneWidget);
  });

  testWidgets("two pasted images stage in paste order when the first downscales slower", (tester) async {
    final first = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 1]);
    final second = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 2]);
    final downscale = _QueuedDownscaleBuilder();
    final reportedAttachments = <List<ComposerAttachment>>[];
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.files,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        downscaleBuilder: downscale,
        bridgeIsLocal: false,
      ),
      clipboard: _QueuedImageClipboard(images: [first, second]),
      fileClipboard: null,
      droppedPaths: null,
      voiceCubit: null,
      attachmentsSupported: true,
      fileUploadsSupported: false,
      onAttachmentsChanged: reportedAttachments.add,
      onSend: null,
    );

    await tester.showKeyboard(find.byType(EditableText));
    final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pump();
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pump();
    expect(downscale.results, hasLength(2));

    downscale.results[1].complete(const ComposerImageKept());
    await tester.pump();
    expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);

    downscale.results[0].complete(const ComposerImageKept());
    await tester.pumpAndSettle();
    expect([for (final attachment in reportedAttachments.last) _bytesOf(attachment)], [first, second]);
  });

  testWidgets("a text-only paste between two images does not let the later image jump the queue", (tester) async {
    final first = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 1]);
    final third = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 3]);
    final downscale = _QueuedDownscaleBuilder();
    final reportedAttachments = <List<ComposerAttachment>>[];
    await _pumpAttachComposer(
      tester: tester,
      attachKind: ComposerAttachKind.files,
      dispatcher: composerAttachmentDispatcherForTest(
        filePicker: const NoOpComposerFilePicker(),
        downscaleBuilder: downscale,
        bridgeIsLocal: false,
      ),
      clipboard: _QueuedImageClipboard(images: [first, null, third]),
      fileClipboard: null,
      droppedPaths: null,
      voiceCubit: null,
      attachmentsSupported: true,
      fileUploadsSupported: false,
      onAttachmentsChanged: reportedAttachments.add,
      onSend: null,
    );

    await tester.showKeyboard(find.byType(EditableText));
    final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
    for (var paste = 0; paste < 3; paste++) {
      Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
      await tester.pump();
    }
    expect(downscale.results, hasLength(2));

    downscale.results[1].complete(const ComposerImageKept());
    await tester.pump();
    expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);

    downscale.results[0].complete(const ComposerImageKept());
    await tester.pumpAndSettle();
    expect([for (final attachment in reportedAttachments.last) _bytesOf(attachment)], [first, third]);
  });

  group("a paste", () {
    // On macOS a Finder copy also carries the file's icon as an image and its
    // name as text.
    final icon = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 9]);
    late Directory root;
    late String imagePath;
    late String notesPath;

    setUp(() {
      root = Directory.systemTemp.createTempSync("composer_paste_files_test");
      final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
      imagePath = (File("${root.path}/shot.png")..writeAsBytesSync(png)).path;
      notesPath = (File("${root.path}/notes.dart")..writeAsStringSync("void main() {}")).path;
    });

    tearDown(() => root.deleteSync(recursive: true));

    Future<String> pasteInto({
      required WidgetTester tester,
      required FileClipboard fileClipboard,
      required ImageClipboard imageClipboard,
      required String clipboardText,
      required bool attachmentsSupported,
      required ValueChanged<List<ComposerAttachment>> onAttachmentsChanged,
    }) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return switch (call.method) {
          "Clipboard.getData" => <String, Object?>{"text": clipboardText},
          "Clipboard.hasStrings" => <String, Object?>{"value": true},
          _ => null,
        };
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _pumpAttachComposer(
        tester: tester,
        attachKind: ComposerAttachKind.files,
        dispatcher: composerAttachmentDispatcherForTest(
          filePicker: const NoOpComposerFilePicker(),
          downscaleBuilder: const ComposerImageDownscaleBuilder(),
          bridgeIsLocal: true,
        ),
        clipboard: imageClipboard,
        fileClipboard: fileClipboard,
        droppedPaths: null,
        voiceCubit: null,
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: false,
        onAttachmentsChanged: onAttachmentsChanged,
        onSend: null,
      );
      await tester.showKeyboard(find.byType(EditableText));
      final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
      Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
      await _settleFileReads(tester);
      await tester.pumpAndSettle();
      return tester.widget<TextField>(find.byType(TextField)).controller?.text ?? fail("the field has no controller");
    }

    testWidgets("adds copied files like a drop, ahead of the clipboard's image and text", (tester) async {
      final imageClipboard = _CountingImageClipboard(bytes: icon);
      final reportedAttachments = <List<ComposerAttachment>>[];

      final text = await pasteInto(
        tester: tester,
        fileClipboard: _FixedFileClipboard(paths: [notesPath, imagePath]),
        imageClipboard: imageClipboard,
        clipboardText: "notes.dart\rshot.png",
        attachmentsSupported: true,
        onAttachmentsChanged: reportedAttachments.add,
      );

      expect(text.trim(), "see attached $notesPath");
      expect(reportedAttachments.last.single.filename, "shot.png");
      expect(imageClipboard.reads, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets("adds copied files where the backend takes no images", (tester) async {
      final imageClipboard = _CountingImageClipboard(bytes: icon);
      final reportedAttachments = <List<ComposerAttachment>>[];

      final text = await pasteInto(
        tester: tester,
        fileClipboard: _FixedFileClipboard(paths: [notesPath, imagePath]),
        imageClipboard: imageClipboard,
        clipboardText: "notes.dart\rshot.png",
        attachmentsSupported: false,
        onAttachmentsChanged: reportedAttachments.add,
      );

      expect(text.trim(), "see attached $notesPath $imagePath");
      expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);
      expect(imageClipboard.reads, 0);
    });

    testWidgets("falls back to the clipboard's image when a copied path is gone", (tester) async {
      final imageClipboard = _CountingImageClipboard(bytes: icon);
      final reportedAttachments = <List<ComposerAttachment>>[];

      final text = await pasteInto(
        tester: tester,
        fileClipboard: _FixedFileClipboard(paths: [notesPath, "${root.path}/gone.pdf"]),
        imageClipboard: imageClipboard,
        clipboardText: "notes.dart\rgone.pdf",
        attachmentsSupported: true,
        onAttachmentsChanged: reportedAttachments.add,
      );

      expect(text, "see attached");
      expect(_bytesOf(reportedAttachments.last.single), icon);
      expect(imageClipboard.reads, 1);
    });

    testWidgets("falls back to the clipboard's text when it holds no files and no image", (tester) async {
      final imageClipboard = _CountingImageClipboard(bytes: null);

      final text = await pasteInto(
        tester: tester,
        fileClipboard: const _FixedFileClipboard(paths: []),
        imageClipboard: imageClipboard,
        clipboardText: "https://example.com/",
        attachmentsSupported: true,
        onAttachmentsChanged: (_) {},
      );

      expect(text, contains("https://example.com/"));
      expect(imageClipboard.reads, 1);
    });

    group("while an earlier pasted image is still preparing", () {
      late _QueuedDownscaleBuilder downscale;
      late _QueuedFileClipboard fileClipboard;
      late TextEditingController controller;
      late BuildContext actionContext;

      Future<void> pumpBehindSlowImage({required WidgetTester tester}) async {
        downscale = _QueuedDownscaleBuilder();
        // The first paste holds only the image; the second holds copied files.
        fileClipboard = _QueuedFileClipboard(
          copies: [
            const [],
            [notesPath],
          ],
        );
        await _pumpAttachComposer(
          tester: tester,
          attachKind: ComposerAttachKind.files,
          dispatcher: composerAttachmentDispatcherForTest(
            filePicker: const NoOpComposerFilePicker(),
            downscaleBuilder: downscale,
            bridgeIsLocal: true,
          ),
          clipboard: _QueuedImageClipboard(images: [icon]),
          fileClipboard: fileClipboard,
          droppedPaths: null,
          voiceCubit: null,
          attachmentsSupported: true,
          fileUploadsSupported: false,
          onAttachmentsChanged: (_) {},
          onSend: null,
        );
        await tester.showKeyboard(find.byType(EditableText));
        actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
        controller = tester.widget<TextField>(find.byType(TextField)).controller ?? fail("the field has no controller");
        Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
        await tester.pump();
        expect(downscale.results, hasLength(1));
      }

      testWidgets("reads the copied files as paste is pressed", (tester) async {
        await pumpBehindSlowImage(tester: tester);

        Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
        await tester.pump();
        expect(fileClipboard.reads, 2);

        downscale.results.single.complete(const ComposerImageKept());
        await _settleFileReads(tester);
        await tester.pumpAndSettle();
        expect(controller.text.trim(), "see attached $notesPath");
      });

      testWidgets("types the copied paths over the selection from when paste was pressed", (tester) async {
        await pumpBehindSlowImage(tester: tester);

        controller.selection = const TextSelection.collapsed(offset: 0);
        Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
        await tester.pump();
        controller.selection = TextSelection.collapsed(offset: controller.text.length);

        downscale.results.single.complete(const ComposerImageKept());
        await _settleFileReads(tester);
        await tester.pumpAndSettle();
        expect(controller.text, "$notesPath see attached");
      });
    });
  });

  testWidgets("staged previews scroll, remove the selected image, and send original remaining bytes", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: false,
    );
    final clipboard = _NoOpImageClipboard();
    final images = [
      for (var i = 0; i < 8; i++)
        ComposerImageAttachment(
          mime: "image/png",
          bytes: base64Decode(
            "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAAAAAA6fptVAAAACklEQVR4nGNgAAAAAgABSK+kcQAAAABJRU5ErkJggg==",
          ),
          filename: "Photo $i.png",
        ),
    ];
    List<ComposerAttachment>? sent;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => clipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: PromptInput(
                  initialSelection: null,
                  onBusyChanged: null,
                  onSelectionChanged: null,
                  isBusy: false,
                  hasMessages: false,
                  canSend: true,
                  lockedNote: null,
                  submitAction: null,
                  onSend: ({required draft, required command, required attachments}) => sent = attachments,
                  onVoiceTranscriptionFinished: null,
                  onDraftChanged: (_) {},
                  onDraftCleared: () {},
                  onAbort: () {},
                  surfaceStyleController: surfaceStyle,
                  sideQuestion: null,
                  composerHeader: null,
                  composerTrailing: null,
                  availableCommands: const [],
                  stagedCommand: null,
                  onCommandSelected: (_) {},
                  onCommandCleared: () {},
                  attachmentsSupported: true,
                  fileUploadsSupported: false,
                  draftIdentity: "preview-session",
                  restorationKey: null,
                  initialDraft: ComposerDraft.typed(text: ""),
                  initialAttachments: images,
                  onAttachmentsChanged: null,
                  autofocus: false,
                  onInitialAttachmentsConsumed: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strip = find.byType(PregoImageAttachmentStrip);
    expect(tester.getSize(strip).height, 52);
    expect(find.byType(PregoImageAttachmentPreview), findsNWidgets(8));
    final firstImage = tester.widget<Image>(find.descendant(of: strip, matching: find.byType(Image)).first);
    expect(firstImage.fit, BoxFit.cover);
    expect((firstImage.image as ResizeImage).width, 156);
    // Like the new session page, no session scope: a staged image still opens.
    await tester.tap(find.byKey(ObjectKey(images.first)));
    await tester.pumpAndSettle();
    expect(find.byType(ImageAttachmentViewer), findsOneWidget);
    await tester.tap(find.byTooltip("Close image"));
    await tester.pumpAndSettle();
    expect(find.byType(ImageAttachmentViewer), findsNothing);
    expect(find.byType(PregoImageAttachmentPreview), findsNWidgets(8));
    await tester.drag(strip, const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byKey(ObjectKey(images.last)), matching: find.byIcon(TablerRegular.x)));
    await tester.pumpAndSettle();
    expect(find.byKey(ObjectKey(images.last)), findsNothing);
    expect(find.byType(PregoImageAttachmentPreview), findsNWidgets(7));
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pumpAndSettle();
    final sentImages = sent;
    expect(sentImages, orderedEquals(images.take(7)));
    if (sentImages == null) fail("No images were sent.");
    for (var i = 0; i < sentImages.length; i++) {
      expect(identical(_bytesOf(sentImages[i]), _bytesOf(images[i])), isTrue);
    }
    expect(strip, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("restored attachments over the aggregate budget stage only what fits and show the notice", (
    tester,
  ) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: false,
    );
    final clipboard = _NoOpImageClipboard();
    // Each fits alone; the three together exceed the 50 MB aggregate budget.
    final images = [
      for (var i = 0; i < 3; i++)
        ComposerImageAttachment(
          mime: "image/png",
          bytes: Uint8List(maxComposerPromptAttachmentBytes * 2 ~/ 5),
          filename: "Photo $i.png",
        ),
    ];
    var consumed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => clipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: PromptInput(
                  initialSelection: null,
                  onBusyChanged: null,
                  onSelectionChanged: null,
                  isBusy: false,
                  hasMessages: false,
                  canSend: true,
                  lockedNote: null,
                  submitAction: null,
                  onSend: ({required draft, required command, required attachments}) {},
                  onVoiceTranscriptionFinished: null,
                  onDraftChanged: (_) {},
                  onDraftCleared: () {},
                  onAbort: () {},
                  surfaceStyleController: surfaceStyle,
                  sideQuestion: null,
                  composerHeader: null,
                  composerTrailing: null,
                  availableCommands: const [],
                  stagedCommand: null,
                  onCommandSelected: (_) {},
                  onCommandCleared: () {},
                  attachmentsSupported: true,
                  fileUploadsSupported: false,
                  draftIdentity: "restored-session",
                  restorationKey: null,
                  initialDraft: ComposerDraft.typed(text: "Restored"),
                  initialAttachments: images,
                  onAttachmentsChanged: null,
                  autofocus: false,
                  onInitialAttachmentsConsumed: () => consumed = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PregoImageAttachmentPreview), findsNWidgets(2));
    expect(find.byKey(ObjectKey(images.last)), findsNothing);
    expect(find.text("Attachments are limited to 50 MB per message."), findsOneWidget);
    expect(consumed, isTrue);

    // The size notice stays up past the usual three seconds, then leaves.
    await tester.pump(const Duration(milliseconds: 3500));
    expect(find.text("Attachments are limited to 50 MB per message."), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(find.text("Attachments are limited to 50 MB per message."), findsNothing);
  });

  testWidgets("only the staged chip materializes; clear, voice, and retry preserve the draft", (tester) async {
    final command = ValueNotifier<CommandInfo?>(null);
    final voiceStates = StreamController<VoiceInputState>();
    final voiceCubit = _MockVoiceInputCubit();
    whenListen(voiceCubit, voiceStates.stream, initialState: const VoiceInputState.idle());
    when(() => voiceCubit.amplitudeStream).thenAnswer((_) => const Stream<double>.empty());
    addTearDown(command.dispose);
    addTearDown(voiceStates.close);
    addTearDown(voiceCubit.close);
    await _pumpCommandComposer(
      tester: tester,
      command: command,
      voiceCubit: voiceCubit,
      disableAnimations: false,
      textScale: 1,
      trailing: const Text("Sub-agents"),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GlassMaterializeTransition), findsNothing);
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), "Keep this draft");

    command.value = _stagedCommand;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final transition = tester.widget<GlassMaterializeTransition>(find.byType(GlassMaterializeTransition));
    expect(transition.animation.value, inExclusiveRange(0, 1));
    expect(transition.child.key, const ValueKey("staged-command"));
    expect(
      find.ancestor(of: find.text("Picker header"), matching: find.byType(GlassMaterializeTransition)),
      findsNothing,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus, isTrue);
    // The trailing slot stays while the chip stands in for the header.
    expect(find.text("Picker header"), findsNothing);
    expect(find.text("Sub-agents"), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.x));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(command.value, isNull);
    expect(find.byType(GlassMaterializeTransition), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(GlassMaterializeTransition), findsNothing);
    expect(find.text("Picker header"), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, "Keep this draft");
    // The chip belongs to the editor's tap region: clearing it keeps the
    // keyboard up.
    expect(
      (tester.widget<TextField>(find.byType(TextField)).focusNode ?? fail("The field has no focus node.")).hasFocus,
      isTrue,
    );

    command.value = _stagedCommand;
    await tester.pumpAndSettle();
    voiceStates.add(const VoiceInputState.recording());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byKey(const ValueKey("release-hint")), findsOneWidget);
    expect(find.text("Sub-agents"), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byKey(const ValueKey("release-hint")),
        matching: find.byType(GlassMaterializeTransition),
      ),
      findsNothing,
    );
    // The recording waveform keeps ticking; advance past the slot transition.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(GlassMaterializeTransition), findsNothing);

    voiceStates.add(VoiceInputState.retryPending(error: VoiceTranscriptionError.networkError(innerError: null)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("saved-recording-actions")), findsOneWidget);
    expect(find.text("Sub-agents"), findsOneWidget);
    expect(find.byType(GlassMaterializeTransition), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, "Keep this draft");
  }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}));

  for (final (name, features, fadeMs) in const [
    ("iOS Reduce Motion", FakeAccessibilityFeatures(reduceMotion: true), 220),
    ("Android Remove animations", FakeAccessibilityFeatures(disableAnimations: true), 11),
  ]) {
    testWidgets("$name keeps the staged chip's fade, without its scale or the slot's easing", (tester) async {
      final command = ValueNotifier<CommandInfo?>(null);
      addTearDown(command.dispose);
      tester.platformDispatcher.accessibilityFeaturesTestValue = features;
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _pumpCommandComposer(
        tester: tester,
        command: command,
        voiceCubit: null,
        disableAnimations: features.disableAnimations,
        textScale: 1,
        trailing: const Text("Sub-agents"),
      );
      await tester.pumpAndSettle();
      final transition = find.byType(GlassMaterializeTransition);
      void expectPlainFade({required int ms}) {
        final progress = (ms / fadeMs).clamp(0.0, 1.0);
        expect(tester.widget<GlassMaterializeTransition>(transition).animation.value, closeTo(progress, 0.01));
        final scale = find.descendant(of: transition, matching: find.byType(Transform)).first;
        expect(tester.widget<Transform>(scale).transform, Matrix4.identity(), reason: "Scaled at $ms ms");
      }

      command.value = _stagedCommand;
      await tester.pump();
      expect(
        find.ancestor(of: find.byType(AnimatedSwitcher).first, matching: find.byType(AnimatedSize)),
        findsNothing,
        reason: "The slot takes its new height at once.",
      );
      expect(find.text("Picker header"), findsOneWidget, reason: "It leaves on a fade rather than at once.");
      for (var ms = 16; ms <= fadeMs; ms += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        expectPlainFade(ms: ms);
      }
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use, the composer chip is still a GlassChip
      expect(find.byType(GlassChip), findsOneWidget);
      expect(find.text("Picker header"), findsNothing);

      await tester.tap(find.byIcon(TablerRegular.x));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      if (fadeMs > 16) {
        expect(tester.widget<GlassMaterializeTransition>(transition).animation.value, closeTo(1 - 16 / fadeMs, 0.01));
      }
      await tester.pumpAndSettle();
      // ignore: deprecated_member_use, the composer chip is still a GlassChip
      expect(find.byType(GlassChip), findsNothing);
      expect(find.text("Picker header"), findsOneWidget);
    });
  }

  testWidgets("turning on Remove animations mid-draft keeps the input and its focus", (tester) async {
    final command = ValueNotifier<CommandInfo?>(null);
    addTearDown(command.dispose);
    await _pumpCommandComposer(
      tester: tester,
      command: command,
      voiceCubit: null,
      disableAnimations: false,
      textScale: 1,
      trailing: const Text("Sub-agents"),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final editor = tester.state(find.byType(EditableText));

    await _pumpCommandComposer(
      tester: tester,
      command: command,
      voiceCubit: null,
      disableAnimations: true,
      textScale: 1,
      trailing: const Text("Sub-agents"),
    );
    await tester.pump();

    expect(tester.state(find.byType(EditableText)), same(editor));
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus, isTrue);
  });

  testWidgets("unsupported voice forces a text-first composer without a VoiceInputCubit", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final attachmentDispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: false,
    );
    final imageClipboard = _NoOpImageClipboard();

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          // Even an inconsistent persisted preference must not expose a dead
          // voice entry when the product has no capture implementation.
          inputMode: ChatInputMode.voiceFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => attachmentDispatcher,
          imageClipboard: () => imageClipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: PromptInput(
              initialSelection: null,
              onBusyChanged: null,
              onSelectionChanged: null,
              isBusy: false,
              hasMessages: false,
              canSend: true,
              lockedNote: null,
              submitAction: null,
              onSend: ({required draft, required command, required attachments}) {},
              onVoiceTranscriptionFinished: null,
              onDraftChanged: (_) {},
              onDraftCleared: () {},
              onAbort: () {},
              surfaceStyleController: surfaceStyle,
              sideQuestion: null,
              composerHeader: null,
              composerTrailing: null,
              availableCommands: const [],
              stagedCommand: null,
              onCommandSelected: (_) {},
              onCommandCleared: () {},
              attachmentsSupported: true,
              fileUploadsSupported: false,
              draftIdentity: "desktop-session",
              restorationKey: null,
              initialDraft: ComposerDraft.typed(text: ""),
              initialAttachments: const [],
              onAttachmentsChanged: null,
              autofocus: false,
              onInitialAttachmentsConsumed: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Ask anything..."), findsOneWidget);
    expect(find.byIcon(TablerRegular.microphone), findsNothing);

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    expect(_tooltip("Attach image"), findsOneWidget);
    expect(_tooltip("More actions"), findsNothing);
  });

  testWidgets("defers surface-style synchronization while dependencies rebuild", (tester) async {
    final inputMode = ValueNotifier(ChatInputMode.textFirst);
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.emphasized);
    final attachmentDispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: false,
    );
    final imageClipboard = _NoOpImageClipboard();
    final voiceCubit = _MockVoiceInputCubit();
    whenListen(
      voiceCubit,
      const Stream<VoiceInputState>.empty(),
      initialState: const VoiceInputState.idle(),
    );
    addTearDown(inputMode.dispose);
    addTearDown(surfaceStyle.dispose);
    addTearDown(voiceCubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<VoiceInputCubit>.value(
          value: voiceCubit,
          child: ValueListenableBuilder<ChatInputMode>(
            valueListenable: inputMode,
            builder: (context, mode, _) => ComposerPresentationScope(
              voiceSupport: ComposerVoiceSupport.supported,
              inputMode: mode,
              isKeyboardVisible: false,
              sendKeyPolicy: ComposerSendKeyPolicy.modifierEnterSends,
              presentation: ComposerPresentation.touch,
              attachmentDispatcher: () => attachmentDispatcher,
              imageClipboard: () => imageClipboard,
              fileClipboard: null,
              droppedPaths: null,
              attachKind: ComposerAttachKind.photosAndFiles,
              child: Scaffold(
                body: Column(
                  children: [
                    ValueListenableBuilder<PregoComposerSurfaceStyle>(
                      valueListenable: surfaceStyle,
                      builder: (context, style, _) => Text(style.name),
                    ),
                    PromptInput(
                      initialSelection: null,
                      onBusyChanged: null,
                      onSelectionChanged: null,
                      isBusy: false,
                      hasMessages: false,
                      canSend: true,
                      lockedNote: null,
                      submitAction: null,
                      onSend: ({required draft, required command, required attachments}) {},
                      onVoiceTranscriptionFinished: null,
                      onDraftChanged: (_) {},
                      onDraftCleared: () {},
                      onAbort: () {},
                      surfaceStyleController: surfaceStyle,
                      sideQuestion: null,
                      composerHeader: null,
                      composerTrailing: null,
                      availableCommands: const [],
                      stagedCommand: null,
                      onCommandSelected: (_) {},
                      onCommandCleared: () {},
                      attachmentsSupported: true,
                      fileUploadsSupported: false,
                      draftIdentity: "mobile-session",
                      restorationKey: null,
                      initialDraft: ComposerDraft.typed(text: ""),
                      initialAttachments: const [],
                      onAttachmentsChanged: null,
                      autofocus: false,
                      onInitialAttachmentsConsumed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    inputMode.value = ChatInputMode.voiceFirst;
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(surfaceStyle.value, PregoComposerSurfaceStyle.subtle);
  });
  testWidgets("a pasted image still being prepared does not land in the composer that replaced it", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final draftIdentity = ValueNotifier("first-session");
    addTearDown(draftIdentity.dispose);
    final downscale = _PendingDownscaleBuilder();
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: downscale,
      bridgeIsLocal: false,
    );
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    final clipboard = _FixedImageClipboard(bytes: png);
    final reportedAttachments = <List<ComposerAttachment>>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => clipboard,
          fileClipboard: null,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: draftIdentity,
              builder: (context, identity, _) => PromptInput(
                initialSelection: null,
                onBusyChanged: null,
                onSelectionChanged: null,
                isBusy: false,
                hasMessages: false,
                canSend: true,
                lockedNote: null,
                submitAction: null,
                onSend: ({required draft, required command, required attachments}) {},
                onVoiceTranscriptionFinished: null,
                onDraftChanged: (_) {},
                onDraftCleared: () {},
                onAbort: () {},
                surfaceStyleController: surfaceStyle,
                sideQuestion: null,
                composerHeader: null,
                composerTrailing: null,
                availableCommands: const [],
                stagedCommand: null,
                onCommandSelected: (_) {},
                onCommandCleared: () {},
                attachmentsSupported: true,
                fileUploadsSupported: false,
                draftIdentity: identity,
                restorationKey: null,
                initialDraft: ComposerDraft.typed(text: "see attached"),
                initialAttachments: const [],
                onAttachmentsChanged: reportedAttachments.add,
                autofocus: false,
                onInitialAttachmentsConsumed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.showKeyboard(find.byType(EditableText));
    final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pump();

    draftIdentity.value = "second-session";
    await tester.pump();
    downscale.result.complete(const ComposerImageKept());
    await tester.pumpAndSettle();

    expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);
    expect(find.bySemanticsLabel("Attached image"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a failed copied-file read does not paste into the composer that replaced it", (tester) async {
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    final draftIdentity = ValueNotifier("first-session");
    addTearDown(draftIdentity.dispose);
    final dispatcher = composerAttachmentDispatcherForTest(
      filePicker: const NoOpComposerFilePicker(),
      downscaleBuilder: const ComposerImageDownscaleBuilder(),
      bridgeIsLocal: true,
    );
    final png = Uint8List.fromList(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0]);
    final imageClipboard = _CountingImageClipboard(bytes: png);
    final fileClipboard = _PendingFailingFileClipboard();
    final reportedAttachments = <List<ComposerAttachment>>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ComposerPresentationScope(
          voiceSupport: ComposerVoiceSupport.unsupported,
          inputMode: ChatInputMode.textFirst,
          isKeyboardVisible: false,
          sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
          presentation: ComposerPresentation.touch,
          attachmentDispatcher: () => dispatcher,
          imageClipboard: () => imageClipboard,
          fileClipboard: () => fileClipboard,
          droppedPaths: null,
          attachKind: ComposerAttachKind.photosAndFiles,
          child: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: draftIdentity,
              builder: (context, identity, _) => PromptInput(
                initialSelection: null,
                onBusyChanged: null,
                onSelectionChanged: null,
                isBusy: false,
                hasMessages: false,
                canSend: true,
                lockedNote: null,
                submitAction: null,
                onSend: ({required draft, required command, required attachments}) {},
                onVoiceTranscriptionFinished: null,
                onDraftChanged: (_) {},
                onDraftCleared: () {},
                onAbort: () {},
                surfaceStyleController: surfaceStyle,
                sideQuestion: null,
                composerHeader: null,
                composerTrailing: null,
                availableCommands: const [],
                stagedCommand: null,
                onCommandSelected: (_) {},
                onCommandCleared: () {},
                attachmentsSupported: true,
                fileUploadsSupported: false,
                draftIdentity: identity,
                restorationKey: null,
                initialDraft: ComposerDraft.typed(text: "see attached"),
                initialAttachments: const [],
                onAttachmentsChanged: reportedAttachments.add,
                autofocus: false,
                onInitialAttachmentsConsumed: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.showKeyboard(find.byType(EditableText));
    final actionContext = FocusManager.instance.primaryFocus?.context ?? fail("the composer field is not focused");
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pump();

    draftIdentity.value = "second-session";
    await tester.pump();
    fileClipboard.failure.completeError(StateError("pasteboard unavailable"));
    await tester.pumpAndSettle();

    expect(imageClipboard.reads, 0);
    expect(reportedAttachments.where((attachments) => attachments.isNotEmpty), isEmpty);
    expect(find.bySemanticsLabel("Attached image"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group("a saved recording's actions, with the real font", () {
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium", "Bold"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    for (final (width, textScale, beside) in const [
      (320.0, 1.0, true),
      (390.0, 1.0, true),
      (320.0, 2.0, false),
      (390.0, 2.0, false),
    ]) {
      testWidgets("sit ${beside ? "beside" : "under"} the text on a $width px phone at ${textScale}x text", (
        tester,
      ) async {
        tester.view
          ..physicalSize = Size(width, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final command = ValueNotifier<CommandInfo?>(null);
        addTearDown(command.dispose);
        final voiceCubit = _MockVoiceInputCubit();
        whenListen(
          voiceCubit,
          const Stream<VoiceInputState>.empty(),
          initialState: VoiceInputState.retryPending(error: VoiceTranscriptionError.networkError(innerError: null)),
        );
        await _pumpCommandComposer(
          tester: tester,
          command: command,
          voiceCubit: voiceCubit,
          disableAnimations: false,
          textScale: textScale,
          trailing: null,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final text = tester.getRect(find.text("Recording saved"));
        final discard = tester.getRect(find.byKey(const Key("voice_saved_discard")));
        expect(discard.left >= text.right, beside);
        expect(discard.top >= text.bottom, !beside);
        expect(find.byKey(const Key("voice_saved_retry")).hitTestable(), findsOneWidget);
      });
    }
  });
}

const _stagedCommand = CommandInfo(
  name: "review",
  template: null,
  hints: null,
  description: null,
  agent: null,
  model: null,
  provider: null,
  source: CommandSource.command,
  subtask: null,
);

Future<void> _pumpCommandComposer({
  required WidgetTester tester,
  required ValueNotifier<CommandInfo?> command,
  required VoiceInputCubit? voiceCubit,
  required bool disableAnimations,
  required double textScale,
  required Widget? trailing,
}) async {
  final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
  addTearDown(surfaceStyle.dispose);
  final attachmentDispatcher = composerAttachmentDispatcherForTest(
    filePicker: const NoOpComposerFilePicker(),
    downscaleBuilder: const ComposerImageDownscaleBuilder(),
    bridgeIsLocal: false,
  );
  final imageClipboard = _NoOpImageClipboard();
  final composer = ValueListenableBuilder<CommandInfo?>(
    valueListenable: command,
    builder: (context, staged, _) => ComposerPresentationScope(
      voiceSupport: voiceCubit == null ? ComposerVoiceSupport.unsupported : ComposerVoiceSupport.supported,
      inputMode: ChatInputMode.textFirst,
      isKeyboardVisible: false,
      sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
      presentation: ComposerPresentation.touch,
      attachmentDispatcher: () => attachmentDispatcher,
      imageClipboard: () => imageClipboard,
      fileClipboard: null,
      droppedPaths: null,
      attachKind: ComposerAttachKind.photosAndFiles,
      child: Scaffold(
        body: PromptInput(
          initialSelection: null,
          onBusyChanged: null,
          onSelectionChanged: null,
          isBusy: false,
          hasMessages: false,
          canSend: true,
          lockedNote: null,
          submitAction: null,
          onSend: ({required draft, required command, required attachments}) {},
          onVoiceTranscriptionFinished: null,
          onDraftChanged: (_) {},
          onDraftCleared: () {},
          onAbort: () {},
          surfaceStyleController: surfaceStyle,
          sideQuestion: null,
          composerHeader: const Text("Picker header"),
          composerTrailing: trailing,
          availableCommands: const [_stagedCommand],
          stagedCommand: staged,
          onCommandSelected: (_) {},
          onCommandCleared: () => command.value = null,
          attachmentsSupported: false,
          fileUploadsSupported: false,
          draftIdentity: "glass-command-test",
          restorationKey: null,
          initialDraft: ComposerDraft.typed(text: "Initial draft"),
          initialAttachments: const [],
          onAttachmentsChanged: null,
          autofocus: false,
          onInitialAttachmentsConsumed: () {},
        ),
      ),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations, textScaler: TextScaler.linear(textScale)),
        child: voiceCubit == null ? composer : BlocProvider<VoiceInputCubit>.value(value: voiceCubit, child: composer),
      ),
    ),
  );
}

Future<void> _pumpAttachComposer({
  required WidgetTester tester,
  required ComposerAttachKind attachKind,
  required ComposerAttachmentDispatcher dispatcher,
  required ImageClipboard clipboard,
  required FileClipboard? fileClipboard,
  required Stream<List<String>>? droppedPaths,
  required VoiceInputCubit? voiceCubit,
  required bool? attachmentsSupported,
  required bool? fileUploadsSupported,
  required ValueChanged<List<ComposerAttachment>> onAttachmentsChanged,
  required PromptSubmitCallback? onSend,
}) async {
  final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
  addTearDown(surfaceStyle.dispose);
  final composer = ComposerPresentationScope(
    voiceSupport: voiceCubit == null ? ComposerVoiceSupport.unsupported : ComposerVoiceSupport.supported,
    inputMode: ChatInputMode.textFirst,
    isKeyboardVisible: false,
    sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
    presentation: ComposerPresentation.touch,
    attachmentDispatcher: () => dispatcher,
    imageClipboard: () => clipboard,
    fileClipboard: fileClipboard == null ? null : () => fileClipboard,
    droppedPaths: droppedPaths,
    attachKind: attachKind,
    child: Scaffold(
      body: PromptInput(
        initialSelection: null,
        onBusyChanged: null,
        onSelectionChanged: null,
        isBusy: false,
        hasMessages: false,
        canSend: true,
        lockedNote: null,
        submitAction: null,
        onSend: onSend ?? ({required draft, required command, required attachments}) {},
        onVoiceTranscriptionFinished: null,
        onDraftChanged: (_) {},
        onDraftCleared: () {},
        onAbort: () {},
        surfaceStyleController: surfaceStyle,
        sideQuestion: null,
        composerHeader: null,
        composerTrailing: null,
        availableCommands: const [],
        stagedCommand: null,
        onCommandSelected: (_) {},
        onCommandCleared: () {},
        attachmentsSupported: attachmentsSupported,
        fileUploadsSupported: fileUploadsSupported,
        draftIdentity: "attach-session",
        restorationKey: null,
        initialDraft: ComposerDraft.typed(text: "see attached"),
        initialAttachments: const [],
        onAttachmentsChanged: onAttachmentsChanged,
        autofocus: false,
        onInitialAttachmentsConsumed: () {},
      ),
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: voiceCubit == null ? composer : BlocProvider<VoiceInputCubit>.value(value: voiceCubit, child: composer),
    ),
  );
  await tester.pump();
}

/// Real file reads only finish outside the fake clock.
Future<void> _settleFileReads(WidgetTester tester) async {
  for (var tries = 0; tries < 40; tries++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
}

Uint8List? _bytesOf(ComposerAttachment? attachment) => switch (attachment) {
  ComposerImageAttachment(:final bytes) || ComposerFileAttachment(:final bytes) => bytes,
  ComposerHostFileAttachment() || null => null,
};
