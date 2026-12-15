import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;
import 'package:provider/provider.dart';

import '../../../../domain/models/preset.dart';
import '../../../../domain/models/setlist.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/active_status_badge.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/list_action_sheet.dart';
import '../../../core/widgets/responsive_page_header.dart';
import '../view_models/setlists_view_model.dart';
import 'widgets/setlist_detail_sheet.dart';
import 'widgets/setlist_name_dialog.dart';

/// Setlists management screen using Material 3 Expressive theming
/// and PRD section 3.7 (FR-PRE-06..09, UI-05..06).
class SetlistsView extends StatelessWidget {
  const SetlistsView({super.key, this.viewModel, this.onNavigateToMetronome});

  /// Optional explicit ViewModel for isolated testing; defaults to Provider lookup.
  final SetlistsViewModel? viewModel;

  /// Optional callback to jump directly to the Metronome tab from feedback snackbars.
  final VoidCallback? onNavigateToMetronome;

  @override
  Widget build(BuildContext context) {
    final resolvedViewModel = viewModel ?? context.read<SetlistsViewModel>();
    return _SetlistsViewBody(
      viewModel: resolvedViewModel,
      onNavigateToMetronome: onNavigateToMetronome,
    );
  }
}

class _SetlistsViewBody extends StatelessWidget {
  const _SetlistsViewBody({
    required this.viewModel,
    this.onNavigateToMetronome,
  });

  final SetlistsViewModel viewModel;
  final VoidCallback? onNavigateToMetronome;

  Future<void> _createSetlist(BuildContext context) async {
    final l10n = context.l10n;
    final name = await showSetlistNameDialog(
      context,
      title: l10n.newSetlistDialogTitle,
      confirmLabel: l10n.create,
    );
    if (name == null) return;
    final created = await viewModel.createSetlist(name: name);
    if (!context.mounted) return;
    await showSetlistDetailSheet(
      context,
      viewModel: viewModel,
      setlistId: created.id,
      onNavigateToMetronome: onNavigateToMetronome,
    );
  }

  Future<void> _renameSetlist(BuildContext context, Setlist setlist) async {
    final l10n = context.l10n;
    final newName = await showSetlistNameDialog(
      context,
      title: l10n.renameSetlistDialogTitle,
      confirmLabel: l10n.save,
      initialName: setlist.name,
    );
    if (newName == null) return;
    await viewModel.renameSetlist(setlist.id, newName);
  }

