import 'package:flutter/services.dart';
import 'package:m3e_core/m3e_core.dart';
import 'package:material_ui/material_ui.dart'
    hide CornerRounding, RoundedPolygon;

import '../../../../../domain/models/preset.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/responsive_page_header.dart';
import '../../view_models/setlists_view_model.dart';
import 'setlist_name_dialog.dart';

/// Opens [SetlistDetailSheet] as a modal bottom sheet for managing the songs in
/// [setlistId] (FR-PRE-07, UC-08, UC-09).
Future<void> showSetlistDetailSheet(
  BuildContext context, {
  required SetlistsViewModel viewModel,
  required String setlistId,
  VoidCallback? onNavigateToMetronome,
}) {
  final sheetHeight = MediaQuery.sizeOf(context).height * 0.82;
  return showM3EModalBottomSheet<void>(
    context: context,
    isDismissible: true,
    isScrollControlled: true,
    showDragHandle: false,
    builder: (_) => M3EBottomSheet(
      showDragHandle: true,
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: sheetHeight,
        child: ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SetlistDetailSheet(
              viewModel: viewModel,
              setlistId: setlistId,
              onNavigateToMetronome: onNavigateToMetronome,
            ),
          ),
        ),
      ),
    ),
  );
}

enum _SetlistItemMenuAction { playFromHere, remove }

/// Modal bottom sheet allowing users to view, reorder, add, remove, and play
/// presets within a setlist (FR-PRE-07..08).
class SetlistDetailSheet extends StatelessWidget {
  const SetlistDetailSheet({
    super.key,
    required this.viewModel,
    required this.setlistId,
    this.onNavigateToMetronome,
  });

  final SetlistsViewModel viewModel;
  final String setlistId;
  final VoidCallback? onNavigateToMetronome;

  Future<void> _renameSetlist(BuildContext context, String currentName) async {
    final l10n = context.l10n;
    final newName = await showSetlistNameDialog(
      context,
      title: l10n.renameSetlistDialogTitle,
      confirmLabel: l10n.save,
      initialName: currentName,
    );
    if (newName == null) return;
    await viewModel.renameSetlist(setlistId, newName);
  }

  Future<void> _openAddPresetPicker(BuildContext context) async {
    final selectedIds = await showM3EModalBottomSheet<List<String>>(
      context: context,
      isDismissible: true,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (_) => M3EBottomSheet(
        showDragHandle: true,
        padding: EdgeInsets.zero,
        child: _AddPresetPickerSheet(presets: viewModel.availablePresets),
      ),
    );
    if (selectedIds == null || selectedIds.isEmpty) return;

    final previousLength =
        viewModel.getSetlistById(setlistId)?.presetIds.length ?? 0;
    await viewModel.addPresetsToSetlist(setlistId, selectedIds);
    if (!context.mounted) return;

    final l10n = context.l10n;
    HapticFeedback.selectionClick();
    showAppSnackbar(
      context,
      message: l10n.songsAddedToSetlistSnackbar(selectedIds.length),
      actionLabel: l10n.undoAction,
      onAction: () {
        HapticFeedback.selectionClick();
        viewModel.removePresetRangeFromSetlist(
          setlistId,
          previousLength,
          selectedIds.length,
        );
      },
      showCloseButton: true,
      clearFloatingToolbar: false,
    );
  }

  Future<void> _removePresetWithUndo(
    BuildContext context,
    int index,
    String presetName,
  ) async {
    final record = await viewModel.removePresetAtWithUndo(setlistId, index);
    if (record == null || !context.mounted) return;

    final l10n = context.l10n;
    showAppSnackbar(
      context,
      message: l10n.songRemovedFromSetlistSnackbar(presetName),
      actionLabel: l10n.undoAction,
      onAction: () {
        HapticFeedback.selectionClick();
        viewModel.restoreRemovedPreset(record);
      },
      showCloseButton: true,
      clearFloatingToolbar: false,
    );
  }

