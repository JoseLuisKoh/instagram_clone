import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:instagram_clone/screens/chat_screen.dart';
import 'package:instagram_clone/utils/colors.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String currentUid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: mobileBackgroundColor,
      appBar: AppBar(
        backgroundColor: mobileBackgroundColor,
        title: const Text(
          'Notificaciones',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('ownerUid', isEqualTo: currentUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text(
                'Aún no tienes notificaciones',
                style: TextStyle(color: secondaryColor),
              ),
            );
          }

          final docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final Timestamp? aTime = aData['datePublished'] as Timestamp?;
            final Timestamp? bTime = bData['datePublished'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final String type = data['type'] ?? 'like';

              String actionText;
              if (type == 'like') {
                actionText = 'le dio me gusta a tu publicación.';
              } else if (type == 'message') {
                actionText =
                    'te envió un mensaje: "${data['commentText'] ?? ''}"';
              } else if (type == 'follow') {
                actionText = 'te está siguiendo.';
              } else {
                actionText = 'comentó: "${data['commentText'] ?? ''}"';
              }

              Widget? trailingWidget;
              if (type == 'message') {
                trailingWidget =
                    const Icon(Icons.chat_bubble_outline, color: blueColor);
              } else if (type == 'follow') {
                trailingWidget =
                    const Icon(Icons.person_add_alt_1, color: blueColor);
              } else if (data['postUrl'] != null &&
                  data['postUrl'].toString().isNotEmpty) {
                trailingWidget = Image.network(
                  data['postUrl'],
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                );
              }

              return ListTile(
                onTap: type == 'message'
                    ? () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              receiverUid: data['senderUid'],
                              receiverUsername:
                                  data['senderUsername'] ?? 'Usuario',
                              receiverProfImage: data['senderProfImage'] ?? '',
                            ),
                          ),
                        );
                      }
                    : null,
                leading: CircleAvatar(
                  backgroundImage: NetworkImage(data['senderProfImage'] ?? ''),
                  radius: 20,
                ),
                title: RichText(
                  text: TextSpan(
                    style: const TextStyle(color: primaryColor, fontSize: 14),
                    children: [
                      TextSpan(
                        text: '${data['senderUsername'] ?? 'Usuario'} ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: actionText),
                    ],
                  ),
                ),
                trailing: trailingWidget,
              );
            },
          );
        },
      ),
    );
  }
}