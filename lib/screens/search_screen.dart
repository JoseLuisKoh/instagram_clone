import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:instagram_clone/screens/profile_screen.dart';
import 'package:instagram_clone/widgets/post_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    super.dispose();
    _searchController.dispose();
  }

  String _getThumbnailUrl(String url, bool isVideo) {
    if (isVideo && url.contains('/video/upload/')) {
      return url.replaceAll(
        RegExp(r'\.(mp4|mov|webm|avi)$', caseSensitive: false),
        '.jpg',
      );
    }
    return url;
  }

  void _openPostDetail(Map<String, dynamic> postData) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: const Color(0xFF14191D),
          appBar: AppBar(
            backgroundColor: const Color(0xFF14191D),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text(
              'Explorar',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          body: SingleChildScrollView(
            child: PostCard(snap: postData),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSearching = _searchQuery.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF14191D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14191D),
        elevation: 0,
        titleSpacing: 16,
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF1C2329),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF3A444D),
              width: 1.1,
            ),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            cursorColor: Colors.white,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Buscar usuarios...',
              hintStyle: const TextStyle(
                color: Color(0xFF9EA6AE),
                fontSize: 15,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: Color(0xFF9EA6AE),
                size: 20,
              ),
              suffixIcon: isSearching
                  ? IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFF9EA6AE),
                        size: 18,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
      ),
      body: isSearching
          ? FutureBuilder<QuerySnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .where(
                    'username',
                    isGreaterThanOrEqualTo: _searchQuery.trim(),
                  )
                  .where(
                    'username',
                    isLessThanOrEqualTo: '${_searchQuery.trim()}\uf8ff',
                  )
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF0064E0)),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No se encontraron usuarios',
                      style: TextStyle(color: Color(0xFF9EA6AE), fontSize: 15),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => const Divider(
                    color: Color(0xFF232B32),
                    height: 1,
                    indent: 72,
                  ),
                  itemBuilder: (context, index) {
                    final userData =
                        docs[index].data() as Map<String, dynamic>? ?? {};
                    final String photoUrl = userData['photoUrl'] ?? '';
                    final String bio = userData['bio'] ?? '';

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => ProfileScreen(
                            uid: userData['uid'],
                          ),
                        ),
                      ),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFF2C353D),
                        backgroundImage: photoUrl.isNotEmpty
                            ? NetworkImage(photoUrl)
                            : null,
                        child: photoUrl.isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 22,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      title: Text(
                        userData['username'] ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      subtitle: bio.isNotEmpty
                          ? Text(
                              bio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9EA6AE),
                                fontSize: 13,
                              ),
                            )
                          : null,
                    );
                  },
                );
              },
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .orderBy('datePublished', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF0064E0)),
                  );
                }

                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aún no hay publicaciones para explorar',
                      style: TextStyle(color: Color(0xFF9EA6AE), fontSize: 15),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.only(top: 4),
                  itemCount: docs.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                    childAspectRatio: 1,
                  ),
                  itemBuilder: (context, index) {
                    final postData =
                        docs[index].data() as Map<String, dynamic>? ?? {};
                    final String postUrl =
                        postData['postUrl']?.toString() ?? '';
                    final bool isVideo = postData['isVideo'] == true ||
                        postUrl.toLowerCase().endsWith('.mp4');
                    final String thumbUrl = _getThumbnailUrl(postUrl, isVideo);

                    return GestureDetector(
                      onTap: () => _openPostDetail(postData),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            color: const Color(0xFF1C2329),
                            child: Image.network(
                              thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFF9EA6AE),
                              ),
                            ),
                          ),
                          if (isVideo)
                            const Positioned(
                              top: 6,
                              right: 6,
                              child: Icon(
                                Icons.play_circle_fill,
                                color: Colors.white,
                                size: 20,
                                shadows: [
                                  Shadow(
                                    blurRadius: 4,
                                    color: Colors.black54,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}