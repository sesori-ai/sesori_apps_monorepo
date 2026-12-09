import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../widgets/bridge_update_sheet.dart";
import "new_folder_dialog.dart";
import "project_path_labels.dart";

typedef ProjectOpenedCallback = void Function({
  required BuildContext context,
  required ProjectSummary project,
  required String displayName,
});

/// Shows the Add Project modal: a bottom sheet on touch, a dialog on pointer.
///
/// Presented through [showPregoModalRoute] rather than [showPregoModal]
/// because the browser body carries its own navigation header.
///
/// The modal route sits outside [context]'s providers, so the
/// [ProjectListCubit] and [ConnectionService] the session scope provides are
/// read here and handed over. [onProjectAdded] receives the project once added.
Future<void> showAddProjectDialog({
  required BuildContext context,
  required ProjectOpenedCallback onProjectAdded,
}) {
  // Capture before presenting: inside the route the top inset reads as 0.
  final topInset = MediaQuery.paddingOf(context).top;
  final cubit = context.read<ProjectListCubit>();
  final connectionService = context.read<ConnectionService>();
  return showPregoModalRoute<void>(
    context: context,
    builder: (_) => AddProjectDialog(
      cubit: cubit,
      connectionService: connectionService,
      topInset: topInset,
      onProjectAdded: onProjectAdded,
    ),
  );
}

/// Browses the bridge host's folders and turns one of them into a project.
///
/// The sheet is a single view with two actions over the listing:
/// - **Add `<folder>`** — registers the folder currently being browsed;
/// - **Create new folder** — makes an empty folder here and steps into it, so
///   the user can then add *it*.
@visibleForTesting
class const AddProjectDialog({
  required final ProjectListCubit cubit,
  required final ConnectionService connectionService,

  /// The status-bar inset captured from the presenting context — the modal
  /// route strips it from the sheet's own MediaQuery.
  required final double topInset,
  required final ProjectOpenedCallback onProjectAdded,
  super.key,
}) extends StatefulWidget {
  @override
  State<AddProjectDialog> createState() => _AddProjectDialogState();
}

class _AddProjectDialogState() extends State<AddProjectDialog> {
  /// The folder the bridge started us in. The bridge's default is the host
  /// user's home directory, so this is also the breadcrumb's Home segment.
  String? _startingPath;

  /// The host filesystem root resolved from [_startingPath], listed beside
  /// Home unless it is one of the drives, as a Windows drive root is.
  String? _rootPath;

  /// The host's drives, listed after Home and Root: a Windows host's drive
  /// roots, or the disks and partitions mounted on a macOS or Linux host.
  /// Empty from a bridge that predates drive listing.
  List<String> _driveRoots = const [];

  /// The folder being listed. Empty until the first fetch resolves the start.
  String _currentPath = "";

  List<FilesystemSuggestion> _entries = [];
  bool _loading = false;
  bool _hasError = false;
  bool _permissionDenied = false;

  /// Which action is waiting on the bridge, if any. Both actions write to the
  /// same folder, so one at a time — and the button that is working is the one
  /// that shows it.
  _AddProjectAction? _inFlight;

  @override
  void initState() {
    super.initState();
    _fetchEntries();
  }

  // ---------------------------------------------------------------------------
  // Browsing
  // ---------------------------------------------------------------------------

