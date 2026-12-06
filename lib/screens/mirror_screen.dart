import 'dart:async';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../closet/add_piece.dart';
import '../closet/closet_state.dart';
import '../closet/photo_processing.dart';
import '../mirror/mirror_state.dart';
import '../mirror/placement.dart';
import '../mirror/pose_tracker.dart';
import '../mirror/web_pose.dart';
import '../theme/app_colors.dart';
import '../l10n/strings.dart';

/// Try pieces on: over the live camera, over a photo of herself, or on a
/// plain backdrop. Pieces follow her body where body tracking is
/// available, and can always be dragged and pinched into place.
class MirrorScreen extends ConsumerStatefulWidget {
  const MirrorScreen({super.key, required this.active});

  /// Whether the Mirror tab is the one showing. The camera is released
  /// as soon as it isn't.
  final bool active;

  @override
  ConsumerState<MirrorScreen> createState() => _MirrorScreenState();
}

class _MirrorScreenState extends ConsumerState<MirrorScreen> {
  CameraController? _camera;
  PoseTracker? _tracker;
  StreamSubscription<BodyPose?>? _poseSub;
  StreamSubscription<TrackedPose?>? _webPoseSub;
  BodyPose? _pose;

  /// The size of the image [_pose] was found in, when it came from the
  /// browser tracker or a photo. Null for the phone camera stream.
  Size? _poseImage;
  Uint8List? _photo;
  bool _starting = false;

  /// Which way the camera faces, and whether there is another to flip to.
  CameraLensDirection _lens = CameraLensDirection.front;
  bool _canFlip = false;

  /// Steadies the browser tracker's poses. The phone tracker steadies
  /// its own.
  final _smoother = PoseSmoother();
  final _clock = Stopwatch()..start();

  /// True where the mirror can follow a body at all.
  static bool get _tracks => PoseTracker.supported || WebPose.supported;