  void _playFromIndex(BuildContext context, int index) {
    final setlist = viewModel.getSetlistById(setlistId);
    if (setlist == null) return;
    HapticFeedback.selectionClick();
    viewModel.activateSetlist(setlist, initialIndex: index);
    final l10n = context.l10n;
    final setlistName = setlist.displayName(l10n);
    final navigator = Navigator.of(context);
    final rootContext = navigator.context;
    navigator.pop();
    showAppSnackbar(
      rootContext,
      message: l10n.setlistActivatedSnackbar(setlistName),
      actionLabel: onNavigateToMetronome != null
          ? l10n.goToMetronomeAction
          : null,
      onAction: onNavigateToMetronome,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.82;

    return ValueListenableBuilder<SetlistsViewState>(
      valueListenable: viewModel.setlistsStateListenable,
      builder: (context, _, _) {
        final setlist = viewModel.getSetlistById(setlistId);
        if (setlist == null) {
          return const SizedBox.shrink();
        }
        final presets = viewModel.resolvePresetsForSetlist(setlist);
        final isActiveSetlist = viewModel.activeSetlistId == setlist.id;

        // Assign stable per-occurrence keys so duplicate presets in the same
        // setlist animate and dismiss independently without key collisions.
        final occurrenceCounts = <String, int>{};
        final rowKeys = List<String>.generate(presets.length, (index) {
          final id = presets[index].id;
          final count = (occurrenceCounts[id] ?? 0) + 1;
          occurrenceCounts[id] = count;
          return '${setlist.id}_${id}_$count';
        });

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: context.dimens.maxContentWidth,
            maxHeight: sheetHeight,
          ),
          child: SafeArea(
            key: Key('setlist_detail_sheet_${setlist.id}'),
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.modalHorizontalPadding,
                context.dimens.spaceSmPlus4,
                context.modalHorizontalPadding,
                context.dimens.spaceLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              setlist.displayName(l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleSmall?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: context.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              l10n.setlistSongCountAndReorderHint(
                                l10n.songCount(presets.length),
                              ),
                              style: context.textTheme.bodyMedium?.copyWith(
                                fontSize: 12,
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('setlist_detail_rename_button'),
                        tooltip: l10n.renameSetlistGenericTooltip,
                        onPressed: () => _renameSetlist(context, setlist.name),
                        icon: Icon(
                          Icons.edit_outlined,
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(width: context.dimens.spaceXs),
                      ResponsiveHeaderActionButton(
                        buttonKey: const Key('setlist_add_preset_button'),
                        icon: Icons.add_rounded,
                        label: l10n.addPresetButton,
                        iconSize: 18,
                        onPressed: () => _openAddPresetPicker(context),
                      ),
                    ],
                  ),
                  SizedBox(height: context.dimens.spaceMd),

                  Expanded(
                    child: presets.isEmpty
                        ? Center(
                            child: Card(
                              color: context.colorScheme.surfaceContainerLow,
                              elevation: 1,
                              child: Padding(
                                padding: EdgeInsets.all(context.dimens.spaceLg),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.queue_music_rounded,
                                      size: 32,
                                      color: context.colorScheme.primary,
                                    ),
                                    SizedBox(height: context.dimens.spaceSm),
                                    Text(
                                      l10n.emptySetlistDetailTitle,
                                      textAlign: TextAlign.center,
                                      style: context.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color:
                                                context.colorScheme.onSurface,
                                          ),
                                    ),
                                    SizedBox(height: context.dimens.spaceXs),
                                    Text(
                                      l10n.emptySetlistDetailSubtitle,
                                      textAlign: TextAlign.center,
                                      style: context.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: context
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : M3EReorderableDismissibleList(
                            key: const Key('setlist_reorderable_list'),
                            buildDefaultDragHandles: false,
                            itemCount: presets.length,
                            keyBuilder: (index) =>
                                ValueKey('setlist_row_${rowKeys[index]}'),
                            dragBorderRadius: BorderRadius.circular(
                              context.dimens.radiusDefault,
                            ),
                            onReorder: (oldIndex, newIndex) {
                              HapticFeedback.selectionClick();
                              viewModel.reorderPresets(
                                setlist.id,
                                oldIndex,
                                newIndex,
                              );
                            },
                            onTap: (index) {
                              if (index < 0 || index >= presets.length) return;
                              _playFromIndex(context, index);
                            },
                            onDismiss: (index, direction) async {
                              if (index < 0 || index >= presets.length) {
                                return false;
                              }
                              if (direction == DismissDirection.endToStart) {
                                final presetName = presets[index].displayName(
                                  l10n,
                                );
                                await _removePresetWithUndo(
                                  context,
                                  index,
                                  presetName,
                                );
                                return true;
                              }
                              return false;
                            },
                            style: M3EDismissibleCardStyle(
                              direction: DismissDirection.endToStart,
                              outerRadius: context.dimens.radiusDefault,
                              innerRadius: context.dimens.spaceXs,
                              gap: context.dimens.spaceSm,
                              color: Colors.transparent,
                              padding: EdgeInsets.zero,
                              elevation: 0,
                              boxShadow: const [],
                              backgroundBorderRadius:
                                  context.dimens.radiusDefault,
                              secondaryBackground: Container(
                                decoration: BoxDecoration(
                                  color: context.colorScheme.errorContainer,
                                  borderRadius: BorderRadius.circular(
                                    context.dimens.radiusDefault,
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
                                      l10n.removeAction,
                                      style: context.textTheme.labelLarge
                                          ?.copyWith(
                                            color: context
                                                .colorScheme
                                                .onErrorContainer,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    SizedBox(width: context.dimens.spaceSm),
                                    Icon(
                                      Icons.remove_circle_outline_rounded,
                                      color:
                                          context.colorScheme.onErrorContainer,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            itemBuilder: (context, index) {
                              final preset = presets[index];
                              final presetName = preset.displayName(l10n);
                              final isCurrentSong =
                                  isActiveSetlist &&
                                  viewModel.activeSetlistIndex == index;
                              final cardRadius = BorderRadius.circular(
                                context.dimens.radiusDefault,
                              );

                              return Material(
                                key: Key('setlist_item_tap_$index'),
                                color: isCurrentSong
                                    ? context
                                          .colorScheme
                                          .surfaceContainerHighest
                                    : context.colorScheme.surfaceContainerLow,
                                elevation: isCurrentSong ? 0 : 1,
                                borderRadius: cardRadius,
                                clipBehavior: Clip.antiAlias,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.dimens.spaceSmPlus4,
                                    vertical: context.dimens.spaceSm,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 30,
                                        height: 30,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isCurrentSong
                                              ? context.colorScheme.primary
                                              : context
                                                    .colorScheme
                                                    .surfaceContainerHigh,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          '${index + 1}',
                                          style: context.textTheme.labelMedium
                                              ?.copyWith(
                                                letterSpacing: 0,
                                                color: isCurrentSong
                                                    ? context
                                                          .colorScheme
                                                          .onPrimary
                                                    : context
                                                          .colorScheme
                                                          .onSurface,
                                              ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: context.dimens.spaceSmPlus4,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              presetName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: context
                                                        .colorScheme
                                                        .onSurface,
                                                  ),
                                            ),
                                            Text(
                                              '${l10n.bpmWithUnit(preset.bpm.value)} · ${preset.timeSignature.label} · ${preset.subdivision.localizedLabel(l10n)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    fontSize: 12,
                                                    color: context
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      M3EPopupMenuButton<
                                        _SetlistItemMenuAction
                                      >(
                                        key: Key('setlist_item_menu_$index'),
                                        triggerStyle: M3EButtonStyle.text,
                                        tooltip: l10n.moreActionsTooltip(
                                          presetName,
                                        ),
                                        icon: Icon(
                                          Icons.more_vert_rounded,
                                          size: 20,
                                          color: context
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                        onOpened: () =>
                                            HapticFeedback.selectionClick(),
                                        onSelected: (action) {
                                          switch (action) {
                                            case _SetlistItemMenuAction
                                                .playFromHere:
                                              _playFromIndex(context, index);
                                            case _SetlistItemMenuAction.remove:
                                              _removePresetWithUndo(
                                                context,
                                                index,
                                                presetName,
                                              );
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          M3EPopupMenuItem<
                                            _SetlistItemMenuAction
                                          >(
                                            value: _SetlistItemMenuAction
                                                .playFromHere,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.play_arrow_rounded,
                                                  size: 20,
                                                ),
                                                SizedBox(
                                                  width: context
                                                      .dimens
                                                      .spaceSmPlus4,
                                                ),
                                                Text(l10n.playFromHereAction),
                                              ],
                                            ),
                                          ),
                                          const M3EPopupMenuDivider(),
                                          M3EPopupMenuItem<
                                            _SetlistItemMenuAction
                                          >(
                                            value:
                                                _SetlistItemMenuAction.remove,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons
                                                      .remove_circle_outline_rounded,
                                                  size: 20,
                                                  color:
                                                      context.colorScheme.error,
                                                ),
                                                SizedBox(
                                                  width: context
                                                      .dimens
                                                      .spaceSmPlus4,
                                                ),
                                                Text(
                                                  l10n.removeFromSetlistAction,
                                                  style: TextStyle(
                                                    color: context
                                                        .colorScheme
                                                        .error,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(
                                        key: Key('setlist_item_drag_$index'),
                                        width: context.dimens.minTouchTarget,
                                        height: context.dimens.minTouchTarget,
                                        child: Icon(
                                          Icons.drag_handle_rounded,
                                          color: context
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AddPresetPickerSheet extends StatefulWidget {
  const _AddPresetPickerSheet({required this.presets});

  final List<Preset> presets;

  @override
  State<_AddPresetPickerSheet> createState() => _AddPresetPickerSheetState();
}

class _AddPresetPickerSheetState extends State<_AddPresetPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _selectedIds = [];
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Preset> get _filteredPresets {
    final normalized = _query.trim().toLowerCase();
    if (normalized.isEmpty) return widget.presets;
    return widget.presets
        .where((preset) => preset.name.toLowerCase().contains(normalized))
        .toList(growable: false);
  }

  void _toggleSelection(String presetId) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedIds.contains(presetId)) {
        _selectedIds.remove(presetId);
      } else {
        _selectedIds.add(presetId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;
    final filtered = _filteredPresets;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: context.dimens.maxContentWidth,
        maxHeight: maxHeight,
      ),
      child: SafeArea(
        key: const Key('add_preset_picker_sheet'),
        top: false,
        child: Padding(
          padding: EdgeInsets.all(context.modalHorizontalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.addPresetPickerTitle,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.colorScheme.onSurface,
                ),
              ),
              SizedBox(height: context.dimens.spaceSmPlus4),
              if (widget.presets.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: context.dimens.spaceMd,
                  ),
                  child: Text(
                    l10n.addPresetPickerEmpty,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else ...[
                SearchBar(
                  key: const Key('add_preset_picker_search_field'),
                  controller: _searchController,
                  hintText: l10n.searchPresetsInPickerPlaceholder,
                  elevation: const WidgetStatePropertyAll(0),
                  backgroundColor: WidgetStatePropertyAll(
                    context.colorScheme.surfaceContainerHigh,
                  ),
                  leading: const Icon(Icons.search_rounded),
                  trailing: _query.isNotEmpty
                      ? [
                          IconButton(
                            tooltip: l10n.clearSearchTooltip,
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                        ]
                      : null,
                  onChanged: (value) => setState(() => _query = value),
                ),
                SizedBox(height: context.dimens.spaceSmPlus4),
                Flexible(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: context.dimens.spaceMd,
                          ),
                          child: Text(
                            l10n.noPresetsMatchQuery(_query),
                            textAlign: TextAlign.center,
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: context.dimens.spaceSm),
                          itemBuilder: (context, index) {
                            final preset = filtered[index];
                            final orderIndex = _selectedIds.indexOf(preset.id);
                            final isSelected = orderIndex != -1;
                            final itemRadius = BorderRadius.circular(
                              context.dimens.radiusDefault,
                            );

                            return Material(
                              key: Key('add_preset_picker_item_${preset.id}'),
                              color: isSelected
                                  ? context.colorScheme.surfaceContainerHighest
                                  : context.colorScheme.surfaceContainerLow,
                              elevation: isSelected ? 0 : 1,
                              borderRadius: itemRadius,
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                borderRadius: itemRadius,
                                onTap: () => _toggleSelection(preset.id),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.dimens.spaceMd,
                                    vertical: context.dimens.spaceSmPlus2,
                                  ),
                                  child: Row(
                                    children: [
                                      Checkbox(
                                        value: isSelected,
                                        onChanged: (_) =>
                                            _toggleSelection(preset.id),
                                      ),
                                      SizedBox(width: context.dimens.spaceSm),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              preset.displayName(l10n),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context
                                                  .textTheme
                                                  .titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                    color: context
                                                        .colorScheme
                                                        .onSurface,
                                                  ),
                                            ),
                                            Text(
                                              '${l10n.bpmWithUnit(preset.bpm.value)} · ${preset.timeSignature.label} · ${preset.subdivision.localizedLabel(l10n)}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    fontSize: 12,
                                                    color: context
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Container(
                                          width: 24,
                                          height: 24,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: context.colorScheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            '${orderIndex + 1}',
                                            style: context.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: context
                                                      .colorScheme
                                                      .onPrimary,
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                SizedBox(height: context.dimens.spaceMd),
                SizedBox(
                  width: double.infinity,
                  child: M3EButton.icon(
                    key: const Key('add_preset_picker_confirm_button'),
                    style: M3EButtonStyle.filled,
                    size: M3EButtonSize.md,
                    icon: const Icon(
                      Icons.playlist_add_check_rounded,
                      size: 20,
                    ),
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () =>
                              Navigator.of(context)
                                  .pop(List<String>.unmodifiable(_selectedIds)),
                    label: Text(
                      l10n.addSelectedPresetsButton(_selectedIds.length),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
