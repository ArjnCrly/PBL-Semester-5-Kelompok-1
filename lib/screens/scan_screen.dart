import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/animated_press_button.dart';

enum ScanTarget { fruit, stem }

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.active,
    required this.onPhotoCaptured,
    required this.onPickGallery,
  });

  /// True ketika tab Scan sedang ditampilkan. Kamera hanya hidup saat aktif
  /// agar tidak ada instance kamera yang menumpuk di tab lain.
  final bool active;

  /// Dipanggil setelah tombol kamera berhasil mengambil foto.
  final Future<void> Function(XFile photo, ScanTarget target) onPhotoCaptured;

  /// Tombol galeri tetap memakai image_picker.
  final ValueChanged<ScanTarget> onPickGallery;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  ScanTarget _target = ScanTarget.stem;

  bool _initializing = false;
  bool _capturing = false;
  String? _errorMessage;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) _initCamera();
  }

  @override
  void didUpdateWidget(covariant ScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _initCamera();
    } else if (!widget.active && oldWidget.active) {
      _releaseCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed && widget.active) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Dispose tidak bisa di-await; controller dilepas tanpa menunggu.
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  bool get _isReady {
    final c = _controller;
    return c != null && c.value.isInitialized;
  }

  Future<void> _releaseCamera() async {
    final controller = _controller;
    _controller = null;
    if (mounted) setState(() {});
    if (controller != null) {
      await controller.dispose();
    }
  }

  Future<void> _initCamera() async {
    if (_initializing) return;
    _initializing = true;

    if (mounted) {
      setState(() {
        _errorMessage = null;
        _permissionDenied = false;
      });
    }

    CameraController? next;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Tidak ada kamera yang tersedia.');
      }
      final description = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      next = CameraController(
        description,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await next.initialize();

      if (!mounted || !widget.active) {
        await next.dispose();
        return;
      }

      // Lepas controller lama (jika ada) sebelum memasang yang baru agar
      // tidak ada dua kamera aktif sekaligus.
      final previous = _controller;
      _controller = next;
      next = null;
      await previous?.dispose();

      setState(() {
        _errorMessage = null;
        _permissionDenied = false;
      });
    } on CameraException catch (error) {
      await next?.dispose();
      if (!mounted) return;
      final denied = error.code == 'CameraAccessDenied' ||
          error.code == 'CameraAccessDeniedWithoutPrompt' ||
          error.code == 'CameraAccessRestricted';
      setState(() {
        _permissionDenied = denied;
        _errorMessage = denied
            ? 'Izin kamera belum diberikan. Berikan izin kamera untuk '
                'DragonCare, lalu coba lagi.'
            : 'Kamera tidak dapat dibuka (${error.code}).';
      });
    } catch (_) {
      await next?.dispose();
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Kamera tidak dapat dibuka pada perangkat ini.';
      });
    } finally {
      _initializing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _refreshCamera() async {
    if (_initializing) return;
    setState(() {
      _errorMessage = null;
      _permissionDenied = false;
    });
    await _releaseCamera();
    await _initCamera();
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _capturing) {
      return;
    }

    setState(() => _capturing = true);
    try {
      final photo = await controller.takePicture();
      await widget.onPhotoCaptured(photo, _target);
    } on CameraException catch (error) {
      if (mounted) _toast('Gagal mengambil foto (${error.code}).');
    } catch (_) {
      if (mounted) _toast('Gagal mengambil foto. Coba lagi.');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          _TargetToggle(
            value: _target,
            onChanged: (t) => setState(() => _target = t),
          ),
          const SizedBox(height: 12),
          Expanded(child: _buildCameraArea()),
          const SizedBox(height: 12),
          const _TipsCard(),
          const SizedBox(height: 14),
          SizedBox(
            height: 100,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.center,
                  child: _CaptureButton(
                    onTap: (_isReady && !_capturing) ? _capture : null,
                    busy: _capturing,
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _RefreshButton(
                    onTap: _initializing ? null : _refreshCamera,
                    busy: _initializing,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: _GalleryButton(
                    onTap: () => widget.onPickGallery(_target),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraArea() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_isReady)
            _CameraPreviewArea(controller: _controller!)
          else if (_errorMessage != null)
            _CameraErrorState(
              message: _errorMessage!,
              permissionDenied: _permissionDenied,
              onRetry: _refreshCamera,
            )
          else
            const _CameraLoadingState(),
          if (_errorMessage == null) ...[
            // Overlay desain tetap di atas preview kamera.
            CustomPaint(painter: _BracketPainter()),
            _FocusOverlay(target: _target),
            const _ScanHintBanner(),
          ],
        ],
      ),
    );
  }
}