  Future<void> _fetchEntries() async {
    setState(() {
      _loading = true;
      _hasError = false;
      _permissionDenied = false;
    });

    final requestedPath = _currentPath;
    final outcome = await widget.cubit.fetchFilesystemSuggestions(
      prefix: requestedPath.isEmpty ? null : requestedPath,
    );

    // Stepping in and back out again leaves two listings in flight. Only the
    // one for the folder still being browsed may land: the other would fill the
    // current header with another folder's rows, and tapping one would then
    // navigate somewhere the user is not.
    if (!mounted || requestedPath != _currentPath) return;
    setState(() {
      _loading = false;
      switch (outcome) {
        case FilesystemSuggestionsSuccess(:final suggestions):
          final resolvedPath = suggestions.path;
          // The first fetch has no prefix, so the bridge names the host user's
          // home folder. Keep it as the Home segment for this browsing session.
          if (_currentPath.isEmpty && resolvedPath != null && resolvedPath.isNotEmpty) {
            _currentPath = resolvedPath;
            _startingPath = resolvedPath;
            _rootPath = _resolveRootPath(path: resolvedPath);
            _driveRoots = suggestions.driveRoots;
          }
          _entries = suggestions.data;
          _hasError = false;
          _permissionDenied = false;
        case FilesystemSuggestionsPermissionDenied():
          _entries = [];
          _hasError = true;
          _permissionDenied = true;
        case FilesystemSuggestionsError():
          _entries = [];
          _hasError = true;
          _permissionDenied = false;
      }
    });
  }

  void _navigateInto({required String path}) {
    setState(() => _currentPath = path);
    _fetchEntries();
  }

  String _resolveRootPath({required String path}) {
    var root = path;
    while (true) {
      final parent = widget.cubit.parentHostPath(path: root);
      if (parent == null) return root;
      root = parent;
    }
  }

