import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'chat.dart';

class AuthService {
  static Future<void> signIn() async {
    final acc = await GoogleSignIn(scopes: ['email']).signIn();
    if (acc == null) throw 'Giriş iptal edildi';
    final a = await acc.authentication;
    final cred = GoogleAuthProvider.credential(idToken: a.idToken, accessToken: a.accessToken);
    final r = await FirebaseAuth.instance.signInWithCredential(cred);
    await ChatService.saveProfile(r.user!);
  }

  static Future<void> signOut() async {
    await ChatService.setOnline(false);
    await GoogleSignIn().signOut();
    await FirebaseAuth.instance.signOut();
  }
}
