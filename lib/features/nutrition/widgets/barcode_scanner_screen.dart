import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/services/food_search_service.dart';

/// Full-screen barcode scanner.
///
/// The camera widget is NEVER rebuilt or disposed during the API call.
/// All lookup happens inside this screen; the caller receives a [FoodItem]
/// (or null on cancel / not-found).
///
/// Usage:
///   final food = await BarcodeScannerScreen.scan(context);
///   if (food != null) { /* go to QuantitySelectionScreen */ }
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  static Future<FoodItem?> scan(BuildContext context) {
    return Navigator.push<FoodItem>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
  }

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

enum _ScanState { scanning, fetching, notFound }

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  // Controller is created once and kept alive for the lifetime of this screen.
  final MobileScannerController _ctrl = MobileScannerController();

  _ScanState _state = _ScanState.scanning;

  // Guards against duplicate detection callbacks while the API call is running.
  bool _isProcessing = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    // Duplicate-scan guard — critical: must check before any async gap.
    if (_isProcessing) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.isEmpty) return;

    _isProcessing = true;
    HapticFeedback.mediumImpact();

    // Pause camera — widget is NOT rebuilt, just the stream is stopped.
    await _ctrl.stop();

    if (!mounted) return;
    setState(() => _state = _ScanState.fetching);

    // Lookup product. lookupBarcode has its own 2s+2s internal timeouts.
    FoodItem? food;
    try {
      food = await FoodSearchService.lookupBarcode(
        raw,
      ).timeout(const Duration(seconds: 5));
    } catch (_) {
      food = null;
    }

    if (!mounted) return;

    if (food != null) {
      // Return the food item to the caller directly.
      Navigator.pop(context, food);
    } else {
      // Show the "not found" panel — user can rescan or go back to search.
      setState(() => _state = _ScanState.notFound);
    }
  }

  Future<void> _rescan() async {
    _isProcessing = false;
    setState(() => _state = _ScanState.scanning);
    await _ctrl.start();
  }

  @override
  Widget build(BuildContext context) {
    final isFetching = _state == _ScanState.fetching;
    final isNotFound = _state == _ScanState.notFound;

    return Scaffold(
      backgroundColor: FixedColors.mediaBackground,
      appBar: AppBar(
        backgroundColor: FixedColors.mediaBackground,
        foregroundColor: FixedColors.mediaForeground,
        title: Text(
          isFetching ? 'Fetching food…' : 'Scan Barcode',
          style: const TextStyle(fontWeight: FontWeights.semibold),
        ),
        actions: [
          if (_state == _ScanState.scanning)
            IconButton(
              icon: const Icon(Icons.flash_on_rounded),
              onPressed: _ctrl.toggleTorch,
              tooltip: 'Toggle flash',
            ),
        ],
      ),
      body: Stack(
        children: [
          // ── Camera — stays alive throughout all states ──────────────────
          MobileScanner(controller: _ctrl, onDetect: _onDetect),

          // ── Viewfinder frame ────────────────────────────────────────────
          if (!isNotFound)
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 260,
                height: 160,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isFetching
                        ? FixedColors.mediaControl
                        : FixedColors.mediaForeground,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
              ),
            ),

          // ── "Scanning" hint ─────────────────────────────────────────────
          if (_state == _ScanState.scanning)
            const Positioned(
              bottom: 72,
              left: 0,
              right: 0,
              child: Text(
                'Point at a product barcode',
                textAlign: TextAlign.center,
                style: TextStyle(color: FixedColors.mediaForegroundMuted, fontSize: TypeScale.body),
              ),
            ),

          // ── "Fetching food…" overlay ─────────────────────────────────────
          if (isFetching)
            Container(
              color: FixedColors.mediaScrim,
              alignment: Alignment.center,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.s32,
                  vertical: Space.s32,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(Radii.lg),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: AppTheme.textSecondary,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: Space.s20),
                    Text('Fetching food…', style: AppTheme.text.subheading),
                    const SizedBox(height: Space.s4),
                    Text(
                      'Looking up product details',
                      style: AppTheme.text.bodySecondary,
                    ),
                  ],
                ),
              ),
            ),

          // ── "Not found" bottom panel ─────────────────────────────────────
          if (isNotFound)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {}, // absorb taps on dimmed background
                child: Container(
                  color: FixedColors.mediaScrim,
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(Space.s24, Space.s24, Space.s24, Space.s32),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(Radii.xxl),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Handle
                          Container(
                            width: 36,
                            height: 5,
                            decoration: BoxDecoration(
                              color: AppTheme.textDisabled,
                              borderRadius: BorderRadius.circular(Radii.pill),
                            ),
                          ),
                          const SizedBox(height: Space.s20),
                          Icon(
                            Icons.search_off_rounded,
                            color: AppTheme.textDisabled,
                            size: 44,
                          ),
                          const SizedBox(height: Space.s16),
                          Text(
                            'Product not found',
                            style: AppTheme.text.subheading.copyWith(
                              fontSize: TypeScale.titleLg,
                            ),
                          ),
                          const SizedBox(height: Space.s4),
                          Text(
                            "This product isn't in our database yet.\nYou can search by name or add it manually.",
                            textAlign: TextAlign.center,
                            style: AppTheme.text.bodySecondary.copyWith(
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: Space.s32),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => Navigator.pop(context, null),
                                  icon: const Icon(
                                    Icons.search_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Search by Name'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.textPrimary,
                                    side: BorderSide(color: AppTheme.border),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Space.s16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(Radii.md),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: Space.s12),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _rescan,
                                  icon: const Icon(
                                    Icons.qr_code_scanner_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Rescan'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accent,
                                    foregroundColor: AppTheme.onAccent,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Space.s16,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(Radii.md),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
