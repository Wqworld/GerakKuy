import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:gerakkuy/models/activity.dart';
import 'package:latlong2/latlong.dart';

/// Returns an activity's ID, or a deterministic fallback for legacy local records.
String ensureActivityId(Activity a) {
  if (a.id.isNotEmpty) return a.id;
  final stamp = a.recordedAt?.microsecondsSinceEpoch ?? 0;
  return 'local_${stamp}_${a.category}_${a.durationSeconds}_${a.title.hashCode}';
}

/// Evenly samples a list down to [maxPoints] while always keeping first and last items.
List<T> _downsampleList<T>(List<T> items, {int maxPoints = 1500}) {
  if (items.length <= maxPoints || maxPoints < 2) return items;
  final result = <T>[];
  final step = (items.length - 1) / (maxPoints - 1);
  for (var i = 0; i < maxPoints; i++) {
    final idx = (i * step).round().clamp(0, items.length - 1);
    result.add(items[idx]);
  }
  return result;
}

// shortcut: downsamples >1500 GPS points on cloud upload, split into subcollection if ultra-marathons need raw 1Hz tracks.
List<LatLng> downsamplePathForCloud(List<LatLng> path, {int maxPoints = 1500}) {
  return _downsampleList(path, maxPoints: maxPoints);
}

/// Converts an [Activity] into a Firestore-safe map (no nested arrays).
Map<String, dynamic> activityToFirestoreMap(Activity a) {
  final sampledPath = downsamplePathForCloud(a.path);
  final sampledElevs = _downsampleList(a.elevations);
  return {
    'id': ensureActivityId(a),
    'title': a.title,
    'subtitle': a.subtitle,
    'timeLabel': a.timeLabel,
    'category': a.category,
    'distanceLabel': a.distanceLabel,
    'durationLabel': a.durationLabel,
    'paceLabel': a.paceLabel,
    'recordedAt': a.recordedAt?.toIso8601String(),
    'distanceKm': a.distanceKm,
    'durationSeconds': a.durationSeconds,
    'elevGainM': a.elevGainM,
    'calories': a.calories,
    'path': sampledPath
        .map((p) => {'lat': p.latitude, 'lng': p.longitude})
        .toList(),
    'elevations': sampledElevs,
  };
}

/// Parses a Firestore activity document (supporting `{lat, lng}` maps or legacy `[lat, lng]` lists).
Activity activityFromFirestoreMap(
  Map<String, dynamic> data, {
  String? docId,
}) {
  final normalized = Map<String, dynamic>.from(data);
  final rawPath = data['path'];
  if (rawPath is List) {
    final converted = <List<double>>[];
    for (final item in rawPath) {
      if (item is Map) {
        final lat = (item['lat'] as num?)?.toDouble();
        final lng = (item['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) converted.add([lat, lng]);
      } else if (item is List && item.length >= 2) {
        final lat = (item[0] as num?)?.toDouble();
        final lng = (item[1] as num?)?.toDouble();
        if (lat != null && lng != null) converted.add([lat, lng]);
      }
    }
    normalized['path'] = converted;
  }
  final existingId = (normalized['id'] as String?) ?? '';
  if (existingId.isEmpty && docId != null && docId.isNotEmpty) {
    normalized['id'] = docId;
  }
  return Activity.fromJson(normalized);
}

/// Deduplicates local and remote activities by ID and sorts newest-first.
List<Activity> mergeActivities(List<Activity> local, List<Activity> remote) {
  final byId = <String, Activity>{};
  for (final item in remote) {
    byId[ensureActivityId(item)] = item;
  }
  for (final item in local) {
    final key = ensureActivityId(item);
    final existing = byId[key];
    if (existing == null || (existing.id.isEmpty && item.id.isNotEmpty)) {
      byId[key] = item;
    }
  }
  final merged = byId.values.toList();
  merged.sort((a, b) {
    final da = a.recordedAt;
    final db = b.recordedAt;
    if (da == null && db == null) return 0;
    if (da == null) return 1;
    if (db == null) return -1;
    return db.compareTo(da);
  });
  return merged;
}

class SyncResult {
  const SyncResult({
    required this.activities,
    required this.uploaded,
    required this.downloaded,
  });

  final List<Activity> activities;
  final int uploaded;
  final int downloaded;
}

/// Offline-first Firestore sync for recorded user activities and profile summary.
class CloudSyncService {
  static const _maxBatchOps = 400;

  bool get isReady => Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> _activitiesCol(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('activities');
  }

  Future<SyncResult> syncActivities({
    required String uid,
    required List<Activity> local,
    String? displayName,
    String? email,
  }) async {
    if (!isReady) {
      return SyncResult(activities: local, uploaded: 0, downloaded: 0);
    }

    final col = _activitiesCol(uid);
    final snapshot = await col.get();
    final remote = snapshot.docs
        .map((doc) => activityFromFirestoreMap(doc.data(), docId: doc.id))
        .toList();

    final remoteIds = remote.map(ensureActivityId).toSet();
    final localIds = local.map(ensureActivityId).toSet();
    final merged = mergeActivities(local, remote);

    final toUpload = merged
        .where((item) => !remoteIds.contains(ensureActivityId(item)))
        .toList();
    final downloadedCount = remoteIds.difference(localIds).length;

    for (var i = 0; i < toUpload.length; i += _maxBatchOps) {
      final batch = FirebaseFirestore.instance.batch();
      final end = (i + _maxBatchOps).clamp(0, toUpload.length);
      for (final item in toUpload.sublist(i, end)) {
        final id = ensureActivityId(item);
        batch.set(col.doc(id), activityToFirestoreMap(item));
      }
      await batch.commit();
    }

    final totalDistanceKm = merged.fold<double>(
      0,
      (total, a) => total + a.distanceKm,
    );
    final totalElevationM = merged.fold<int>(
      0,
      (total, a) => total + a.elevGainM,
    );

    final summary = <String, dynamic>{
      'totalSessions': merged.length,
      'totalDistanceKm': totalDistanceKm,
      'totalElevationM': totalElevationM,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (displayName != null && displayName.trim().isNotEmpty) {
      summary['displayName'] = displayName.trim();
    }
    if (email != null && email.trim().isNotEmpty) {
      summary['email'] = email.trim();
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .set(summary, SetOptions(merge: true));

    return SyncResult(
      activities: merged,
      uploaded: toUpload.length,
      downloaded: downloadedCount,
    );
  }

  Future<void> uploadActivity(String uid, Activity activity) async {
    if (!isReady) return;
    final id = ensureActivityId(activity);
    await _activitiesCol(uid).doc(id).set(activityToFirestoreMap(activity));
  }

  // shortcut: offline delete does not queue a tombstone so deleted items may return on next pull, add a pending-deletes queue when multi-device offline editing is needed.
  Future<void> deleteActivity(String uid, String activityId) async {
    if (!isReady || activityId.isEmpty) return;
    await _activitiesCol(uid).doc(activityId).delete();
  }
}
