import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:instagram_clone/models/post.dart';
import 'package:instagram_clone/resources/storage_methods.dart';
import 'package:uuid/uuid.dart';

class FirestoreMethods {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Subir publicación (imagen o video)
  Future<String> uploadPost(
    String description,
    Uint8List file,
    String uid,
    String username,
    String profImage, {
    bool isVideo = false,
  }) async {
    String res = "Some error occurred";
    try {
      String mediaUrl = isVideo
          ? await StorageMethods().uploadVideoToStorage('posts', file)
          : await StorageMethods().uploadImageToStorage('posts', file, true);

      String postId = const Uuid().v1();

      Post post = Post(
        description: description,
        uid: uid,
        username: username,
        postId: postId,
        datePublished: DateTime.now(),
        postUrl: mediaUrl,
        profImage: profImage,
        likes: [],
      );

      final Map<String, dynamic> postData = post.toJson();
      postData['isVideo'] = isVideo;

      await _firestore.collection('posts').doc(postId).set(postData);
      res = "success";
    } catch (err) {
      res = err.toString();
    }
    return res;
  }

  // Guardar notificación en Firestore (solo si quien reacciona no es el dueño)
  Future<void> addNotification({
    required String ownerUid,
    required String senderUid,
    required String senderUsername,
    required String senderProfImage,
    required String postId,
    required String postUrl,
    required String type, // 'like', 'comment', 'message' o 'follow'
    String commentText = '',
  }) async {
    try {
      if (ownerUid == senderUid) return;

      String notifId = const Uuid().v1();
      await _firestore.collection('notifications').doc(notifId).set({
        'notifId': notifId,
        'ownerUid': ownerUid,
        'senderUid': senderUid,
        'senderUsername': senderUsername,
        'senderProfImage': senderProfImage,
        'postId': postId,
        'postUrl': postUrl,
        'type': type,
        'commentText': commentText,
        'datePublished': DateTime.now(),
      });
    } catch (e) {
      print(e.toString());
    }
  }

  // Dar o quitar Like a una publicación + Notificación
  Future<void> likePost(String postId, String uid, List likes) async {
    try {
      if (likes.contains(uid)) {
        await _firestore.collection('posts').doc(postId).update({
          'likes': FieldValue.arrayRemove([uid]),
        });
      } else {
        await _firestore.collection('posts').doc(postId).update({
          'likes': FieldValue.arrayUnion([uid]),
        });

        DocumentSnapshot postSnap =
            await _firestore.collection('posts').doc(postId).get();
        DocumentSnapshot userSnap =
            await _firestore.collection('users').doc(uid).get();

        if (postSnap.exists && userSnap.exists) {
          final postData = postSnap.data() as Map<String, dynamic>;
          final userData = userSnap.data() as Map<String, dynamic>;

          await addNotification(
            ownerUid: postData['uid'],
            senderUid: uid,
            senderUsername: userData['username'],
            senderProfImage: userData['photoUrl'],
            postId: postId,
            postUrl: postData['postUrl'],
            type: 'like',
          );
        }
      }
    } catch (err) {
      print(err.toString());
    }
  }

  // Guardar o quitar publicación de Guardados del usuario
  Future<void> savePost(String postId, String uid, List savedPosts) async {
    try {
      if (savedPosts.contains(postId)) {
        await _firestore.collection('users').doc(uid).set({
          'savedPosts': FieldValue.arrayRemove([postId]),
        }, SetOptions(merge: true));
      } else {
        await _firestore.collection('users').doc(uid).set({
          'savedPosts': FieldValue.arrayUnion([postId]),
        }, SetOptions(merge: true));
      }
    } catch (err) {
      print(err.toString());
    }
  }

  // Publicar comentario + Notificación
  Future<String> postComment(
    String postId,
    String text,
    String uid,
    String name,
    String profilePic,
  ) async {
    String res = "Some error occurred";
    try {
      if (text.isNotEmpty) {
        String commentId = const Uuid().v1();
        await _firestore
            .collection('posts')
            .doc(postId)
            .collection('comments')
            .doc(commentId)
            .set({
          'profilePic': profilePic,
          'name': name,
          'uid': uid,
          'text': text,
          'commentId': commentId,
          'datePublished': DateTime.now(),
        });

        DocumentSnapshot postSnap =
            await _firestore.collection('posts').doc(postId).get();

        if (postSnap.exists) {
          final postData = postSnap.data() as Map<String, dynamic>;

          await addNotification(
            ownerUid: postData['uid'],
            senderUid: uid,
            senderUsername: name,
            senderProfImage: profilePic,
            postId: postId,
            postUrl: postData['postUrl'],
            type: 'comment',
            commentText: text,
          );
        }

        res = 'success';
      } else {
        res = "Please enter text";
      }
    } catch (err) {
      res = err.toString();
    }
    return res;
  }

  // Eliminar publicación
  Future<String> deletePost(String postId) async {
    String res = "Some error occurred";
    try {
      await _firestore.collection('posts').doc(postId).delete();
      res = 'success';
    } catch (err) {
      res = err.toString();
    }
    return res;
  }

  // Seguir o dejar de seguir a un usuario + Notificación
  Future<void> followUser(String uid, String followId) async {
    try {
      DocumentSnapshot snap =
          await _firestore.collection('users').doc(uid).get();
      final userData = snap.data()! as Map<String, dynamic>;
      List following = userData['following'] ?? [];

      if (following.contains(followId)) {
        await _firestore.collection('users').doc(followId).update({
          'followers': FieldValue.arrayRemove([uid]),
        });

        await _firestore.collection('users').doc(uid).update({
          'following': FieldValue.arrayRemove([followId]),
        });
      } else {
        await _firestore.collection('users').doc(followId).update({
          'followers': FieldValue.arrayUnion([uid]),
        });

        await _firestore.collection('users').doc(uid).update({
          'following': FieldValue.arrayUnion([followId]),
        });

        // Disparar notificación "X te está siguiendo."
        await addNotification(
          ownerUid: followId,
          senderUid: uid,
          senderUsername: userData['username'] ?? 'Usuario',
          senderProfImage: userData['photoUrl'] ?? '',
          postId: '',
          postUrl: '',
          type: 'follow',
        );
      }
    } catch (e) {
      print(e.toString());
    }
  }
}