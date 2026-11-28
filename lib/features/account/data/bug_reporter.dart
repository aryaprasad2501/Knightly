import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_cloud_store.dart';

/// Sends a bug report straight to the developer's Firebase (collection
/// `bugReports`), for signed-in people: no mail app needed. Security Rules
/// let anyone signed in *create* a report about themselves and nobody read
/// one; the developer reads them in the Firebase console.
abstract interface class BugReporter {
  /// Throws when it can't be sent (offline, refused).
  Future<void> send({
    required String uid,
    required String email,
    required String subject,
    required String body,
  });
}

class FirestoreBugReporter implements BugReporter {
  const FirestoreBugReporter();

  @override
  Future<void> send({
    required String uid,
    required String email,
    required String subject,
    required String body,
  }) => knightlyFirestore()
      .collection('bugReports')
      .add({
        'uid': uid,
        'email': email,
        'subject': subject,
        'body': body,
        'createdAt': FieldValue.serverTimestamp(),
      })
      .timeout(const Duration(seconds: 20));
}
