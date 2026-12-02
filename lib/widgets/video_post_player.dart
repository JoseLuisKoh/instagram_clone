import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoPostPlayer extends StatefulWidget {
  final String videoUrl;
  const VideoPostPlayer({super.key, required this.videoUrl});

  @override
  State<VideoPostPlayer> createState() => _VideoPostPlayerState();
}

class _VideoPostPlayerState extends State<VideoPostPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _isMuted = true;
  String? _errorMessage;

  String _getWebCompatibleUrl(String url) {
    if (url.contains('res.cloudinary.com') && url.contains('/video/upload/')) {
      return url.replaceFirst(
        '/video/upload/',
        '/video/upload/f_mp4,vc_h264,ac_aac/',
      );
    }
    return url;
  }

  @override
  void initState() {
    super.initState();
    final playableUrl = _getWebCompatibleUrl(widget.videoUrl);
    _controller = VideoPlayerController.networkUrl(Uri.parse(playableUrl))
      ..initialize().then((_) {
        if (!mounted) return;
        _controller.setLooping(true);
        _controller.setVolume(0);
        _controller.play();
        setState(() {
          _isInitialized = true;
        });
      }).catchError((error) {
        if (!mounted) return;
        setState(() {
          _errorMessage = error.toString();
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    if (!_isInitialized) return;
    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      await _controller.play();
    }
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _toggleMute() async {
    if (!_isInitialized) return;
    _isMuted = !_isMuted;
    await _controller.setVolume(_isMuted ? 0 : 1);
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.35,
        width: double.infinity,
        color: Colors.grey[900],
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 36),
            const SizedBox(height: 8),
            Text(
              'Error al cargar video:\n$_errorMessage',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      );
    }

    if (!_isInitialized) {
      return SizedBox(
        height: MediaQuery.of(context).size.height * 0.45,
        width: double.infinity,
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final bool isPlaying = _controller.value.isPlaying;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.55,
      ),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          // 1. Video con IgnorePointer para que el <video> HTML en Web no robe el clic
          Center(
            child: AspectRatio(
              aspectRatio: _controller.value.aspectRatio,
              child: IgnorePointer(
                child: VideoPlayer(_controller),
              ),
            ),
          ),

          // 2. Capa táctil transparente encima de todo el video para pausar/reanudar con 1 clic
          Positioned.fill(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _togglePlayPause,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: isPlaying ? 0.0 : 1.0,
                  child: const Center(
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.black54,
                      child: Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Botón de silencio/sonido en esquina inferior derecha
          Padding(
            padding: const EdgeInsets.all(10),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _toggleMute,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.black54,
                  child: Icon(
                    _isMuted ? Icons.volume_off : Icons.volume_up,
                    color: Colors.white,
                    size: 18,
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