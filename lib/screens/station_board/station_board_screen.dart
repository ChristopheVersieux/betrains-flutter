import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/favorite_item.dart';
import '../../models/liveboard.dart';
import '../../models/station.dart';
import '../../services/app_services.dart';
import '../../services/station_photo_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/error_view.dart';
import '../../widgets/favorite_button.dart';
import '../../widgets/platform_chip.dart';
import '../../widgets/segmented_tile.dart';
import '../../widgets/staggered_entrance.dart';
import '../chat/chat_screen.dart';
import '../train_info/train_info_screen.dart';

/// Departures of a station (Android: `InfoStationActivity` /
/// `InfoStationFragment`; module `StationBoardScreen`).
class StationBoardScreen extends StatefulWidget {
  const StationBoardScreen({
    super.key,
    this.stationId,
    this.stationName,
    this.dateTime,
  }) : assert(stationId != null || stationName != null);

  final String? stationId;
  final String? stationName;

  /// Board at this time instead of now.
  final DateTime? dateTime;

  static Future<void> open(
    BuildContext context, {
    String? stationId,
    String? stationName,
    DateTime? dateTime,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => StationBoardScreen(
        stationId: stationId,
        stationName: stationName,
        dateTime: dateTime,
      ),
    ),
  );

  @override
  State<StationBoardScreen> createState() => _StationBoardScreenState();
}

class _StationBoardScreenState extends State<StationBoardScreen> {
  final _chatKey = GlobalKey<ChatScreenState>();
  final _photoService = StationPhotoService();
  Liveboard? _board;
  Object? _error;
  bool _loading = true;
  late DateTime? _dateTime = widget.dateTime;
  bool _started = false;
  int _tabIndex = 0;
  int _chatCount = 0;
  StationPhotoState _photoState = StationPhotoState.none;
  String? _resolvedPhotoForId;
  bool _uploadingPhoto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _resolvePhoto(String? stationId, {bool force = false}) async {
    final clean = stationId == null
        ? ''
        : StationPhotoService.cleanStationId(stationId);
    if (clean.isEmpty) return;
    if (!force && _resolvedPhotoForId == clean) return;
    _resolvedPhotoForId = clean;
    final state = await _photoService.resolve(clean);
    if (!mounted) return;
    setState(() => _photoState = state);
  }

