import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

/// Aksi yang dipilih pengguna di layar kamera.
enum ReceiptCameraAction { captured, gallery, manual, unavailable }

class ReceiptCameraResult {
  const ReceiptCameraResult(this.action, [this.path]);
  final ReceiptCameraAction action;
  final String? path;
}

/// Buka layar pemindai struk (kamera kustom). Mengembalikan null bila ditutup.
Future<ReceiptCameraResult?> openReceiptCamera(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push<ReceiptCameraResult>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const ReceiptCameraScreen(),
    ),
  );
}

class ReceiptCameraScreen extends StatefulWidget {
  const ReceiptCameraScreen({super.key});

  @override
  State<ReceiptCameraScreen> createState() => _ReceiptCameraScreenState();
}

class _ReceiptCameraScreenState extends State<ReceiptCameraScreen>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  late final AnimationController _scan;
  bool _torch = false;
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
      ..repeat(reverse: true);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.where((c) => c.lensDirection == CameraLensDirection.back);
      if (back.isEmpty) throw CameraException('no_camera', 'Kamera belakang tidak ditemukan');
      final controller = CameraController(
        back.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      try {
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (_) {}
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      // Izin ditolak / kamera tidak ada: kembali dan biarkan pemanggil memakai kamera sistem.
      if (mounted) Navigator.of(context).pop(const ReceiptCameraResult(ReceiptCameraAction.unavailable));
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setFlashMode(_torch ? FlashMode.off : FlashMode.torch);
      setState(() => _torch = !_torch);
    } catch (_) {}
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing || controller.value.isTakingPicture) return;
    setState(() => _capturing = true);
    try {
      if (_torch) await controller.setFlashMode(FlashMode.off);
      final file = await controller.takePicture();
      if (mounted) {
        Navigator.of(context).pop(ReceiptCameraResult(ReceiptCameraAction.captured, file.path));
      }
    } catch (_) {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _close(ReceiptCameraAction action) {
    Navigator.of(context).pop(ReceiptCameraResult(action));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final topPad = media.padding.top;
    final bottomPad = media.padding.bottom;

    // Bingkai mengikuti proporsi desain (286 x 456) dan menyesuaikan lebar layar.
    final frameW = (size.width - 104).clamp(220.0, 300.0);
    final frameH = frameW * 456 / 286;
    final controlsH = 150.0 + bottomPad;
    final frameTop = topPad + 128.0;

    return Scaffold(
      backgroundColor: const Color(0xFF030712),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Latar kamera
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF111827), Color(0xFF030712)],
              ),
            ),
          ),
          if (_controller != null) _Preview(controller: _controller!),
          // Gradasi atas-bawah (camera-noise)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.2, 0.72, 1],
                colors: [Color(0x9E020617), Color(0x00020617), Color(0x00020617), Color(0xCC020617)],
              ),
            ),
          ),
          // Bingkai pemindai
          Positioned(
            top: frameTop,
            left: (size.width - frameW) / 2,
            width: frameW,
            height: frameH,
            child: IgnorePointer(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: CustomPaint(painter: _CornerPainter())),
                  AnimatedBuilder(
                    animation: _scan,
                    builder: (context, _) {
                      final t = Curves.easeInOut.transform(_scan.value);
                      return Positioned(
                        left: 13,
                        right: 13,
                        top: 14 + (frameH - 28) * t,
                        child: Opacity(
                          opacity: 0.3 + 0.7 * t,
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.transparent, AppColors.indigoSoft, AppColors.income, Colors.transparent],
                              ),
                              boxShadow: [
                                BoxShadow(color: AppColors.primary.withValues(alpha: 0.9), blurRadius: 12),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          // Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(18, topPad + 12, 18, 22),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE0020617), Color(0x00020617)],
                ),
              ),
              child: Row(
                children: [
                  _GlassButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Tutup kamera',
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'SCAN STRUK',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.4,
                            color: AppColors.indigoSoft,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Pindai Struk Belanja',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  _GlassButton(
                    icon: _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    tooltip: 'Lampu kilat',
                    onTap: _toggleTorch,
                  ),
                ],
              ),
            ),
          ),
          // Teks bantuan
          Positioned(
            top: topPad + 78,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.income,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: AppColors.income, blurRadius: 8)],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Posisikan seluruh bagian struk di dalam bingkai',
                      style: TextStyle(fontSize: 11.5, color: Color(0xFFCBD5E1)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Pil deteksi otomatis
          Positioned(
            bottom: controlsH + 18,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.emeraldDark.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: AppColors.income.withValues(alpha: 0.24)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 13, color: AppColors.emeraldSoft),
                    SizedBox(width: 6),
                    Text(
                      'Deteksi otomatis aktif',
                      style: TextStyle(fontSize: 11, color: AppColors.emeraldSoft),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Kontrol bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: controlsH,
            child: Container(
              padding: EdgeInsets.fromLTRB(18, 10, 18, 22 + bottomPad),
              decoration: BoxDecoration(
                color: const Color(0xFF070C16).withValues(alpha: 0.88),
                border: Border(top: BorderSide(color: AppColors.textSecondary.withValues(alpha: 0.13))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SideControl(
                      label: 'Galeri',
                      onTap: () => _close(ReceiptCameraAction.gallery),
                      child: Container(
                        width: 46,
                        height: 46,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: AppColors.textMuted),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            gradient: const LinearGradient(
                              begin: Alignment.bottomLeft,
                              end: Alignment.topRight,
                              colors: [Color(0xFF334155), AppColors.primary, AppColors.income, AppColors.background],
                              stops: [0.0, 0.4, 0.62, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _Shutter(busy: _capturing, onTap: _controller == null ? null : _capture),
                  Expanded(
                    child: _SideControl(
                      label: 'Input Manual',
                      onTap: () => _close(ReceiptCameraAction.manual),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: AppColors.textMuted),
                        ),
                        child: const Icon(Icons.edit_outlined, size: 20, color: AppColors.indigoLight),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_controller == null)
            const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        ],
      ),
    );
  }
}

/// Pratinjau kamera mengisi layar (cover) tanpa terdistorsi.
class _Preview extends StatelessWidget {
  const _Preview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final ps = controller.value.previewSize;
    if (ps == null) return const SizedBox.shrink();
    // previewSize biasanya landscape (lebar > tinggi); kita pakai potret.
    final w = ps.width < ps.height ? ps.width : ps.height;
    final h = ps.width < ps.height ? ps.height : ps.width;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: w, height: h, child: CameraPreview(controller)),
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.background.withValues(alpha: 0.66),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.26)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Icon(icon, size: 21, color: const Color(0xFFE2E8F0)),
          ),
        ),
      ),
    );
  }
}

