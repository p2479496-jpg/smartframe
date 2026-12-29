import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartFrame());
}

class SmartFrame extends StatelessWidget {
  const SmartFrame({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SmartFrame',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const CameraScreen(),
  );
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? controller;
  String? error;
  bool busy = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initialize();
  }

  Future<void> initialize() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('No hay cámaras disponibles');
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final next = CameraController(camera, ResolutionPreset.max,
          enableAudio: false);
      await next.initialize();
      await next.setFocusMode(FocusMode.auto);
      await next.setExposureMode(ExposureMode.auto);
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() {
        controller = next;
        error = null;
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        error = 'No se pudo abrir la cámara. Comprueba los permisos.\n$e';
        loading = false;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      final old = controller;
      controller = null;
      old?.dispose();
    } else if (state == AppLifecycleState.resumed &&
        controller == null && !loading) {
      setState(() => loading = true);
      initialize();
    }
  }

  Future<void> capture() async {
    final c = controller;
    if (c == null || !c.value.isInitialized || busy) return;
    setState(() => busy = true);
    try {
      final photo = await c.takePicture();
      await Gal.putImage(photo.path, album: 'SmartFrame');
      await HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto guardada en la galería')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo guardar: $e')));
      }
    } finally {
      if (mounted) {
  setState(() => busy = false);
}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
            ? Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(error!, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: () {
                    setState(() => loading = true);
                    initialize();
                  }, child: const Text('Reintentar')),
                ])))
            : Column(children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('SmartFrame', style: TextStyle(fontSize: 24,
                        fontWeight: FontWeight.bold)),
                      Icon(Icons.camera_alt_outlined),
                    ]),
                ),
                Expanded(child: Center(child: AspectRatio(
                  aspectRatio: 1 / c!.value.aspectRatio,
                  child: Stack(fit: StackFit.expand, children: [
                    CameraPreview(c),
                    const IgnorePointer(child: CustomPaint(painter: GridPainter())),
                    const Positioned(bottom: 20, left: 0, right: 0,
                      child: Text('Encuadra y pulsa para capturar',
                        textAlign: TextAlign.center,
                        style: TextStyle(shadows: [Shadow(blurRadius: 5)]))),
                  ]),
                ))),
                Padding(padding: const EdgeInsets.all(24),
                  child: GestureDetector(
                    onTap: busy ? null : capture,
                    child: Container(width: 80, height: 80,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4)),
                      child: Center(child: busy
                        ? const CircularProgressIndicator()
                        : Container(width: 62, height: 62,
                          decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle))),
                    ),
                  ),
                ),
              ]),
      ),
    );
  }
}

class GridPainter extends CustomPainter {
  const GridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white60..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      canvas.drawLine(Offset(size.width * i / 3, 0),
          Offset(size.width * i / 3, size.height), paint);
      canvas.drawLine(Offset(0, size.height * i / 3),
          Offset(size.width, size.height * i / 3), paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
