import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';
import 'package:fitme/features/nutrition/widgets/barcode_scanner_screen.dart';
import 'package:fitme/features/nutrition/widgets/smart_logger_sheet.dart';
import 'package:fitme/core/theme/app_theme.dart';

/// What the user asked for when leaving the scan page without a photo.
enum ScanExit { search, chat }

/// Full-screen camera for logging food from a photo. Also offers gallery,
/// barcode, and shortcuts to Search and Chat.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  /// Opens the scan page. Returns a [ScanExit] if the user tapped Search or
  /// Chat, so the shell can switch tabs.
  static Future<ScanExit?> open(BuildContext context) {
    return Navigator.of(context).push<ScanExit>(
      MaterialPageRoute(builder: (_) => const ScanScreen()),
    );
  }

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    super.dispose();
  }

  // Release the camera when the app goes to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed && _camera == null) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _error = 'No camera found.');
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _error = null;
      });
    } on CameraException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.code == 'CameraAccessDenied'
              ? 'Camera access is off. Allow it in system settings, or use the gallery.'
              : "Couldn't start the camera.",
        );
      }
    }
  }

  Future<void> _releaseCamera() async {
    final c = _camera;
    if (c == null) return;
    setState(() => _camera = null);
    await c.dispose();
  }

  Future<bool> _ensureAiKey() async {
    if (AiKeyService.hasKey) return true;
    final saved = await AiKeyScreen.open(context);
    return saved;
  }

  Future<void> _identify(String path) async {
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SmartLoggerScreen(initialImagePath: path),
      ),
    );
  }

  Future<void> _capture() async {
    final c = _camera;
    if (c == null || !c.value.isInitialized || _busy) return;
    if (!await _ensureAiKey()) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    try {
      final shot = await c.takePicture();
      await _identify(shot.path);
    } on CameraException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't take the photo. Try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _gallery() async {
    if (!await _ensureAiKey()) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null) await _identify(picked.path);
  }

  Future<void> _barcode() async {
    // The barcode scanner needs the camera to itself.
    await _releaseCamera();
    if (!mounted) return;
    final food = await BarcodeScannerScreen.scan(context);
    if (!mounted) return;
    if (food != null) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => QuantitySelectionScreen(baseFood: food),
        ),
      );
    } else {
      _initCamera();
    }
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return Scaffold(
      backgroundColor: FixedColors.mediaBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (camera != null && camera.value.isInitialized)
            Center(child: CameraPreview(camera))
          else
            Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.s32),
                child: _error == null
                    ? const CircularProgressIndicator(color: FixedColors.mediaForeground)
                    : Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: FixedColors.mediaForegroundMuted),
                      ),
              ),
            ),

          // Top bar
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.s8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded, color: FixedColors.mediaForeground),
                      tooltip: 'Close',
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _barcode,
                      icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: FixedColors.mediaForeground,
                      ),
                      tooltip: 'Scan barcode',
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom controls
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: Space.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Point at your plate',
                      style: TextStyle(color: FixedColors.mediaForegroundMuted, fontSize: TypeScale.bodySm),
                    ),
                    const SizedBox(height: Space.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _RoundAction(
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          onTap: _gallery,
                        ),
                        GestureDetector(
                          onTap: _capture,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: FixedColors.mediaForeground, width: 4),
                            ),
                            padding: const EdgeInsets.all(5),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _busy ? FixedColors.mediaForegroundMuted : FixedColors.mediaForeground,
                              ),
                            ),
                          ),
                        ),
                        _RoundAction(
                          icon: Icons.search_rounded,
                          label: 'Search',
                          onTap: () => Navigator.pop(context, ScanExit.search),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.s12),
                    TextButton.icon(
                      onPressed: () => Navigator.pop(context, ScanExit.chat),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: FixedColors.mediaForegroundMuted,
                        size: 18,
                      ),
                      label: const Text(
                        'Describe it in chat instead',
                        style: TextStyle(color: FixedColors.mediaForegroundMuted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: FixedColors.mediaControl,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: FixedColors.mediaForeground),
          ),
          const SizedBox(height: Space.s4),
          Text(label, style: const TextStyle(color: FixedColors.mediaForeground, fontSize: TypeScale.label)),
        ],
      ),
    );
  }
}