  /// Every folder from the host root down to the one being browsed. The root
  /// keeps its own path as its label, so it stays reachable; the folders
  /// between it and the starting folder collapse into one Home segment.
  List<_Crumb> _breadcrumb({required AppLocalizations loc}) {
    final chain = <String>[];
    for (String? path = _currentPath; path != null; path = widget.cubit.parentHostPath(path: path)) {
      chain.insert(0, path);
    }
    final startingPath = _startingPath;
    final homeIndex = startingPath == null ? -1 : chain.indexOf(startingPath);
    return [
      for (final (index, path) in chain.indexed)
        if (index == 0)
          (label: path, path: path)
        else if (index == homeIndex)
          (label: loc.folderPickerHome, path: path)
        else if (index > homeIndex)
          (label: hostPathBasename(path: path), path: path),
    ];
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  void _dismissDialog() {
    context.pop();
  }

  Future<void> _onAdd({OpenProjectGitAction gitAction = OpenProjectGitAction.promptIfNeeded}) async {
    if (_currentPath.isEmpty) return;
    setState(() => _inFlight = _AddProjectAction.add);

    final outcome = await widget.cubit.discoverProject(
      path: _currentPath,
      gitAction: gitAction,
    );

    if (!mounted) return;
    setState(() => _inFlight = null);

    final loc = context.loc;
    switch (outcome) {
      case OpenProjectAdded(:final project):
        // Capture the route overlay before the pop so the alert outlives this
        // sheet and remains above the screen underneath it.
        final popupAlertPresenter = PregoPopupAlertPresenter.of(context);
        _dismissDialog();
        popupAlertPresenter.show(
          title: loc.projectDiscovered,
          variant: PregoPopupAlertsNotificationsVariant.success,
        );
        _openAdded(project: project);
      case OpenProjectGitChoiceRequired():
        final choice = await _showGitChoiceDialog();
        if (!mounted || choice == null) return;
        await _onAdd(gitAction: choice);
      case OpenProjectGitSetupIncomplete(:final project):
        await _showGitSetupIncompleteDialog();
        if (!mounted) return;
        _dismissDialog();
        _openAdded(project: project);
      case OpenProjectPermissionDenied():
        _showPopupAlert(
          message: loc.addProjectPermissionDenied,
          variant: PregoPopupAlertsNotificationsVariant.warning,
        );
      case OpenProjectFailed():
        _showPopupAlert(
          message: loc.projectDiscoverFailed,
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
    }
  }

  /// This context is still mounted while the sheet animates out; the
  /// presenter's may not be, as the empty view gives way to the list.
  void _openAdded({required ProjectSummary project}) {
    widget.onProjectAdded(
      context: context,
      project: project,
      displayName: projectDisplayName(loc: context.loc, project: project),
    );
  }

  /// Creates a folder here and steps into it. Only the directory is made —
  /// whether it becomes a project is the user's next decision, taken with the
  /// "Add `<folder>`" button now pointing at it.
  Future<void> _onCreateFolder() async {
    final name = await showNewFolderDialog(context: context);
    if (!mounted || name == null) return;

    setState(() => _inFlight = _AddProjectAction.createFolder);
    final outcome = await widget.cubit.createDirectory(parentPath: _currentPath, name: name);
    if (!mounted) return;
    setState(() => _inFlight = null);

    final loc = context.loc;
    switch (outcome) {
      case CreateDirectorySuccess(:final directory):
        _navigateInto(path: directory.path);
      case CreateDirectoryAlreadyExists():
        _showPopupAlert(
          message: loc.newFolderExists,
          variant: PregoPopupAlertsNotificationsVariant.warning,
        );
      case CreateDirectoryPermissionDenied():
        _showPopupAlert(
          message: loc.addProjectPermissionDenied,
          variant: PregoPopupAlertsNotificationsVariant.warning,
        );
      case CreateDirectoryUnsupported():
        final presenter = PregoPopupAlertPresenter.of(context);
        presenter.show(
          title: loc.newFolderUnsupported,
          variant: PregoPopupAlertsNotificationsVariant.warning,
          content: PregoPopupAlertContent(
            primaryAction: PregoPopupAlertsNotificationsAction(
              label: loc.bridgeUpdateHowTo,
              onPressed: () {
                presenter.dismiss();
                if (mounted) unawaited(showBridgeUpdateSheet(context: context));
              },
            ),
          ),
        );
      case CreateDirectoryError():
        _showPopupAlert(
          message: loc.newFolderFailed,
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
    }
  }

  Future<OpenProjectGitAction?> _showGitChoiceDialog() {
    final loc = context.loc;
    return showPregoModal<OpenProjectGitAction>(
      context: context,
      title: loc.addProjectEnableGitTitle,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.addProjectEnableGitBody,
              style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
            ),
            const SizedBox(height: PregoSpacing.x2l),
            PregoSheetActions(
              secondary: PregoButtonsSolid(
                label: loc.addProjectContinueWithoutGit,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: () => sheetContext.pop(OpenProjectGitAction.openWithoutGit),
              ),
              primary: PregoButtonsSolid(
                label: loc.addProjectEnableGit,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: () => sheetContext.pop(OpenProjectGitAction.initializeGit),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showGitSetupIncompleteDialog() {
    final loc = context.loc;
    return showPregoModal<void>(
      context: context,
      title: loc.addProjectGitSetupIncompleteTitle,
      isDismissible: false,
      builder: (sheetContext) => PopScope(
        canPop: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                loc.addProjectGitSetupIncompleteBody,
                style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
              ),
              const SizedBox(height: PregoSpacing.x2l),
              PregoButtonsSolid(
                label: loc.addProjectGitSetupIncompleteAcknowledge,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.lg,
                fullWidth: true,
                onPressed: () => sheetContext.pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPopupAlert({
    required String message,
    required PregoPopupAlertsNotificationsVariant variant,
  }) {
    PregoPopupAlertPresenter.of(context).show(
      title: message,
      variant: variant,
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    // The listing scrolls inside the body, so the body needs a bounded height.
    // Take the whole sheet: the browser keeps one height while folders of
    // different lengths come and go, instead of the sheet resizing under the
    // user's thumb as they navigate.
    final bodyHeight = MediaQuery.heightOf(context) - widget.topInset - PregoBottomSheet.contentTopInset;
    final startingPath = _startingPath;
    final rootPath = _rootPath;

    return PregoModalSurface(
      anchorsTop: false,
      // Navigation lives in the browser body's breadcrumb.
      title: loc.addProject,
      subtitle: null,
      onBack: null,
      topInset: widget.topInset,
      onClose: _dismissDialog,
      width: PregoModalWidth.browser,
      // Full-bleed body; the banner, rows, and action menu pad themselves.
      // The action menu clears the home indicator itself, so its background
      // reaches the bottom edge instead of stopping above it.
      handleBottomSafeArea: false,
      child: SizedBox(
        height: bodyHeight,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                _FilesystemAccessBanner(connectionService: widget.connectionService),
                if (startingPath != null)
                  _Places(
                    places: [
                      (label: loc.folderPickerHome, path: startingPath),
                      if (rootPath != null && !_driveRoots.contains(rootPath))
                        (label: loc.folderPickerRoot, path: rootPath),
                      for (final drive in _driveRoots) (label: hostPathBasename(path: drive), path: drive),
                    ],
                    currentPath: _currentPath,
                    onNavigate: (path) => _navigateInto(path: path),
                  ),
                if (_currentPath.isNotEmpty)
                  _Breadcrumb(
                    crumbs: _breadcrumb(loc: loc),
                    onNavigate: (path) => _navigateInto(path: path),
                    onNavigateUp: switch (widget.cubit.parentHostPath(path: _currentPath)) {
                      final parentPath? => () => _navigateInto(path: parentPath),
                      null => null,
                    },
                  ),
                Expanded(
                  // The listing runs to the bottom edge and the actions float
                  // over it, so folders scroll behind them and dissolve into
                  // the menu's fade rather than stopping at a hard edge.
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: _buildListing(
                          loc: loc,
                          bottomInset: _ActionMenu.reservedExtent(context: context),
                        ),
                      ),
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: _ActionMenu(
                          addLabel: _currentPath.isEmpty
                              ? loc.addProject
                              : loc.addFolderAsProject(hostPathBasename(path: _currentPath)),
                          onAdd: _inFlight != null || _currentPath.isEmpty ? null : _onAdd,
                          onCreateFolder: _inFlight != null || _currentPath.isEmpty ? null : _onCreateFolder,
                          inFlight: _inFlight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// [bottomInset] is the space the floating action menu covers: scrolling
  /// content pads past it so the last folder clears the buttons, and the states
  /// that centre their content centre in what is left above them.
  Widget _buildListing({required AppLocalizations loc, required double bottomInset}) {
    if (_loading) {
      return ListView(
        padding: EdgeInsetsDirectional.only(bottom: bottomInset),
        children: [_FolderListSkeleton(semanticLabel: loc.addProject)],
      );
    }
    if (_hasError) {
      return Padding(
        padding: EdgeInsetsDirectional.only(bottom: bottomInset),
        child: _BrowseError(
          permissionDenied: _permissionDenied,
          onRetry: _fetchEntries,
        ),
      );
    }
    if (_entries.isEmpty) {
      final prego = context.prego;
      return Padding(
        padding: EdgeInsetsDirectional.fromSTEB(PregoSpacing.x4l, 0, PregoSpacing.x4l, bottomInset),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: PregoSpacing.xs,
            children: [
              Text(
                loc.folderBrowserNoFolders,
                textAlign: TextAlign.center,
                style: prego.textTheme.textMd.medium.copyWith(color: prego.colors.textPrimary),
              ),
              Text(
                loc.folderBrowserNoFoldersDetail,
                textAlign: TextAlign.center,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsetsDirectional.only(bottom: bottomInset),
      itemCount: _entries.length,
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return _FolderTile(
          entry: entry,
          onTap: () => _navigateInto(path: entry.path),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Folder navigation and rows
// ---------------------------------------------------------------------------

/// One place on the breadcrumb: what it reads and the folder it opens.
typedef _Crumb = ({String label, String path});

/// Where the browser is, as a tappable path. The last segment is the folder
/// being browsed, in bold; every one before it opens that folder. A deep path
/// scrolls sideways and starts scrolled to its end, so the current folder
/// always shows.
///
/// An up button ahead of the path opens the parent folder. It stays put while
/// the path scrolls, and is disabled rather than hidden at a root, so the path
/// does not shift.
class const _Breadcrumb({
  required final List<_Crumb> crumbs,
  required final ValueChanged<String> onNavigate,

  /// Null at the host root or a drive root, which have no parent.
  required final VoidCallback? onNavigateUp,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final segmentStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: wrapper
    final touch = PregoInteractionScope.of(context) == PregoInteractionMode.touch;
    // A short segment such as "/" still gets a finger- or pointer-sized target;
    // it only shows while hovered or pressed.
    final minTarget = touch ? _touchTarget : _pointerTarget;

    final upButton = PregoButtonsSolid.iconOnly(
      leadingIcon: TablerRegular.arrow_up,
      // The wrapper below speaks for the padded touch area too.
      semanticLabel: null,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      // md is 40 tall, with the touch target padded out below; sm is 36,
      // over the pointer one.
      size: touch ? PregoButtonsSolidSize.md : PregoButtonsSolidSize.sm,
      onPressed: onNavigateUp,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: PregoSpacing.xl, bottom: PregoSpacing.md),
      child: Row(
        children: [
          // Wrapping the padded touch area makes the one semantics node as
          // large as the tap target.
          PregoButtonSemantics(
            label: context.loc.folderBrowserParentFolder,
            enabled: onNavigateUp != null,
            showsTooltip: false,
            child: touch
                // A tap just outside the drawn button still opens the parent.
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: onNavigateUp,
                    child: SizedBox.square(
                      dimension: _touchTarget,
                      child: Center(child: upButton),
                    ),
                  )
                : upButton,
          ),
          // Start-aligned while it fits; once it overflows, the scroll view
          // fills the rest of the row and the reverse scroll keeps the current
          // folder in view.
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              padding: const EdgeInsetsDirectional.only(start: PregoSpacing.sm, end: PregoSpacing.lg),
              child: Row(
                children: [
                  for (final (index, crumb) in crumbs.indexed) ...[
                    if (index > 0)
                      ExcludeSemantics(
                        child: Icon(
                          TablerLight.chevron_right,
                          size: _breadcrumbChevronSize,
                          color: prego.colors.textTertiary,
                        ),
                      ),
                    if (index == crumbs.length - 1)
                      Padding(
                        padding: const EdgeInsets.all(PregoSpacing.xs),
                        child: Text(
                          crumb.label,
                          style: prego.textTheme.textSm.bold.copyWith(color: prego.colors.textPrimary),
                        ),
                      )
                    else
                      Semantics(
                        button: true,
                        child: SelectionContainer.disabled(
                          child: InkWell(
                            mouseCursor: WidgetStateMouseCursor.clickable,
                            borderRadius: BorderRadius.circular(PregoRadius.sm),
                            onTap: () => onNavigate(crumb.path),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: minTarget, minHeight: minTarget),
                              child: Center(
                                widthFactor: 1,
                                heightFactor: 1,
                                child: Padding(
                                  padding: const EdgeInsets.all(PregoSpacing.xs),
                                  child: Text(crumb.label, style: segmentStyle),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A place the browser can jump to: what its button reads and the folder it opens.
typedef _Place = ({String label, String path});

/// Home, Root, and the host's drives as a row of buttons above the
/// breadcrumb, Root giving way to the drives on Windows: the breadcrumb only
/// reaches the drive being browsed, so another drive is opened from here. The
/// place already being browsed is disabled.
class const _Places({
  required final List<_Place> places,
  required final String currentPath,
  required final ValueChanged<String> onNavigate,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    PregoButtonsSolid button({required String label, required VoidCallback? onPressed}) => PregoButtonsSolid(
      label: label,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      size: PregoButtonsSolidSize.sm,
      onPressed: onPressed,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.md),
      child: Stack(
        children: [
          // An unseen button gives the row its buttons' height at any text
          // size and in either interaction mode; the scroll view fills it.
          ExcludeFocus(
            child: Visibility(
              visible: false,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                heightFactor: 1,
                child: button(label: "", onPressed: null),
              ),
            ),
          ),
          // Keeps the overscroll stretch when the row lays out again
          // mid-scroll, as a button does when it slides under a resting
          // trackpad cursor.
          Positioned.fill(
            child: PregoSingleChildScrollView(
              controller: null,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl),
              child: Row(
                spacing: PregoSpacing.md,
                children: [
                  for (final place in places)
                    button(
                      label: place.label,
                      onPressed: place.path == currentPath ? null : () => onNavigate(place.path),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One folder in the browser: its name, a tag when it already holds a git
/// repository, and a chevron into it.
class const _FolderTile({
  required final FilesystemSuggestion entry,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: SelectionContainer.disabled(
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: prego.colors.borderTertiary)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PregoSpacing.xl,
                  vertical: PregoSpacing.lg,
                ),
                child: Row(
                  children: [
                    // The name block claims the row and lays its parts out from
                    // the start, leaving the slack between the tag and the
                    // chevron rather than after the chevron.
                    Expanded(
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              TablerSolid.folder,
                              size: _folderIconSize,
                              color: prego.colors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: PregoSpacing.sm),
                          // Yields to the tag, so a long folder name ellipsizes
                          // instead of pushing the tag off the row.
                          Flexible(
                            child: Text(
                              entry.name,
                              style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (entry.isGitRepo) ...[
                            const SizedBox(width: PregoSpacing.lg),
                            // The bridge reports only that a repository is
                            // present, so the label stays "Git" even though the
                            // glyph is GitHub's.
                            PregoTag(icon: TablerSolid.brand_github, label: loc.gitRepoBadge),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: PregoSpacing.md),
                    ExcludeSemantics(
                      child: Icon(
                        TablerLight.chevron_right,
                        size: _chevronSize,
                        color: prego.colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The listing's loading state: the row geometry with the names replaced by
/// bars, so nothing jumps when the folders land.
class const _FolderListSkeleton({required final String semanticLabel}) extends StatelessWidget {
  /// Name-bar widths cycled across rows so the placeholder does not read as a
  /// stripe pattern.
  static const List<double> _nameWidths = [96, 140, 112, 168, 88, 124];

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return PregoShimmer(
      semanticLabel: semanticLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final width in _nameWidths)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PregoSpacing.xl,
                vertical: PregoSpacing.lg,
              ),
              child: Row(
                children: [
                  // The chrome the row would show anyway is drawn, not faked:
                  // only the name is still loading.
                  Icon(TablerSolid.folder, size: _folderIconSize, color: prego.colors.textDisabled),
                  const SizedBox(width: PregoSpacing.sm),
                  SizedBox(
                    height: _nameLineHeight,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: PregoSkeletonBar(height: 20, width: width),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The listing's failure state — the folder could not be read, either because
/// the host denied access or because the bridge could not list it.
class const _BrowseError({required final bool permissionDenied, required final VoidCallback onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.x4l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: PregoSpacing.lg,
          children: [
            Icon(
              permissionDenied ? TablerRegular.lock : TablerRegular.alert_circle,
              size: _errorIconSize,
              color: prego.colors.fgErrorPrimary,
            ),
            Text(
              permissionDenied ? loc.fetchDirectoryPermissionDenied : loc.fetchDirectoryFailed,
              textAlign: TextAlign.center,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.fgErrorPrimary),
            ),
            PregoButtonsSolid(
              label: loc.fetchDirectoryRetry,
              leadingIcon: TablerRegular.refresh,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.md,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Action menu
// ---------------------------------------------------------------------------

/// The sheet's two actions, floating over the listing at the bottom edge.
///
/// There is no strip: the sheet's own background fades up behind the buttons so
/// folders dissolve as they scroll past — the same treatment the chat composer
/// uses (`PromptInput`), and the mirror of the scroll-edge fade the sheet header
/// paints at the top.
class const _ActionMenu({
  /// The add button's label, naming the folder it adds.
  required final String addLabel,

  /// Null while an action is in flight or before the browser knows its folder.
  required final VoidCallback? onAdd,

  /// Null while an action is in flight or before the browser knows its folder.
  required final VoidCallback? onCreateFolder,

  /// Which action is waiting on the bridge, so that button — and only that one
  /// — spins.
  required final _AddProjectAction? inFlight,
}) extends StatelessWidget {
  /// Clear space above the buttons, where the fade starts.
  static const double _fadeExtent = PregoSpacing.x5l;

  /// Height of the labelled [PregoButtonsSolid] at [PregoButtonsSolidSize.xl],
  /// per that size's own definition: a 24px `text-md` line between 16px of
  /// padding. It is the taller of the two buttons — the icon-only one is 52 —
  /// so it sets the row's height. Stated rather than measured so the listing can
  /// reserve the menu's height without a layout round-trip; at a text scale
  /// large enough to grow the button past it, the fade absorbs the difference.
  static const double _buttonExtent = 56;

  /// How much of the listing's bottom the menu covers, for the scroll inset
  /// that keeps the last folder clear of the buttons.
  static double reservedExtent({required BuildContext context}) =>
      _fadeExtent + _buttonExtent + PregoSpacing.x3l + MediaQuery.paddingOf(context).bottom;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final surface = prego.colors.bgSurface1;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      // One fade across the whole menu, settling only at the screen's bottom
      // edge — the chat composer's scrim, mirrored. Same-hue (surface -> alpha
      // 0) rather than Colors.transparent, so the listing never dissolves
      // through a muddy tint.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [surface.withValues(alpha: 0), surface],
        ),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: _fadeExtent,
          start: PregoSpacing.xl,
          end: PregoSpacing.xl,
          bottom: PregoSpacing.x3l + bottomSafe,
        ),
        child: Row(
          spacing: PregoSpacing.xl,
          children: [
            PregoButtonsSolid.iconOnly(
              leadingIcon: TablerRegular.folder_plus,
              semanticLabel: loc.createNewFolder,
              hierarchy: PregoButtonsSolidHierarchy.secondary,
              size: PregoButtonsSolidSize.xl,
              isLoading: inFlight == _AddProjectAction.createFolder,
              onPressed: onCreateFolder,
            ),
            Expanded(
              child: PregoButtonsSolid(
                label: addLabel,
                leadingIcon: TablerRegular.plus,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                isLoading: inFlight == _AddProjectAction.add,
                onPressed: onAdd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Inline warning shown at the top of the Add Project sheet when the bridge
/// reported degraded host filesystem access (e.g. macOS Full Disk Access not
/// granted to the terminal running the bridge). It is scoped to this sheet —
/// where the user is browsing directories — rather than shown app-wide, since
/// it is only actionable here.
class const _FilesystemAccessBanner({required final ConnectionService connectionService}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ConnectionStatus>(
      stream: connectionService.status,
      initialData: connectionService.currentStatus,
      builder: (context, snapshot) {
        final status = snapshot.data;
        final degraded = status is ConnectionConnected && status.health.filesystemAccessDegraded;
        if (!degraded) return const SizedBox.shrink();

        final loc = context.loc;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            0,
            PregoSpacing.xl,
            PregoSpacing.md,
          ),
          // Purely informational: the connection is healthy, but the bridge's
          // host process lacks permission to read some directories. The user
          // resolves this on their Mac, so there is no in-app action here.
          child: PregoInlineAlertsNotifications(
            type: PregoInlineAlertsNotificationsType.warning,
            title: loc.filesystemAccessDegradedTitle,
            supportingText: loc.filesystemAccessDegradedBody,
            icon: TablerRegular.folder_x,
          ),
        );
      },
    );
  }
}

/// The sheet's two bridge-bound actions, so the one that is running can be told
/// apart from the one that is merely blocked while it runs.
enum _AddProjectAction() {
  add,
  createFolder,
}

const double _folderIconSize = 16;
const double _chevronSize = 16;
const double _breadcrumbChevronSize = 13;

/// The smallest tap target a breadcrumb segment gets under a finger and under
/// a pointer.
const double _touchTarget = 44;
const double _pointerTarget = 32;
const double _errorIconSize = 48;

/// The line box a folder name renders into (16/24 text), so the skeleton holds
/// the row's shape without re-deriving it from text it does not draw.
const double _nameLineHeight = 24;