  Future<void> _pickAndUploadPhoto(String stationId) async {
    final l10n = AppLocalizations.of(context);
    ImageSource? source;
    if (kIsWeb) {
      source = ImageSource.gallery;
    } else {
      source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.stationPhotoFromCamera),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.stationPhotoFromGallery),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
    }
    if (source == null || !mounted) return;

    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final next = await _photoService.uploadPending(
        stationId: stationId,
        bytes: bytes,
        filename: picked.name.isEmpty ? 'station.jpg' : picked.name,
      );
      if (!mounted) return;
      setState(() => _photoState = next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.stationPhotoUploaded)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.stationPhotoUploadError)),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _showValidateDialog(String stationId, String stationName) async {
    final l10n = AppLocalizations.of(context);
    final clearUrl = _photoState.url;
    if (clearUrl == null) return;
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.stationPhotoValidateTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(
                  clearUrl,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox(
                    height: 120,
                    child: Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.stationPhotoValidateDesc(stationName, _photoState.votes),
              ),
              if (_photoState.hasVoted) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.stationPhotoAlreadyVoted(_photoState.votes),
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: Theme.of(ctx).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.actionCancel),
            ),
            if (!_photoState.hasVoted) ...[
              TextButton.icon(
                onPressed: submitting
                    ? null
                    : () async {
                        setDialogState(() => submitting = true);
                        final next = await _photoService.vote(
                          stationId: stationId,
                          current: _photoState,
                          approve: false,
                        );
                        if (mounted) setState(() => _photoState = next);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                icon: const Icon(Icons.flag_outlined),
                label: Text(l10n.stationPhotoReject),
              ),
              FilledButton.icon(
                onPressed: submitting
                    ? null
                    : () async {
                        setDialogState(() => submitting = true);
                        final next = await _photoService.vote(
                          stationId: stationId,
                          current: _photoState,
                          approve: true,
                        );
                        if (mounted) setState(() => _photoState = next);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                icon: const Icon(Icons.thumb_up_outlined),
                label: Text(l10n.stationPhotoApprove),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _load() async {
    final services = AppScope.of(context);
    final language = AppScope.languageOf(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final board = await services.api.getLiveboard(
        stationId: widget.stationId,
        stationName: widget.stationName,
        language: language,
        dateTime: _dateTime,
      );
      if (!mounted) return;
      setState(() => _board = board);
      _resolvePhoto(board.stationInfo?.id ?? widget.stationId);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
      _resolvePhoto(widget.stationId);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDateTime() async {
    final initial = _dateTime ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    _dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    await _load();
  }

  Future<void> _shiftHours(int hours) async {
    final base = _dateTime ?? DateTime.now();
    _dateTime = base.add(Duration(hours: hours));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final board = _board;
    final name = (board?.station.isNotEmpty ?? false)
        ? board!.station
        : (widget.stationName ?? l10n.stationBoardFallbackTitle);
    final stationId = board?.stationInfo?.id ?? widget.stationId;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final photoUrl = _photoState.displayUrl;
    final hasPhoto = _photoState.hasAny && photoUrl != null;
    final appBarActions = [
      FavoriteButton(
        item: FavoriteItem.station(StationRef(name, id: stationId)),
      ),
      if (_tabIndex == 0)
        IconButton(
          tooltip: l10n.actionChangeDateTime,
          icon: const Icon(Icons.schedule),
          onPressed: _pickDateTime,
        ),
    ];

    final boardTab = RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
                if (!hasPhoto && stationId != null && stationId.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Center(
                      child: OutlinedButton.icon(
                        onPressed: _uploadingPhoto
                            ? null
                            : () => _pickAndUploadPhoto(stationId),
                        icon: _uploadingPhoto
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_a_photo_outlined),
                        label: Text(
                          _uploadingPhoto
                              ? l10n.stationPhotoUploading
                              : l10n.stationPhotoAdd,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _StationTimeBar(
                    dateTime: _dateTime ?? DateTime.now(),
                    locale: locale,
                    loading: _loading,
                    onEarlier: _loading ? null : () => _shiftHours(-1),
                    onLater: _loading ? null : () => _shiftHours(1),
                    onPick: _loading ? null : _pickDateTime,
                  ),
                ),
                if (_error != null) ErrorCard(error: _error!, onRetry: _load),
                if (board != null && board.departures.isEmpty)
                  EmptyState(
                    icon: Icons.departure_board,
                    message: l10n.stationNoDepartures,
                  ),
                if (board != null)
                  for (var i = 0; i < board.departures.length; i++)
                    StaggeredEntrance(
                      index: i,
                      child: _DepartureTile(
                        departure: board.departures[i],
                        position: SegmentPosition.of(
                          i,
                          board.departures.length,
                        ),
                      ),
                    ),
        ],
      ),
    );

    final chatTab = (stationId != null && stationId.isNotEmpty)
        ? ChatScreen(
            key: _chatKey,
            embedded: true,
            showEmbeddedHeader: false,
            roomId: 'station:${stationId.replaceFirst('BE.NMBS.', '')}',
            roomTitle: name,
            onMessageCountChanged: (count) {
              if (mounted && _chatCount != count) {
                setState(() => _chatCount = count);
              }
            },
            onProfileChanged: (_) {
              if (mounted) setState(() {});
            },
          )
        : _loading
        ? const Center(child: CircularProgressIndicator())
        : Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.stationChatUnavailable),
            ),
          );

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canPop = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;

    final Widget header = hasPhoto
        ? SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  photoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x99000000),
                        Color(0x22000000),
                        Color(0xCC000000),
                      ],
                      stops: [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
                if (_photoState.isPending && stationId != null)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => _showValidateDialog(stationId, name),
                    ),
                  ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            if (canPop) const BackButton(color: Colors.white),
                            const Spacer(),
                            if (_tabIndex == 1 && _chatKey.currentState != null)
                              Theme(
                                data: theme.copyWith(
                                  iconTheme: const IconThemeData(
                                    color: Colors.white,
                                  ),
                                ),
                                child: _chatKey.currentState!
                                    .buildProfileButton(),
                              ),
                            IconTheme(
                              data: const IconThemeData(color: Colors.white),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: appBarActions,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_photoState.isPending && stationId != null)
                  Positioned(
                    right: 16,
                    bottom: 12,
                    child: ActionChip(
                      avatar: const Icon(
                        Icons.verified_user_outlined,
                        size: 16,
                      ),
                      label: Text(l10n.stationPhotoPendingChip),
                      onPressed: () => _showValidateDialog(stationId, name),
                    ),
                  ),
              ],
            ),
          )
        : AppBar(
            title: Text(name),
            actions: [
              if (_tabIndex == 1 && _chatKey.currentState != null)
                _chatKey.currentState!.buildProfileButton(),
              ...appBarActions,
            ],
          );

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              selected: {_tabIndex},
              onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.comfortable,
                selectedBackgroundColor: scheme.primaryContainer,
                selectedForegroundColor: scheme.onPrimaryContainer,
              ),
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  icon: const Icon(Icons.departure_board_outlined, size: 18),
                  label: Text(
                    l10n.stationDepartures,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Badge(
                    isLabelVisible: _chatCount > 0,
                    label: Text('$_chatCount'),
                    child: const Icon(Icons.chat_bubble_outline, size: 18),
                  ),
                  label: Text(
                    l10n.navMessages,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [boardTab, chatTab],
            ),
          ),
        ],
      ),
    );
  }
}

