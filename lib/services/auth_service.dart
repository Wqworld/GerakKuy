import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Maps FirebaseAuthException and GoogleSignInException codes to concise Indonesian messages.
String friendlyAuthError(Object error) {
  if (error is GoogleSignInException) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
        return 'Login Google dibatalkan.';
      case GoogleSignInExceptionCode.clientConfigurationError:
        return 'Konfigurasi Google Sign-In belum lengkap. Pastikan SHA-1 & provider Google sudah aktif di Firebase Console.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Login Google terhenti, silakan coba lagi.';
      default:
        return error.description ??
            'Gagal login dengan Google (${error.code.name}).';
    }
  }
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet. Coba lagi nanti.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Tunggu beberapa saat.';
      case 'operation-not-allowed':
        return 'Login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return error.message ?? 'Gagal memproses akun (${error.code}).';
    }
  }
  return 'Terjadi kesalahan: $error';
}

/// Thin wrapper over FirebaseAuth guarded by [isReady] so offline/widget tests never crash.
class AuthService {
  static bool _googleInitialized = false;

  bool get isReady => Firebase.apps.isNotEmpty;

  User? get currentUser => isReady ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> authStateChanges() =>
      isReady ? FirebaseAuth.instance.authStateChanges() : const Stream.empty();

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    // Reads Web Client ID automatically from android/app/google-services.json.
    await GoogleSignIn.instance.initialize();
    _googleInitialized = true;
  }

  /// Opens the native Google account picker popup and signs into Firebase.
  /// Returns `null` if the user cancels/dismisses the popup.
  Future<User?> signInWithGoogle() async {
    if (!isReady) {
      throw StateError('Firebase belum siap di perangkat ini.');
    }
    await _ensureGoogleInitialized();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }

    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError(
        'Token Google tidak ditemukan. Pastikan SHA-1 & google-services.json terbaru sudah dipasang.',
      );
    }

    final cred = await FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    final user = cred.user;
    if (user != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'displayName': user.displayName ?? account.displayName ?? '',
          'email': user.email ?? account.email,
          'photoUrl': user.photoURL ?? account.photoUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Keep sign-in successful even if Firestore is temporarily unreachable.
      }
    }
    return user;
  }

  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    if (!isReady) {
      throw StateError('Firebase belum siap di perangkat ini.');
    }
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw StateError('Gagal memuat data pengguna.');
    }
    return user;
  }

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!isReady) {
      throw StateError('Firebase belum siap di perangkat ini.');
    }
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    final user = cred.user;
    if (user == null) {
      throw StateError('Gagal membuat akun pengguna.');
    }
    if (trimmedName.isNotEmpty) {
      await user.updateDisplayName(trimmedName);
      await user.reload();
    }
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'displayName': trimmedName,
        'email': trimmedEmail,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Keep registration successful even if Firestore is temporarily unreachable.
    }
    return FirebaseAuth.instance.currentUser ?? user;
  }

  Future<void> updateDisplayName(String name) async {
    if (!isReady) return;
    final user = FirebaseAuth.instance.currentUser;
    final trimmed = name.trim();
    if (user == null || trimmed.isEmpty) return;
    await user.updateDisplayName(trimmed);
    await user.reload();
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'displayName': trimmed,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Best-effort profile mirror to Firestore.
    }
  }

  Future<void> signOut() async {
    if (!isReady) return;
    if (_googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Continue Firebase sign-out even if Google Sign-Out fails.
      }
    }
    await FirebaseAuth.instance.signOut();
  }
}
