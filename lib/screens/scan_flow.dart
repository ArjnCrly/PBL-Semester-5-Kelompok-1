import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/diagnosis.dart';
import '../services/api_service.dart';
import '../state/history_store.dart';
import '../theme/app_theme.dart';
import '../widgets/non_dragon_dialog.dart';
import '../widgets/save_success_dialog.dart';
import 'analysis_screen.dart';
import 'scan_screen.dart';

/// Mengatur alur tab Scan: kamera live/galeri -> API prediksi -> hasil.
class ScanFlow extends StatefulWidget {
  const ScanFlow({
    super.key,
    required this.onOpenHistory,
    this.active = true,
  });

  final VoidCallback onOpenHistory;

  /// True ketika tab Scan sedang ditampilkan (mengontrol live camera).
  final bool active;

  @override
  State<ScanFlow> createState() => _ScanFlowState();
}

class _ScanFlowState extends State<ScanFlow> {
  final ImagePicker _picker = ImagePicker();
  final ApiService _api = ApiService();

  Diagnosis? _result;
  bool _loading = false;

  /// Mencegah satu hasil scan tersimpan dua kali di riwayat.
  bool _savedToHistory = false;

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }

  String _organFor(ScanTarget target) =>
      target == ScanTarget.fruit ? 'buah' : 'batang';

  /// Foto dari live camera (file sementara hasil CameraController.takePicture).
  Future<void> _handleCapturedPhoto(XFile photo, ScanTarget target) async {
    if (_loading) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    await _predict(
      bytes: bytes,
      filename: photo.name,
      imagePath: photo.path,
      target: target,
    );
  }

  Future<void> _pickFromGallery(ScanTarget target) async {
    if (_loading) return;

    final XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
    } catch (_) {
      if (mounted) _toast('Tidak dapat membuka galeri.');
      return;
    }
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    await _predict(
      bytes: bytes,
      filename: picked.name,
      imagePath: picked.path,
      target: target,
    );
  }

  Future<void> _predict({
    required Uint8List bytes,
    required String filename,
    required String imagePath,
    required ScanTarget target,
  }) async {
    setState(() => _loading = true);
    try {
      final result = await _api.predict(
        imageBytes: bytes,
        filename: filename,
        organ: _organFor(target),
      );
      if (!mounted) return;
      final diagnosis = Diagnosis.fromPrediction(
        result,
        imageBytes: bytes,
        imagePath: imagePath,
      );
      // Simpan otomatis agar hasil scan sebelumnya tetap ada di Riwayat
      // meskipun pengguna langsung melakukan scan ulang.
      await HistoryStore.instance.addFromDiagnosis(diagnosis);
      if (!mounted) return;
      setState(() {
        _savedToHistory = true;
        _result = diagnosis;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'NOT_DRAGON_FRUIT') {
        await showNonDragonDialog(context, message: error.message);
      } else {
        _toast(friendlyApiErrorMessage(error));
      }
    } catch (_) {
      if (!mounted) return;
      _toast('Terjadi kesalahan saat memproses gambar.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final d = _result;
    if (d == null) return;
    if (!_savedToHistory) {
      await HistoryStore.instance.addFromDiagnosis(d);
      _savedToHistory = true;
      if (!mounted) return;
    }
    final action = await showSaveSuccessDialog(context, d);
    if (!mounted) return;
    setState(() => _result = null);
    _savedToHistory = false;
    if (action == SaveDialogAction.openHistory) widget.onOpenHistory();
  }

  /// Kembali ke kamera untuk memindai objek berikutnya.
  void _scanAgain() {
    setState(() {
      _result = null;
      _savedToHistory = false;
    });
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final d = _result;

    final Widget content = d == null
        ? ScanScreen(
            active: widget.active,
            onPhotoCaptured: _handleCapturedPhoto,
            onPickGallery: _pickFromGallery,
          )
        : AnalysisScreen(
            diagnosis: d,
            onSave: _save,
            onScanAgain: _scanAgain,
            // Layar tujuan belum ada di desain; hubungkan saat sudah tersedia.
            onShare: () => _toast('Fitur bagikan belum tersambung.'),
            onCorrect: () => _toast('Layar koreksi manual belum tersedia.'),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        content,
        if (_loading) const _PredictionLoadingOverlay(),
      ],
    );
  }
}

class _PredictionLoadingOverlay extends StatelessWidget {
  const _PredictionLoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0x66141B2C),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: DcColors.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x29141B2C),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: DcColors.primary),
              const SizedBox(height: 16),
              Text(
                'Menganalisis gambar...',
                style: dc(15, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Model AI sedang memproses foto Anda.',
                textAlign: TextAlign.center,
                style: dc(13, color: DcColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Memetakan [ApiException] menjadi pesan ramah pengguna (dibedakan untuk Web/CORS).
String friendlyApiErrorMessage(ApiException error, {bool isWeb = kIsWeb}) {
  switch (error.code) {
    case 'CONNECTION_ERROR':
      if (isWeb) {
        return 'Gagal terhubung ke backend. Pastikan server berjalan dan CORS aktif untuk origin web ini.';
      }
      return 'Backend tidak aktif. Jalankan server backend dan periksa alamat API.';
    case 'TIMEOUT':
      return 'Waktu permintaan habis. Periksa koneksi lalu coba lagi.';
    case 'MODEL_NOT_LOADED':
      return 'Model di backend belum siap. Periksa log backend.';
    case 'NOT_DRAGON_FRUIT':
      return 'Objek bukan batang atau buah naga. Pastikan foto jelas ke tanaman.';
    case 'NO_IMAGE':
      return 'Berkas foto tidak valid. Coba ambil ulang atau pilih dari galeri.';
    case 'INVALID_IMAGE':
    case 'UNSUPPORTED_FORMAT':
    case 'EMPTY_FILE':
      return 'Gambar tidak valid atau formatnya tidak didukung.';
    case 'INVALID_ORGAN':
      return 'Jenis tanaman tidak dikenali oleh backend.';
    default:
      return error.message;
  }
}