class _StationTimeBar extends StatelessWidget {
  const _StationTimeBar({
    required this.dateTime,
    required this.locale,
    required this.loading,
    required this.onEarlier,
    required this.onLater,
    required this.onPick,
  });

  final DateTime dateTime;
  final String locale;
  final bool loading;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final label = DateFormat('d MMM · HH:mm', locale).format(dateTime);

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(24),
              right: Radius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onEarlier,
              child: Tooltip(
                message: l10n.plannerEarlier,
                child: SizedBox(
                  width: 52,
                  height: 44,
                  child: Icon(Icons.chevron_left, color: scheme.onSurface),
                ),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Material(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPick,
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.onPrimaryContainer,
                          ),
                        )
                      else
                        Icon(
                          Icons.schedule,
                          size: 18,
                          color: scheme.onPrimaryContainer,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 3),
          Material(
            color: scheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(6),
              right: Radius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onLater,
              child: Tooltip(
                message: l10n.plannerLater,
                child: SizedBox(
                  width: 52,
                  height: 44,
                  child: Icon(Icons.chevron_right, color: scheme.onSurface),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DepartureTile extends StatelessWidget {
  const _DepartureTile({required this.departure, required this.position});

  final LiveboardDeparture departure;
  final SegmentPosition position;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final d = departure;
    final train = d.vehicleInfo?.shortName ?? formatTrainName(d.vehicle);
    return SegmentedTile(
      position: position,
      onTap: () =>
          TrainInfoScreen.open(context, vehicleId: d.vehicle, dateTime: d.time),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 60,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatClock(d.time),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      decoration: d.canceled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (d.canceled)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.plannerCancelled,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else if (d.delay > 0)
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        formatDelay(d.delay),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.station,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    train,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            PlatformChip(
              platform: d.platform,
              changed: d.platformInfo != null && !d.platformInfo!.normal,
            ),
          ],
        ),
      ),
    );
  }
}