  @override
  void didUpdateWidget(MirrorScreen old) {
    super.didUpdateWidget(old);
    if (!widget.active && old.active) _stopCamera();
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  /// Shows a message, if the screen is still up. Takes a lookup rather
  /// than text because it is often called after a wait, when the
  /// language can only be read once we know the screen is still there.
  void _say(String Function(S) message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message(context.s))));
  }

  Future<void> _startCamera() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _say((s) => s.noCamera);
        return;
      }
      final lens = cameras.firstWhere(
        (c) => c.lensDirection == _lens,
        orElse: () => cameras.first,
      );
      _canFlip = cameras.map((c) => c.lensDirection).toSet().length > 1;
      final controller = CameraController(
        lens,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: PoseTracker.supported
            ? PoseTracker.imageFormat
            : null,
      );
      await controller.initialize();
      if (!mounted || !widget.active) {
        await controller.dispose();
        return;
      }
      PoseTracker? tracker;
      if (PoseTracker.supported) {
        tracker = PoseTracker(controller);
        _poseSub = tracker.poses.listen((p) {
          if (mounted) setState(() => _pose = p);
        });
        await tracker.start();
      }
      if (WebPose.supported) {
        // In the browser the tracker watches the preview itself.
        _webPoseSub = WebPose.live().listen(_onWebPose);
      }
      setState(() {
        _camera = controller;
        _tracker = tracker;
        _photo = null;
        _pose = null;
        _poseImage = null;
      });
    } catch (e, stack) {
      // Shown to her as a short message; logged in full for debugging.
      debugPrint('Photo step failed: $e\n$stack');
      _say((s) => s.cameraFailed);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  /// A pose from the browser tracker. Each new pose is blended with the
  /// last one so pieces glide with her instead of jittering.
  void _onWebPose(TrackedPose? tracked) {
    if (!mounted || _camera == null) return;
    setState(() {
      _pose = _smoother.add(tracked?.pose, _clock.elapsed);
      _poseImage = tracked?.image ?? _poseImage;
    });
  }

  /// Turns to the other camera: the back one lets a friend hold the
  /// phone, or a shop mirror do the work.
  Future<void> _flipCamera() async {
    _lens = _lens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    await _stopCamera();
    await _startCamera();
  }

  /// Takes a still from the live camera and holds it, with the pieces
  /// placed on her as she stood, so she can look without holding a pose.
  Future<void> _freeze() async {
    final camera = _camera;
    if (camera == null) return;
    try {
      final shot = await camera.takePicture();
      await _showStill(await shot.readAsBytes());
    } catch (e, stack) {
      debugPrint('Photo step failed: $e\n$stack');
      _say((s) => s.cameraFailed);
    }
  }

  Future<void> _stopCamera() async {
    final camera = _camera, tracker = _tracker;
    _camera = null;
    _tracker = null;
    _pose = null;
    _poseImage = null;
    _smoother.reset();
    await _poseSub?.cancel();
    _poseSub = null;
    await _webPoseSub?.cancel();
    _webPoseSub = null;
    if (mounted) setState(() {});
    await tracker?.stop();
    await camera?.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;
      await _showStill(await file.readAsBytes());
    } catch (e, stack) {
      // Shown to her as a short message; logged in full for debugging.
      debugPrint('Photo step failed: $e\n$stack');
      _say((s) => s.photoUnreadable);
    }
  }

  /// Shows a still photo of her as the backdrop and finds her in it.
  Future<void> _showStill(Uint8List bytes) async {
    try {
      final photo = await processPhoto(bytes);
      await _stopCamera();
      if (!mounted) return;
      setState(() => _photo = photo.png);

      // Find her in the photo, so pieces land on her body by themselves.
      if (WebPose.supported) {
        final codec = await ui.instantiateImageCodec(photo.png);
        final image = (await codec.getNextFrame()).image;
        final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final tracked = await WebPose.onImage(
          raw!.buffer.asUint8List(),
          image.width,
          image.height,
        );
        image.dispose();
        if (mounted && _photo == photo.png) {
          setState(() {
            _pose = tracked?.pose;
            _poseImage = tracked?.image;
          });
        }
      }
    } catch (e, stack) {
      // Shown to her as a short message; logged in full for debugging.
      debugPrint('Photo step failed: $e\n$stack');
      _say((s) => s.photoUnreadable);
    }
  }

  /// Photographs a piece she doesn't own, asks what it is, and puts it on.
  Future<void> _addShopPiece() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;
      final photo = await processPhoto(await file.readAsBytes(), cutOut: true);
      if (!mounted) return;
      // What it is comes from the photo; nothing is asked.
      final category = photo.tags.category;
      ref
          .read(mirrorProvider.notifier)
          .addShopPiece(
            MirrorPiece.fromShop(
              id: 'shop-${DateTime.now().microsecondsSinceEpoch}',
              category: category,
              photo: photo,
            ),
          );
    } catch (e, stack) {
      // Shown to her as a short message; logged in full for debugging.
      debugPrint('Photo step failed: $e\n$stack');
      _say((s) => s.photoUnreadable);
    }
  }

  /// Adds a shop piece to her closet as it is, and takes it out of the
  /// shop tray.
  Future<void> _keep(MirrorPiece piece) async {
    await savePiece(
      ProviderScope.containerOf(context),
      piece.shopPhoto!,
      category: piece.category,
    );
    ref.read(mirrorProvider.notifier).removeShopPiece(piece.id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    final mirror = ref.watch(mirrorProvider);
    final closet = ref.watch(closetProvider);
    final camera = _camera;
    final wornShop = mirror.wearing.values.where((p) => p.isShop).firstOrNull;

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final size = box.biggest;
                final pose = _poseInBox(size);
                return ClipRect(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (camera != null)
                        _CameraBackdrop(camera)
                      else if (_photo != null)
                        Image.memory(_photo!, fit: BoxFit.cover)
                      else
                        ColoredBox(
                          color: c.surface,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40),
                              child: Text(
                                mirror.wearing.isEmpty
                                    ? context.s.mirrorHint
                                    : '',
                                style: t.bodyMedium,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      for (final slot in drawOrder)
                        if (mirror.wearing[slot] case final piece?)
                          _Sprite(
                            key: ValueKey(piece.id),
                            piece: piece,
                            box: size,
                            placement: pose == null
                                ? defaultPlacement(slot)
                                : placementOnBody(slot, pose, box: size),
                            adjustment:
                                mirror.adjustments[slot] ?? const Adjustment(),
                          ),
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: Column(
                          children: [
                            _RoundButton(
                              icon: camera == null
                                  ? Icons.videocam_outlined
                                  : Icons.videocam_off_outlined,
                              tooltip: camera == null
                                  ? context.s.cameraOn
                                  : context.s.cameraOff,
                              onPressed: _starting
                                  ? null
                                  : (camera == null
                                        ? _startCamera
                                        : _stopCamera),
                            ),
                            if (camera != null && _canFlip)
                              _RoundButton(
                                icon: Icons.cameraswitch_outlined,
                                tooltip: context.s.flipCamera,
                                onPressed: _starting ? null : _flipCamera,
                              ),
                            if (camera != null)
                              _RoundButton(
                                icon: Icons.pause_circle_outline,
                                tooltip: context.s.freeze,
                                onPressed: _freeze,
                              ),
                            _RoundButton(
                              icon: Icons.photo_outlined,
                              tooltip: context.s.usePhoto,
                              onPressed: _choosePhoto,
                            ),
                            if (mirror.wearing.isNotEmpty)
                              _RoundButton(
                                icon: Icons.layers_clear_outlined,
                                tooltip: context.s.takeAllOff,
                                onPressed: ref
                                    .read(mirrorProvider.notifier)
                                    .clear,
                              ),
                          ],
                        ),
                      ),
                      // Live tracking: say whether she is being followed,
                      // and how to be found when she isn't.
                      if (camera != null && _tracks)
                        PositionedDirectional(
                          top: 12,
                          start: 12,
                          end: 64,
                          child: Align(
                            alignment: AlignmentDirectional.topStart,
                            child: _TrackingChip(found: pose != null),
                          ),
                        ),
                      if (wornShop != null)
                        PositionedDirectional(
                          start: 12,
                          bottom: 12,
                          child: FilledButton.tonal(
                            onPressed: () => _keep(wornShop),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              backgroundColor: c.surface,
                              foregroundColor: c.ink,
                            ),
                            child: Text(context.s.addToCloset),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(height: 1, color: c.hairline),
          SizedBox(
            height: 108,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                _Tile(
                  selected: false,
                  onTap: _addShopPiece,
                  label: context.s.shopPhotoLabel,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        color: c.inkSoft,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(context.s.inShop, style: t.labelSmall),
                    ],
                  ),
                ),
                for (final p in mirror.shopPieces)
                  _Tile(
                    selected: mirror.isWearing(p.id),
                    onTap: () => ref.read(mirrorProvider.notifier).toggle(p),
                    label: context.s.shopPieceLabel(p.category),
                    child: Image.memory(p.shopImage!, fit: BoxFit.contain),
                  ),
                for (final item in closet)
                  _Tile(
                    selected: mirror.isWearing(item.id),
                    onTap: () => ref
                        .read(mirrorProvider.notifier)
                        .toggle(MirrorPiece.fromCloset(item)),
                    label: context.s.category(item.category),
                    child: PiecePhoto(id: item.id, contain: item.cutOut),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The tracked body, converted from camera-image fractions to fractions
  /// of the mirror box (the preview is scaled to cover the box).
  BodyPose? _poseInBox(Size box) {
    final pose = _pose, preview = _camera?.value.previewSize;
    if (pose == null) return null;
    // The browser tracker and photos report their own image size. The
    // phone camera reports its preview in landscape, and the mirror is
    // portrait, so that one is turned.
    final image =
        _poseImage ??
        (preview == null ? null : Size(preview.height, preview.width));
    if (image == null) return null;
    Offset map(Offset p) => coverMap(p, image, box);
    Offset? mapOr(Offset? p) => p == null ? null : map(p);
    return BodyPose(
      leftShoulder: map(pose.leftShoulder),
      rightShoulder: map(pose.rightShoulder),
      leftHip: map(pose.leftHip),
      rightHip: map(pose.rightHip),
      leftAnkle: mapOr(pose.leftAnkle),
      rightAnkle: mapOr(pose.rightAnkle),
      wrist: mapOr(pose.wrist),
    );
  }
}

class _CameraBackdrop extends StatelessWidget {
  const _CameraBackdrop(this.controller);

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final preview = controller.value.previewSize;
    if (preview == null) return const SizedBox.shrink();
    // Scale the preview to cover the mirror, cropping the overflow.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        // A phone reports its preview in landscape; a browser reports
        // the video as it is shown.
        width: kIsWeb ? preview.width : preview.height,
        height: kIsWeb ? preview.height : preview.width,
        child: CameraPreview(controller),
      ),
    );
  }
}

