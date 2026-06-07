import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  const GoogleAuthService();

  Future<UserCredential?> signInWithGoogle() async {
    await GoogleSignIn.instance.initialize();

    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuthentication = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuthentication.idToken,
    );

    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.initialize();
    await GoogleSignIn.instance.signOut();
    await FirebaseAuth.instance.signOut();
  }
}