class _SideControl extends StatelessWidget {
  const _SideControl({required this.label, required this.child, required this.onTap});

  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          child,
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFCBD5E1)),
          ),
        ],
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.onTap, required this.busy});

  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Ambil foto',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 84,
          height: 84,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const SweepGradient(
              startAngle: 0.61,
              endAngle: 0.61 + 6.2832,
              colors: [AppColors.income, AppColors.primary, AppColors.income],
            ),
            boxShadow: [
              BoxShadow(color: AppColors.background.withValues(alpha: 0.9), spreadRadius: 5),
              BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 28, spreadRadius: 5),
            ],
          ),
          child: Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: busy ? 52 : 62,
              height: busy ? 52 : 62,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0), width: 3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Empat sudut bingkai berujung melengkung (radius 12, panjang 43, tebal 3) dengan cahaya indigo.
class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 43.0;
    const r = 12.0;
    final w = size.width;
    final h = size.height;

    final path = Path()
      // kiri-atas
      ..moveTo(0, len)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(len, 0)
      // kanan-atas
      ..moveTo(w - len, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, len)
      // kanan-bawah
      ..moveTo(w, h - len)
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(w - len, h)
      // kiri-bawah
      ..moveTo(len, h)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, h - len);

    final glow = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    final line = Paint()
      ..color = AppColors.indigoSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, glow);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
