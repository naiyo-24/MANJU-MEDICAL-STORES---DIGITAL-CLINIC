import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import '../../themes/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  VideoPlayerController? _controller;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
    // Fallback navigation in case video fails or stalls
    Future.delayed(const Duration(seconds: 5), _goToDashboard);
  }

  Future<void> _initVideo() async {
    try {
      final controller = VideoPlayerController.asset('assets/Loader.mp4');
      await controller.initialize();
      await controller.setVolume(0.0); // Required for Web autoplay
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(() {
        if (controller.value.isInitialized &&
            controller.value.position >= controller.value.duration &&
            controller.value.duration > Duration.zero) {
          _goToDashboard();
        }
      });
      setState(() => _controller = controller);
      await controller.play();
    } catch (_) {
      _goToDashboard();
    }
  }

  void _goToDashboard() {
    if (_navigated || !mounted) return;
    _navigated = true;
    context.go('/dashboard');
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: controller != null && controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              )
            : CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 3.5,
                strokeCap: StrokeCap.round,
              ),
      ),
    );
  }
}
