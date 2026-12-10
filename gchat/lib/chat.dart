import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

DateTime ts(dynamic t) => t is Timestamp ? t.toDate() : DateTime.now();
String hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class ChatService {
  static final db = FirebaseFirestore.instance;
  static String get me => FirebaseAuth.instance.currentUser!.uid;
  static String chatId(String a, String b) => a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

  static Future<void> saveProfile(User u) => db.collection('users').doc(u.uid).set({
        'name': u.displayName ?? u.email,
        'email': u.email!.toLowerCase(),
        'photo': u.photoURL,
        'online': true,
        'lastSeen': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  static Future<void> setOnline(bool v) async {
    if (FirebaseAuth.instance.currentUser == null) return;
    await db.collection('users').doc(me).update({'online': v, 'lastSeen': FieldValue.serverTimestamp()});
  }

  static Future<String?> findByEmail(String email) async {
    final q = await db.collection('users').where('email', isEqualTo: email.trim().toLowerCase()).limit(1).get();
    return q.docs.isEmpty ? null : q.docs.first.id;
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> user(String uid) =>
      db.collection('users').doc(uid).snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> myChats() =>
      db.collection('chats').where('members', arrayContains: me).snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>> messages(String other) => db
      .collection('chats').doc(chatId(me, other)).collection('messages')
      .orderBy('at', descending: true).limit(200).snapshots();

  static Future<void> send(String other, String text) async {
    final ref = db.collection('chats').doc(chatId(me, other));
    final b = db.batch();
    b.set(ref, {'members': [me, other], 'lastMessage': text, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true));
    b.set(ref.collection('messages').doc(),
        {'from': me, 'text': text, 'at': FieldValue.serverTimestamp(), 'seen': false});
    await b.commit();
  }

  static Future<void> markSeen(String other) async {
    final q = await db.collection('chats').doc(chatId(me, other)).collection('messages')
        .where('from', isEqualTo: other).where('seen', isEqualTo: false).get();
    if (q.docs.isEmpty) return;
    final b = db.batch();
    for (final d in q.docs) {
      b.update(d.reference, {'seen': true});
    }
    await b.commit();
  }
}
