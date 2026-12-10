import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'auth.dart';
import 'chat.dart';
import 'firebase_options.dart'; // `flutterfire configure` ile oluşur

const green = Color(0xFF128C7E);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MaterialApp(
    title: 'GChat',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: green, useMaterial3: true),
    darkTheme: ThemeData(colorSchemeSeed: green, brightness: Brightness.dark, useMaterial3: true),
    home: StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (c, s) => s.data == null ? const LoginScreen() : const HomeScreen(),
    ),
  ));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  bool busy = false;
  Future<void> _login() async {
    setState(() => busy = true);
    try {
      await AuthService.signIn();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Giriş yapılamadı: $e')));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.forum_rounded, size: 88, color: green),
            const SizedBox(height: 12),
            const Text('GChat', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
            const Text('Telefon numarası yok, Gmail hesabın yeter.'),
            const SizedBox(height: 32),
            busy
                ? const CircularProgressIndicator()
                : FilledButton.icon(
                    onPressed: _login, icon: const Icon(Icons.mail), label: const Text('Gmail ile giriş yap')),
          ]),
        ),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ChatService.setOnline(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) => ChatService.setOnline(s == AppLifecycleState.resumed);

  void _open(String uid) => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(other: uid)));

  Future<void> _newChat() async {
    final ctrl = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Yeni sohbet'),
        content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Kişinin Gmail adresi')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Sohbet başlat')),
        ],
      ),
    );
    if (email == null || email.trim().isEmpty) return;
    final uid = await ChatService.findByEmail(email);
    if (!mounted) return;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu adresle GChat kullanan biri yok. Uygulamayı kurup giriş yapması gerekiyor.')));
      return;
    }
    _open(uid);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('GChat'), actions: [
          IconButton(tooltip: 'Çıkış yap', icon: const Icon(Icons.logout), onPressed: AuthService.signOut),
        ]),
        floatingActionButton:
            FloatingActionButton(tooltip: 'Yeni sohbet', onPressed: _newChat, child: const Icon(Icons.chat)),
        body: StreamBuilder(
          stream: ChatService.myChats(),
          builder: (c, s) {
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final docs = s.data!.docs.toList()
              ..sort((a, b) => ts(b.data()['updatedAt']).compareTo(ts(a.data()['updatedAt'])));
            if (docs.isEmpty) return const Center(child: Text('Henüz sohbet yok. Sağ alttaki butonla başla.'));
            return ListView(
              children: docs.map((d) {
                final other = (d['members'] as List).firstWhere((m) => m != ChatService.me) as String;
                return UserTile(
                  uid: other,
                  subtitle: d.data()['lastMessage'] ?? '',
                  trailing: hm(ts(d.data()['updatedAt'])),
                  onTap: () => _open(other),
                );
              }).toList(),
            );
          },
        ),
      );
}

class UserTile extends StatelessWidget {
  final String uid, subtitle, trailing;
  final VoidCallback onTap;
  const UserTile({super.key, required this.uid, required this.subtitle, required this.trailing, required this.onTap});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: ChatService.user(uid),
        builder: (c, s) {
          final u = s.data?.data() ?? {};
          final String name = u['name'] ?? '...';
          return ListTile(
            onTap: onTap,
            leading: Avatar(photo: u['photo'], name: name, online: u['online'] == true),
            title: Text(name),
            subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(trailing, style: Theme.of(context).textTheme.bodySmall),
          );
        },
      );
}

class Avatar extends StatelessWidget {
  final String? photo;
  final String name;
  final bool online;
  const Avatar({super.key, this.photo, required this.name, this.online = false});

  @override
  Widget build(BuildContext context) => Stack(children: [
        CircleAvatar(
          backgroundImage: photo != null ? NetworkImage(photo!) : null,
          child: photo == null ? Text(name.isEmpty ? '?' : name[0].toUpperCase()) : null,
        ),
        if (online)
          const Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 6, backgroundColor: Colors.green)),
      ]);
}

class ChatScreen extends StatefulWidget {
  final String other;
  const ChatScreen({super.key, required this.other});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final ctrl = TextEditingController();

  void _send() {
    final t = ctrl.text.trim();
    if (t.isEmpty) return;
    ctrl.clear();
    ChatService.send(widget.other, t);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: StreamBuilder(
            stream: ChatService.user(widget.other),
            builder: (c, s) {
              final u = s.data?.data() ?? {};
              final status = u['online'] == true
                  ? 'çevrimiçi'
                  : u['lastSeen'] != null
                      ? 'son görülme ${hm(ts(u['lastSeen']))}'
                      : '';
              return Row(children: [
                Avatar(photo: u['photo'], name: u['name'] ?? ''),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(u['name'] ?? ''),
                  Text(status, style: const TextStyle(fontSize: 12)),
                ]),
              ]);
            },
          ),
        ),
        body: Column(children: [
          Expanded(
            child: StreamBuilder(
              stream: ChatService.messages(widget.other),
              builder: (c, s) {
                if (!s.hasData) return const SizedBox();
                ChatService.markSeen(widget.other);
                final msgs = s.data!.docs;
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(8),
                  itemCount: msgs.length,
                  itemBuilder: (c, i) => Bubble(m: msgs[i].data()),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: ctrl,
                    onSubmitted: (_) => _send(),
                    minLines: 1,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText: 'Mesaj yaz',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: 'Gönder', icon: const Icon(Icons.send), onPressed: _send),
              ]),
            ),
          ),
        ]),
      );
}

class Bubble extends StatelessWidget {
  final Map<String, dynamic> m;
  const Bubble({super.key, required this.m});

  @override
  Widget build(BuildContext context) {
    final mine = m['from'] == ChatService.me;
    final seen = m['seen'] == true;
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
        decoration: BoxDecoration(
          color: mine ? cs.primaryContainer : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          SelectableText(m['text'] ?? ''),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(hm(ts(m['at'])), style: const TextStyle(fontSize: 10)),
            if (mine) ...[
              const SizedBox(width: 4),
              Icon(seen ? Icons.done_all : Icons.done, size: 14, color: seen ? Colors.lightBlue : null),
            ],
          ]),
        ]),
      ),
    );
  }
}