/// One piece on the mirror. Drag to move, pinch to resize.
class _Sprite extends ConsumerStatefulWidget {
  const _Sprite({
    super.key,
    required this.piece,
    required this.box,
    required this.placement,
    required this.adjustment,
  });

  final MirrorPiece piece;
  final Size box;
  final Placement placement;
  final Adjustment adjustment;

  @override
  ConsumerState<_Sprite> createState() => _SpriteState();
}

class _SpriteState extends ConsumerState<_Sprite> {
  double _lastScale = 1;

  @override
  Widget build(BuildContext context) {
    final piece = widget.piece, box = widget.box;
    final p = widget.placement, a = widget.adjustment;
    final width = p.width * box.width * a.scale;
    // The piece's own length at this width, then eased toward the
    // length her body offers it.
    final height = fittedHeight(
      width / piece.aspect,
      p.fitHeight == null ? null : p.fitHeight! * box.height * a.scale,
    );
    final bytes =
        piece.shopImage ?? ref.watch(closetPhotoProvider(piece.id)).value;

    return Positioned(
      left: (p.cx + a.dx) * box.width - width / 2,
      top: (p.top + a.dy) * box.height,
      width: width,
      height: height,
      child: Transform.rotate(
        angle: p.angle,
        alignment: Alignment.topCenter,
        child: Semantics(
        label: context.s.onMirrorLabel(piece.category),
        child: GestureDetector(
          onScaleStart: (_) => _lastScale = 1,
          onScaleUpdate: (d) {
            ref
                .read(mirrorProvider.notifier)
                .adjust(
                  piece.category,
                  dx: d.focalPointDelta.dx / box.width,
                  dy: d.focalPointDelta.dy / box.height,
                  scale: d.scale / _lastScale,
                );
            _lastScale = d.scale;
          },
          child: bytes == null
              ? const SizedBox.shrink()
              : Image.memory(
                  bytes,
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                ),
        ),
        ),
      ),
    );
  }
}

/// A small label over the live camera: "Following you" once her body is
/// found, or how to stand so it can be.
class _TrackingChip extends StatelessWidget {
  const _TrackingChip({required this.found});

  final bool found;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: found ? const Color(0xFF3E8E5A) : c.inkFaint,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              found ? context.s.following : context.s.stepBack,
              style: t.labelMedium!.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.ink,
          side: BorderSide(color: c.hairline),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.selected,
    required this.onTap,
    required this.label,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 64,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : c.hairline,
                width: selected ? 2 : 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
