import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:instagram_clone/models/user.dart';
import 'package:instagram_clone/providers/user_provider.dart';
import 'package:instagram_clone/resources/firestore_methods.dart';
import 'package:instagram_clone/utils/utils.dart';
import 'package:provider/provider.dart';

class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  Uint8List? _file;
  bool _isVideo = false;
  String? _videoFileName;
  final TextEditingController _descriptionController = TextEditingController();
  bool _isLoading = false;

  Future<void> _pickPhoto(ImageSource source) async {
    final Uint8List? file = await pickImage(source);
    if (file != null && mounted) {
      setState(() {
        _file = file;
        _isVideo = false;
        _videoFileName = null;
      });
    }
  }

  Future<void> _pickVideo(ImageSource source) async {
    final XFile? video = await ImagePicker().pickVideo(source: source);
    if (video != null) {
      final Uint8List bytes = await video.readAsBytes();
      if (mounted) {
        setState(() {
          _file = bytes;
          _isVideo = true;
          _videoFileName = video.name;
        });
      }
    }
  }

  void postMedia(
    String uid,
    String username,
    String profImage,
  ) async {
    setState(() {
      _isLoading = true;
    });
    try {
      String res = await FirestoreMethods().uploadPost(
        _descriptionController.text,
        _file!,
        uid,
        username,
        profImage,
        isVideo: _isVideo,
      );

      if (res == "success") {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          showSnackBar('¡Publicado!', context);
        }
        clearMedia();
        _descriptionController.clear();
      } else {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          showSnackBar(res, context);
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        showSnackBar(e.toString(), context);
      }
    }
  }

  void clearMedia() {
    setState(() {
      _file = null;
      _isVideo = false;
      _videoFileName = null;
    });
  }

  @override
  void dispose() {
    super.dispose();
    _descriptionController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final User user = Provider.of<UserProvider>(context).getUser;

    // Vista 1: Selector moderno cuando aún no hay archivo elegido
    if (_file == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF14191D),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14191D),
          elevation: 0,
          title: const Text(
            'Nueva publicación',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 19,
            ),
          ),
          centerTitle: false,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 36,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C2329),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xFF3A444D),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Ícono degradado estilo Instagram
                    Container(
                      width: 78,
                      height: 78,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                          colors: [
                            Color(0xFFFEDA75),
                            Color(0xFFFA7E1E),
                            Color(0xFFD62976),
                            Color(0xFF962FBF),
                            Color(0xFF4F5BD5),
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.add_photo_alternate_outlined,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Comparte tus momentos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Sube una foto o un video corto desde tu galería o captúralo al instante.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF9EA6AE),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Botón principal: Foto de galería
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => _pickPhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 20),
                        label: const Text(
                          'Seleccionar foto',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0064E0),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Fila de accesos rápidos: Video y Cámara
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => _pickVideo(ImageSource.gallery),
                              icon: const Icon(Icons.videocam_outlined, size: 20),
                              label: const Text(
                                'Video',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF4599FF),
                                side: const BorderSide(
                                  color: Color(0xFF0064E0),
                                  width: 1.3,
                                ),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () => _pickPhoto(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt_outlined, size: 19),
                              label: const Text(
                                'Cámara',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFD0D5DD),
                                side: const BorderSide(
                                  color: Color(0xFF3A444D),
                                  width: 1.3,
                                ),
                                shape: const StadiumBorder(),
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
      );
    }

    // Vista 2: Compositor con vista previa del medio elegido
    return Scaffold(
      backgroundColor: const Color(0xFF14191D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14191D),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: _isLoading ? null : clearMedia,
        ),
        title: const Text(
          'Nueva publicación',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            child: ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : () => postMedia(
                        user.uid,
                        user.username,
                        user.photoUrl,
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0064E0),
                disabledBackgroundColor:
                    const Color(0xFF0064E0).withOpacity(0.5),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              child: const Text(
                'Compartir',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isLoading)
                  const LinearProgressIndicator(
                    color: Color(0xFF0064E0),
                    backgroundColor: Color(0xFF1C2329),
                  ),

                // Vista previa grande de la imagen o tarjeta de video
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: 280,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C2329),
                        border: Border.all(
                          color: const Color(0xFF3A444D),
                          width: 1.2,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: _isVideo
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CircleAvatar(
                                  radius: 32,
                                  backgroundColor: Color(0xFF0064E0),
                                  child: Icon(
                                    Icons.videocam,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Video listo para publicar',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (_videoFileName != null) ...[
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20),
                                    child: Text(
                                      _videoFileName!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF9EA6AE),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Image.memory(
                              _file!,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                ),

                // Campo de pie de foto con avatar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C2329),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFF3A444D),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.grey[800],
                          backgroundImage: user.photoUrl.isNotEmpty
                              ? NetworkImage(user.photoUrl)
                              : null,
                          child: user.photoUrl.isEmpty
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _descriptionController,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),
                            cursorColor: Colors.white,
                            decoration: const InputDecoration(
                              hintText: 'Escribe una descripción...',
                              hintStyle: TextStyle(
                                color: Color(0xFF9EA6AE),
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            maxLines: 5,
                            minLines: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}