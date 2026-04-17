import 'dart:convert';
import 'dart:typed_data';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

class GoogleDriveBackupService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.standard(
    scopes: [drive.DriveApi.driveAppdataScope, drive.DriveApi.driveFileScope],
  );

  static GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  static Future<GoogleSignInAccount?> signIn() async => _googleSignIn.signIn();
  static Future<GoogleSignInAccount?> signInSilently() async =>
      _googleSignIn.signInSilently();
  static Future<void> disconnect() async => _googleSignIn.disconnect();

  static Future<http.Client?> _client() async {
    await signInSilently();
    return _googleSignIn.authenticatedClient();
  }

  static Future<void> backupJson(String jsonText) async {
    final client = await _client();
    if (client == null) {
      throw Exception('No Google account connected');
    }

    final api = drive.DriveApi(client);
    final existingId = await _findBackupFileId(api);

    final bytes = Uint8List.fromList(utf8.encode(jsonText));
    final media = drive.Media(Stream.value(bytes), bytes.length);

    if (existingId == null) {
      final file = drive.File()
        ..name = 'church_sms_backup.json'
        ..parents = ['appDataFolder']
        ..modifiedTime = DateTime.now().toUtc();

      await api.files.create(file, uploadMedia: media);
    } else {
      final updateFile = drive.File()..modifiedTime = DateTime.now().toUtc();

      await api.files.update(updateFile, existingId, uploadMedia: media);
    }
  }

  static Future<String?> restoreJson() async {
    final client = await _client();
    if (client == null) throw Exception('No Google account connected');
    final api = drive.DriveApi(client);
    final fileId = await _findBackupFileId(api);
    if (fileId == null) return null;
    final media =
        await api.files.get(
              fileId,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;
    final chunks = <int>[];
    await for (final chunk in media.stream) {
      chunks.addAll(chunk);
    }
    return utf8.decode(chunks);
  }

  static Future<String?> _findBackupFileId(drive.DriveApi api) async {
    final res = await api.files.list(
      spaces: 'appDataFolder',
      q: "name='church_sms_backup.json' and trashed=false",
      $fields: 'files(id,name,modifiedTime)',
      orderBy: 'modifiedTime desc',
      pageSize: 1,
    );
    final files = res.files ?? [];
    if (files.isEmpty) return null;
    return files.first.id;
  }

  static Future<void> autoBackupIfEnabled(
    String jsonText, {
    required bool enabled,
  }) async {
    if (!enabled) return;
    try {
      await backupJson(jsonText);
    } catch (_) {}
  }
}
