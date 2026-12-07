import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/run_record.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/permission_explainer_sheet.dart';
import 'stats_card_screen.dart';

/// In-app camera screen with camera flip and gallery fallback, leading straight
/// into the full-screen Stats Card overlay.
class RunCameraScreen extends StatefulWidget {
  const RunCameraScreen({super.key, required this.run});

  final RunRecord run;

  @override
  State<RunCameraScreen> createState() => _RunCameraScreenState();
}

class _RunCameraScreenState extends State<RunCameraScreen>
    with WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();

  List<CameraDescription> _cameras = const [];
  CameraController? _controller;
  int _cameraIndex = 0;
  bool _initializing = true;
  bool _capturing = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameraFlow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _setupController(_cameras[_cameraIndex]);
    }
  }

  Future<void> _initCameraFlow() async {
    var camStatus = await Permission.camera.status;
    if (!camStatus.isGranted) {
      if (!mounted) return;
      final allow = await PermissionExplainerSheet.show(
        context,
        icon: Icons.camera_alt_rounded,
        title: 'Allow camera access',
        description:
            'Use your camera to snap a post-run photo and overlay your ENMA stats, or pick a photo from your gallery.',
        primaryLabel: 'Allow Camera',
        secondaryLabel: 'Use Gallery Instead',
      );
      if (!allow) {
        setState(() {
          _initializing = false;
          _cameraError = 'Camera permission skipped. Pick a photo from gallery.';
        });
        return;
      }
      camStatus = await Permission.camera.request();
    }

    if (!camStatus.isGranted) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _cameraError = camStatus.isPermanentlyDenied
            ? 'Camera permission denied permanently. Enable it in Settings or pick from gallery.'
            : 'Camera access denied. You can still pick a photo from gallery.';
      });
      return;
    }

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _initializing = false;
          _cameraError = 'No camera detected on this device.';
        });
        return;
      }
      await _setupController(_cameras[_cameraIndex]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _cameraError = 'Could not open camera: $e';
      });
    }
  }

  Future<void> _setupController(CameraDescription camera) async {
    final prev = _controller;
    final next = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _controller = next;
    await prev?.dispose();

    try {
      await next.initialize();
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _cameraError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _cameraError = 'Camera failed to initialize: $e';
      });
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2 || _capturing) return;
    HapticFeedback.selectionClick();
    setState(() {
      _initializing = true;
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    });
    await _setupController(_cameras[_cameraIndex]);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _capturing) {
      return;
    }

    setState(() => _capturing = true);
    HapticFeedback.heavyImpact();

    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      await _openStatsCard(file.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Capture failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    HapticFeedback.selectionClick();
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 95,
      );
      if (picked == null || !mounted) return;
      await _openStatsCard(picked.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gallery error: $e')),
      );
    }
  }

  Future<void> _openStatsCard(String imagePath) async {
    final retake = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => StatsCardScreen(
          run: widget.run,
          imagePath: imagePath,
        ),
      ),
    );
    if (retake != true && mounted) {
      Navigator.of(context).pop(imagePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null &&
        controller.value.isInitialized &&
        _cameraError == null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              Center(child: CameraPreview(controller))
            else if (_initializing)
              const Center(
                child: CircularProgressIndicator(color: EnmaColors.accent),
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.no_photography_rounded,
                        color: Colors.white54,
                        size: 52,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _cameraError ?? 'Camera unavailable',
                        style: EnmaTypography.body(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _pickFromGallery,
                        icon: const Icon(Icons.photo_library_rounded),
                        label: const Text('Choose from Gallery'),
                      ),
                    ],
                  ),
                ),
              ),

            // Top bar
            Positioned(
              top: 10,
              left: 14,
              right: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ),
                  if (_cameras.length > 1)
                    Material(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Flip camera',
                        onPressed: _flipCamera,
                        icon: const Icon(
                          Icons.cameraswitch_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom shutter + gallery bar
            Positioned(
              left: 24,
              right: 24,
              bottom: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Gallery',
                      iconSize: 28,
                      padding: const EdgeInsets.all(14),
                      onPressed: _pickFromGallery,
                      icon: const Icon(
                        Icons.photo_library_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: ready ? _capturePhoto : null,
                    child: Container(
                      width: 78,
                      height: 78,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ready ? EnmaColors.accent : Colors.white30,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 56),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
