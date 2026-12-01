import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instagram_clone/resources/firestore_methods.dart';
import 'package:instagram_clone/utils/colors.dart';
import 'package:uuid/uuid.dart';

class ChatScreen extends StatefulWidget {
  final String receiverUid;
  final String receiverUsername;
  final String receiverProfImage;

  const ChatScreen({
    super.key,
    required this.receiverUid,
    required this.receiverUsername,
    required this.receiverProfImage,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final String currentUid = FirebaseAuth.instance.currentUser!.uid;

  // Genera un ID único y consistente entre los dos usuarios
  String getChatId() {
    List<String> ids = [currentUid, widget.receiverUid];
    ids.sort();
    return ids.join('_');
  }

  Future<void> sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    final chatId = getChatId();
    final messageId = const Uuid().v1();

    // Obtener datos del remitente actual
    final userSnap = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .get();
    final userData = userSnap.data() ?? {};
    final senderUsername = userData['username'] ?? 'Usuario';
    final senderProfImage = userData['photoUrl'] ?? '';

    // 1. Guardar el mensaje en la subcolección
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .doc(messageId)
        .set({
      'messageId': messageId,
      'senderUid': currentUid,
      'receiverUid': widget.receiverUid,
      'text': text,
      'datePublished': DateTime.now(),
    });

    // 2. Actualizar metadatos de la conversación para la bandeja de entrada
    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'chatId': chatId,
      'participants': [currentUid, widget.receiverUid],
      'lastMessage': text,
      'lastTimestamp': DateTime.now(),
      'userInfo': {
        currentUid: {
          'username': senderUsername,
          'photoUrl': senderProfImage,
        },
        widget.receiverUid: {
          'username': widget.receiverUsername,
          'photoUrl': widget.receiverProfImage,
        },
      },
    }, SetOptions(merge: true));

    // 3. Disparar notificación en tiempo real
    await FirestoreMethods().addNotification(
      ownerUid: widget.receiverUid,
      senderUid: currentUid,
      senderUsername: senderUsername,
      senderProfImage: senderProfImage,
      postId: chatId,
      postUrl: '',
      type: 'message',
      commentText: text,
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chatId = getChatId();

    return Scaffold(
      backgroundColor: mobileBackgroundColor,
      appBar: AppBar(
        backgroundColor: mobileBackgroundColor,
        title: Row(
          children: [
            CircleAvatar(
              backgroundImage: NetworkImage(widget.receiverProfImage),
              radius: 16,
            ),
            const SizedBox(width: 10),
            Text(
              widget.receiverUsername,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(chatId)
                  .collection('messages')
                  .orderBy('datePublished', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'Envía el primer mensaje',
                      style: TextStyle(color: secondaryColor),
                    ),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final bool isMe = data['senderUid'] == currentUid;

                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.72,
                        ),
                        decoration: BoxDecoration(
                          color: isMe ? blueColor : Colors.grey.shade800,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Text(
                          data['text'] ?? '',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade900),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send, color: blueColor),
                    onPressed: sendMessage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}