class _CameraPreviewArea extends StatelessWidget {
  const _CameraPreviewArea({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final previewSize = controller.value.previewSize;
    // previewSize mengikuti orientasi sensor (landscape); aplikasi dikunci
    // portrait sehingga tinggi dan lebar ditukar agar tidak terdistorsi.
    final width = previewSize?.height ?? 9;
    final height = previewSize?.width ?? 16;

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: width,
          height: height,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _CameraLoadingState extends StatelessWidget {
  const _CameraLoadingState();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DcColors.container,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: DcColors.surface,
              ),
              padding: const EdgeInsets.all(18),
              child: const CircularProgressIndicator(
                strokeWidth: 3,
                color: DcColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Menyiapkan kamera...',
              style: dc(14, weight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              'Mohon tunggu sebentar',
              style: dc(12.5, color: DcColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraErrorState extends StatelessWidget {
  const _CameraErrorState({
    required this.message,
    required this.permissionDenied,
    required this.onRetry,
  });

  final String message;
  final bool permissionDenied;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DcColors.container,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: DcColors.pinkContainer,
                ),
                child: const Icon(
                  Icons.no_photography_outlined,
                  color: DcColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                permissionDenied ? 'Izin Kamera Diperlukan' : 'Kamera Tidak Tersedia',
                textAlign: TextAlign.center,
                style: dc(15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: dc(13, color: DcColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.photo_camera_rounded, size: 20),
                label: Text(
                  permissionDenied ? 'Minta Izin Kembali' : 'Coba Lagi',
                  style: dc(14, weight: FontWeight.w700, color: Colors.white),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: DcColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusOverlay extends StatelessWidget {
  const _FocusOverlay({required this.target});

  final ScanTarget target;

  @override
  Widget build(BuildContext context) {
    final focusLabel = target == ScanTarget.stem
        ? 'Fokus Batang Terkunci'
        : 'Fokus Buah Terkunci';
    return IgnorePointer(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x1AA53149),
                border: Border.all(
                  color: const Color(0xCCA53149),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.center_focus_weak_rounded,
                color: DcColors.primary,
                size: 30,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: const Color(0xE6FFFFFF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                focusLabel,
                style: dc(12, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanHintBanner extends StatelessWidget {
  const _ScanHintBanner();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      right: 24,
      bottom: 18,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xCC2A3040),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.center_focus_weak_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Arahkan kamera ke permukaan kulit yang memiliki bercak/rusak',
                  textAlign: TextAlign.center,
                  style: dc(
                    13,
                    weight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TargetToggle extends StatelessWidget {
  const _TargetToggle({required this.value, required this.onChanged});

  final ScanTarget value;
  final ValueChanged<ScanTarget> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: DcColors.container,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _option(ScanTarget.fruit, Icons.apple, 'Buah Naga'),
          _option(ScanTarget.stem, Icons.eco_outlined, 'Batang Buah Naga'),
        ],
      ),
    );
  }

  Widget _option(ScanTarget t, IconData icon, String label) {
    final active = value == t;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: active ? DcColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: active ? Colors.white : DcColors.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: dc(
                  14,
                  weight: FontWeight.w700,
                  color: active ? Colors.white : DcColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empat sudut bingkai bidik.
class _BracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = DcColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const m = 14.0; // jarak dari tepi
    const l = 26.0; // panjang garis sudut
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(m, m + l)
        ..lineTo(m, m)
        ..lineTo(m + l, m),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - m - l, m)
        ..lineTo(w - m, m)
        ..lineTo(w - m, m + l),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(m, h - m - l)
        ..lineTo(m, h - m)
        ..lineTo(m + l, h - m),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - m - l, h - m)
        ..lineTo(w - m, h - m)
        ..lineTo(w - m, h - m - l),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: DcColors.container,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: DcColors.pinkContainer,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: DcColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TIPS LAPANGAN OPTIMAL',
                  style: dc(
                    12,
                    weight: FontWeight.w800,
                    color: DcColors.primary,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cahaya cukup terang • Jarak bidik 15–25 cm • Hindari bayangan tangan',
                  style: dc(13.5, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.onTap, this.busy = false});

  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return AnimatedPress(
      onTap: onTap,
      scaleAmount: 0.90,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: onTap == null ? 0.55 : 1,
        child: Container(
          width: 100,
          height: 100,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0x2EA53149),
          ),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: DcColors.primary,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x40A53149),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    Icons.document_scanner_outlined,
                    color: Colors.white,
                    size: 34,
                  ),
          ),
        ),
      ),
    );
  }
}

class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.onTap, this.busy = false});

  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return AnimatedPress(
      onTap: onTap,
      scaleAmount: 0.90,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: DcColors.blueContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: DcColors.primary,
                ),
              )
            else
              const Icon(Icons.refresh_rounded, size: 24),
            const SizedBox(height: 2),
            Text('Refresh', style: dc(12, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _GalleryButton extends StatelessWidget {
  const _GalleryButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedPress(
      onTap: onTap,
      scaleAmount: 0.90,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: DcColors.blueContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.photo_library_outlined, size: 24),
            const SizedBox(height: 2),
            Text('Galeri', style: dc(12, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