  void _activateSetlist(BuildContext context, Setlist setlist) {
    HapticFeedback.selectionClick();
    viewModel.activateSetlist(setlist, initialIndex: 0);
    final l10n = context.l10n;
    showAppSnackbar(
      context,
      message: l10n.setlistActivatedSnackbar(setlist.displayName(l10n)),
      actionLabel: onNavigateToMetronome != null
          ? l10n.goToMetronomeAction
          : null,
      onAction: onNavigateToMetronome,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _duplicateSetlist(BuildContext context, Setlist setlist) async {
    final l10n = context.l10n;
    final copyName = l10n.setlistCopyName(setlist.displayName(l10n));
    final created = await viewModel.duplicateSetlist(
      setlist.id,
      duplicatedName: copyName,
    );
    if (!context.mounted) return;
    HapticFeedback.selectionClick();
    showAppSnackbar(
      context,
      message: l10n.setlistDuplicatedSnackbar(created.displayName(l10n)),
      actionLabel: l10n.undoAction,
      onAction: () {
        viewModel.deleteSetlist(created.id);
      },
      showCloseButton: true,
    );
  }

  Future<void> _deleteSetlistWithUndo(
    BuildContext context,
    Setlist setlist,
  ) async {
    final l10n = context.l10n;
    final setlistName = setlist.displayName(l10n);
    final wasActive = viewModel.activeSetlistId == setlist.id;
    final previousActiveIndex = viewModel.activeSetlistIndex;

    final record = await viewModel.deleteSetlistWithUndo(setlist.id);
    if (record == null || !context.mounted) return;

    showAppSnackbar(
      context,
      message: l10n.setlistDeletedSnackbar(setlistName),
      actionLabel: l10n.undoAction,
      onAction: () {
        HapticFeedback.selectionClick();
        viewModel.restoreDeletedSetlist(
          record,
          wasActive: wasActive,
          previousActiveIndex: previousActiveIndex,
        );
      },
      showCloseButton: true,
    );
  }

  void _openSetlistActionSheet(
    BuildContext context,
    Setlist setlist,
    List<Preset> presets,
  ) {
    final l10n = context.l10n;
    final setlistName = setlist.displayName(l10n);
    showListItemActionSheet(
      context,
      sheetKey: Key('setlist_action_sheet_${setlist.id}'),
      title: setlistName,
      subtitle: l10n.songCount(presets.length),
      actions: [
        ListActionItem(
          key: Key('setlist_sheet_activate_${setlist.id}'),
          icon: Icons.playlist_play_rounded,
          label: l10n.activateSetlistButton,
          enabled: presets.isNotEmpty,
          onTap: () => _activateSetlist(context, setlist),
        ),
        ListActionItem(
          key: Key('setlist_sheet_open_${setlist.id}'),
          icon: Icons.queue_music_rounded,
          label: l10n.openSetlistAction,
          onTap: () => showSetlistDetailSheet(
            context,
            viewModel: viewModel,
            setlistId: setlist.id,
            onNavigateToMetronome: onNavigateToMetronome,
          ),
        ),
        ListActionItem(
          key: Key('setlist_sheet_rename_${setlist.id}'),
          icon: Icons.edit_outlined,
          label: l10n.renameAction,
          onTap: () => _renameSetlist(context, setlist),
        ),
        ListActionItem(
          key: Key('setlist_sheet_duplicate_${setlist.id}'),
          icon: Icons.copy_rounded,
          label: l10n.duplicateAction,
          onTap: () => _duplicateSetlist(context, setlist),
        ),
        ListActionItem(
          key: Key('setlist_sheet_delete_${setlist.id}'),
          icon: Icons.delete_outline_rounded,
          label: l10n.delete,
          isDestructive: true,
          onTap: () => _deleteSetlistWithUndo(context, setlist),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.dimens.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    context.dimens.spaceMd,
                    context.dimens.spaceSm,
                    context.dimens.spaceMd,
                    context.dimens.spaceSmPlus4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.setlistsHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      SizedBox(width: context.dimens.spaceSm),
                      ResponsiveHeaderActionButton(
                        buttonKey: const Key('create_setlist_button'),
                        icon: Icons.add_rounded,
                        label: l10n.newSetlistButton,
                        onPressed: () => _createSetlist(context),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ValueListenableBuilder<SetlistsViewState>(
                    valueListenable: viewModel.setlistsStateListenable,
                    builder: (context, state, _) {
                      final setlists = state.setlists;
                      final activeSetlistId = state.activeSetlistId;

                      if (setlists.isEmpty) {
                        return SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            context.dimens.spaceMd,
                            context.dimens.spaceMd,
                            context.dimens.spaceMd,
                            context.dimens.spaceMd + bottomInset,
                          ),
                          child: _EmptySetlistsCard(
                            onCreateSetlist: () => _createSetlist(context),
                          ),
                        );
                      }

                      return M3EDismissibleCardList(
                        listPadding: EdgeInsets.fromLTRB(
                          context.dimens.spaceMd,
                          0,
                          context.dimens.spaceMd,
                          context.dimens.spaceLg + bottomInset,
                        ),
                        itemCount: setlists.length,
                        onDismiss: (index, direction) async {
                          if (index < 0 || index >= setlists.length) {
                            return false;
                          }
                          final setlist = setlists[index];
                          final presets = viewModel.resolvePresetsForSetlist(
                            setlist,
                          );
                          if (direction == DismissDirection.startToEnd) {
                            if (presets.isNotEmpty) {
                              _activateSetlist(context, setlist);
                            }
                            return false;
                          }
                          if (direction == DismissDirection.endToStart) {
                            await _deleteSetlistWithUndo(context, setlist);
                            return true;
                          }
                          return false;
                        },
                        style: M3EDismissibleCardStyle(
                          direction: DismissDirection.horizontal,
                          outerRadius: context.dimens.radiusMd,
                          innerRadius: context.dimens.spaceXs,
                          gap: context.dimens.spaceSm,
                          color: Colors.transparent,
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          boxShadow: const [],
                          backgroundBorderRadius: context.dimens.radiusMd,
                          background: Container(
                            decoration: BoxDecoration(
                              color: context.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(
                                context.dimens.radiusMd,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: context.dimens.spaceLg,
                            ),
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.playlist_play_rounded,
                                  color: context.colorScheme.onPrimaryContainer,
                                ),
                                SizedBox(width: context.dimens.spaceSm),
                                Text(
                                  l10n.activateSetlistButton,
                                  style: context.textTheme.labelLarge?.copyWith(
                                    color:
                                        context.colorScheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          secondaryBackground: Container(
                            decoration: BoxDecoration(
                              color: context.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(
                                context.dimens.radiusMd,
                              ),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: context.dimens.spaceLg,
                            ),
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.delete,
                                  style: context.textTheme.labelLarge?.copyWith(
                                    color: context.colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: context.dimens.spaceSm),
                                Icon(
                                  Icons.delete_outline_rounded,
                                  color: context.colorScheme.onErrorContainer,
                                ),
                              ],
                            ),
                          ),
                        ),
                        itemBuilder: (context, index) {
                          final setlist = setlists[index];
                          final presets = viewModel.resolvePresetsForSetlist(
                            setlist,
                          );
                          final isActive = setlist.id == activeSetlistId;

                          return _SetlistCard(
                            setlist: setlist,
                            presets: presets,
                            isActive: isActive,
                            isPlayingListenable: viewModel.isPlayingListenable,
                            onLongPress: () => _openSetlistActionSheet(
                              context,
                              setlist,
                              presets,
                            ),
                            onActivate: () =>
                                _activateSetlist(context, setlist),
                            onRename: () => _renameSetlist(context, setlist),
                            onDuplicate: () =>
                                _duplicateSetlist(context, setlist),
                            onDelete: () =>
                                _deleteSetlistWithUndo(context, setlist),
                            onOpen: () => showSetlistDetailSheet(
                              context,
                              viewModel: viewModel,
                              setlistId: setlist.id,
                              onNavigateToMetronome: onNavigateToMetronome,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _SetlistMenuAction { open, rename, duplicate, delete }

class _SetlistCard extends StatelessWidget {
  const _SetlistCard({
    required this.setlist,
    required this.presets,
    required this.isActive,
    required this.isPlayingListenable,
    required this.onOpen,
    required this.onLongPress,
    required this.onActivate,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
  });

  final Setlist setlist;
  final List<Preset> presets;
  final bool isActive;
  final ValueListenable<bool> isPlayingListenable;
  final VoidCallback onOpen;
  final VoidCallback onLongPress;
  final VoidCallback onActivate;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final setlistName = setlist.displayName(l10n);
    final songCountLabel = l10n.songCount(presets.length);
    final previewText = presets.isEmpty
        ? l10n.emptySetlistPreview
        : presets.take(3).map((p) => p.displayName(l10n)).join(' · ') +
              (presets.length > 3 ? ' (+${presets.length - 3})' : '');
    final cardRadius = BorderRadius.circular(context.dimens.radiusMd);

    return Semantics(
      button: true,
      selected: isActive,
      label: l10n.setlistCardSemantics(setlistName, songCountLabel),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: cardRadius,
          border: Border.all(
            color: isActive
                ? context.colorScheme.primary.withValues(alpha: 0.72)
                : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Material(
          key: Key('setlist_card_${setlist.id}'),
          color: isActive
              ? context.colorScheme.surfaceContainerHighest
              : context.colorScheme.surfaceContainerLow,
          elevation: isActive ? 0 : 1,
          borderRadius: cardRadius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            onLongPress: onLongPress,
            borderRadius: cardRadius,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.dimens.spaceMd,
                context.dimens.spaceSmPlus4,
                context.dimens.spaceSm,
                context.dimens.spaceMd,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(top: context.dimens.spaceXs),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      setlistName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color:
                                                context.colorScheme.onSurface,
                                          ),
                                    ),
                                  ),
                                  if (isActive) ...[
                                    SizedBox(width: context.dimens.spaceSm),
                                    ActiveStatusBadge(
                                      key: Key(
                                        'setlist_active_badge_${setlist.id}',
                                      ),
                                      label: l10n.activeBadge,
                                      isPlayingListenable: isPlayingListenable,
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: context.dimens.spaceXs),
                              Text(
                                l10n.setlistCardSubtitle(
                                  songCountLabel,
                                  previewText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  fontSize: 13,
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      M3EPopupMenuButton<_SetlistMenuAction>(
                        key: Key('setlist_menu_button_${setlist.id}'),
                        triggerStyle: M3EButtonStyle.text,
                        tooltip: l10n.moreActionsTooltip(setlistName),
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 20,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                        onOpened: () => HapticFeedback.selectionClick(),
                        onSelected: (action) {
                          switch (action) {
                            case _SetlistMenuAction.open:
                              onOpen();
                            case _SetlistMenuAction.rename:
                              onRename();
                            case _SetlistMenuAction.duplicate:
                              onDuplicate();
                            case _SetlistMenuAction.delete:
                              onDelete();
                          }
                        },
                        itemBuilder: (context) => [
                          M3EPopupMenuItem<_SetlistMenuAction>(
                            value: _SetlistMenuAction.open,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.queue_music_rounded, size: 20),
                                SizedBox(width: context.dimens.spaceSmPlus4),
                                Text(l10n.openSetlistAction),
                              ],
                            ),
                          ),
                          M3EPopupMenuItem<_SetlistMenuAction>(
                            value: _SetlistMenuAction.rename,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.edit_outlined, size: 20),
                                SizedBox(width: context.dimens.spaceSmPlus4),
                                Text(l10n.renameAction),
                              ],
                            ),
                          ),
                          M3EPopupMenuItem<_SetlistMenuAction>(
                            value: _SetlistMenuAction.duplicate,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.copy_rounded, size: 20),
                                SizedBox(width: context.dimens.spaceSmPlus4),
                                Text(l10n.duplicateAction),
                              ],
                            ),
                          ),
                          const M3EPopupMenuDivider(),
                          M3EPopupMenuItem<_SetlistMenuAction>(
                            value: _SetlistMenuAction.delete,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: context.colorScheme.error,
                                ),
                                SizedBox(width: context.dimens.spaceSmPlus4),
                                Text(
                                  l10n.delete,
                                  style: TextStyle(
                                    color: context.colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: context.dimens.spaceSmPlus4),
                  // High-prominence full-width Activate CTA for effortless stage use
                  Padding(
                    padding: EdgeInsets.only(right: context.dimens.spaceSm),
                    child: SizedBox(
                      width: double.infinity,
                      child: M3EButton.icon(
                        key: Key('setlist_activate_button_${setlist.id}'),
                        style: M3EButtonStyle.filled,
                        size: M3EButtonSize.md,
                        icon: Icon(
                          isActive
                              ? Icons.replay_rounded
                              : Icons.playlist_play_rounded,
                          size: 22,
                        ),
                        onPressed: presets.isEmpty ? null : onActivate,
                        label: Text(
                          presets.isEmpty
                              ? l10n.setlistEmptyActionHint
                              : isActive
                              ? l10n.activateSetlistActiveButton
                              : l10n.activateSetlistButton,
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

class _EmptySetlistsCard extends StatelessWidget {
  const _EmptySetlistsCard({required this.onCreateSetlist});

  final VoidCallback onCreateSetlist;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      color: context.colorScheme.surfaceContainerLow,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.dimens.radiusLg),
      ),
      child: Padding(
        padding: EdgeInsets.all(context.dimens.spaceLg),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: context.colorScheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.queue_music_rounded,
                size: 28,
                color: context.colorScheme.primary,
              ),
            ),
            SizedBox(height: context.dimens.spaceMd),
            Text(
              l10n.noSetlistsTitle,
              textAlign: TextAlign.center,
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: context.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: context.dimens.spaceXs),
            Text(
              l10n.noSetlistsSubtitle,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: context.dimens.spaceMd),
            M3EButton(
              key: const Key('empty_create_setlist_button'),
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
              onPressed: onCreateSetlist,
              child: Text(l10n.createSetlistButton),
            ),
          ],
        ),
      ),
    );
  }
}
