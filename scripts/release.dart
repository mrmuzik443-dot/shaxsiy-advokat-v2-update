import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

const _envPath = '.env';
const _pubspecPath = 'pubspec.yaml';
const _releaseApkPath = 'build/app/outputs/flutter-apk/app-release.apk';
const _firestoreDocumentPath = 'app_config/force_update';
const _firestoreScope = 'https://www.googleapis.com/auth/datastore';

Future<void> main() async {
  ReleaseVersion? releaseVersion;

  try {
    final apkFile = File(_releaseApkPath);
    if (!apkFile.existsSync()) {
      stderr.writeln(
        'APK not found. Please run flutter build apk --release first.',
      );
      exitCode = 1;
      return;
    }

    final env = _loadEnv(_envPath);

    stdout.writeln('Reading version...');
    releaseVersion = _readPubspecVersion(_pubspecPath);
    stdout.writeln('APK found...');

    stdout.writeln('Uploading to R2...');
    await _uploadApkToR2(env: env, apkFile: apkFile);
    stdout.writeln('R2 upload successful.');

    stdout.writeln('Updating Firestore...');
    await _updateFirestoreLatestVersion(
      env: env,
      latestVersion: releaseVersion.versionName,
    );
    stdout.writeln('Firestore updated.');

    _printReleaseSummary(releaseVersion);
  } on ReleaseException catch (error) {
    stderr.writeln('Release failed: ${error.message}');
    if (releaseVersion != null) {
      stderr.writeln('Release version: ${releaseVersion.versionName}');
      stderr.writeln('Release build: ${releaseVersion.versionCode}');
    }
    exitCode = 1;
  } catch (error, stackTrace) {
    stderr.writeln('Release failed: $error');
    stderr.writeln(stackTrace);
    if (releaseVersion != null) {
      stderr.writeln('Release version: ${releaseVersion.versionName}');
      stderr.writeln('Release build: ${releaseVersion.versionCode}');
    }
    exitCode = 1;
  }
}

Map<String, String> _loadEnv(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw ReleaseException('.env file not found at $path.');
  }

  final values = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }

    final separatorIndex = trimmed.indexOf('=');
    if (separatorIndex <= 0) {
      continue;
    }

    final key = trimmed.substring(0, separatorIndex).trim();
    var value = trimmed.substring(separatorIndex + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1);
    }
    values[key] = value;
  }

  return values;
}

ReleaseVersion _readPubspecVersion(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw ReleaseException('pubspec.yaml not found at $path.');
  }

  final pubspec = file.readAsStringSync();
  final versionPattern = RegExp(
    r'^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$',
    multiLine: true,
  );
  final match = versionPattern.firstMatch(pubspec);
  if (match == null) {
    throw ReleaseException(
      'pubspec.yaml version must match x.y.z+build, for example 1.0.7+8.',
    );
  }

  final major = int.parse(match.group(1)!);
  final minor = int.parse(match.group(2)!);
  final patch = int.parse(match.group(3)!);
  final build = int.parse(match.group(4)!);

  return ReleaseVersion(
    versionName: '$major.$minor.$patch',
    versionCode: build,
  );
}

Future<void> _uploadApkToR2({
  required Map<String, String> env,
  required File apkFile,
}) async {
  final accountId = _requireEnv(env, 'R2_ACCOUNT_ID');
  final accessKeyId = _requireEnv(env, 'R2_ACCESS_KEY_ID');
  final secretAccessKey = _requireEnv(env, 'R2_SECRET_ACCESS_KEY');
  final bucket = _requireEnv(env, 'R2_BUCKET');
  final objectName = _requireEnv(env, 'R2_OBJECT');

  final payload = await apkFile.readAsBytes();
  final payloadHash = sha256.convert(payload).toString();
  final now = DateTime.now().toUtc();
  final amzDate = _formatAmzDate(now);
  final dateStamp = _formatDateStamp(now);
  final host = '$accountId.r2.cloudflarestorage.com';
  final canonicalUri = _canonicalUri(bucket, objectName);
  final endpoint = Uri.https(host, canonicalUri);
  final headers = <String, String>{
    'content-type': 'application/vnd.android.package-archive',
    'host': host,
    'x-amz-content-sha256': payloadHash,
    'x-amz-date': amzDate,
  };

  final authorization = _buildAwsAuthorizationHeader(
    accessKeyId: accessKeyId,
    secretAccessKey: secretAccessKey,
    dateStamp: dateStamp,
    amzDate: amzDate,
    method: 'PUT',
    canonicalUri: canonicalUri,
    canonicalQueryString: '',
    headers: headers,
    payloadHash: payloadHash,
  );

  final response = await http.put(
    endpoint,
    headers: {...headers, 'authorization': authorization},
    body: payload,
  );

  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw ReleaseException(
      'R2 upload failed with HTTP ${response.statusCode}: '
      '${_shortBody(response.body)}',
    );
  }
}

Future<void> _updateFirestoreLatestVersion({
  required Map<String, String> env,
  required String latestVersion,
}) async {
  final projectId = _requireEnv(env, 'FIREBASE_PROJECT_ID');
  final serviceAccountPath = _requireEnv(env, 'FIREBASE_SERVICE_ACCOUNT');
  final serviceAccountFile = File(serviceAccountPath);
  if (!serviceAccountFile.existsSync()) {
    throw ReleaseException(
      'Firebase service account file not found at $serviceAccountPath.',
    );
  }

  AutoRefreshingAuthClient? client;
  try {
    final serviceAccountJson = jsonDecode(
      serviceAccountFile.readAsStringSync(),
    );
    if (serviceAccountJson is! Map<String, dynamic>) {
      throw ReleaseException(
        'Firebase service account JSON must be an object.',
      );
    }

    final credentials = ServiceAccountCredentials.fromJson(serviceAccountJson);
    client = await clientViaServiceAccount(credentials, [_firestoreScope]);

    final documentUrl = Uri.https(
      'firestore.googleapis.com',
      '/v1/projects/$projectId/databases/(default)/documents/'
          '$_firestoreDocumentPath',
      {
        'updateMask.fieldPaths': ['latestVersion', 'updatedAt'],
      },
    );

    final response = await client.patch(
      documentUrl,
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'fields': {
          'latestVersion': {'stringValue': latestVersion},
          'updatedAt': {
            'timestampValue': DateTime.now().toUtc().toIso8601String(),
          },
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ReleaseException(
        'Firestore update failed with HTTP ${response.statusCode}: '
        '${_shortBody(response.body)}',
      );
    }
  } on ReleaseException {
    rethrow;
  } catch (error) {
    throw ReleaseException('Firestore update failed: $error');
  } finally {
    client?.close();
  }
}

String _requireEnv(Map<String, String> env, String key) {
  final value = env[key]?.trim() ?? '';
  if (value.isEmpty) {
    throw ReleaseException('$key is missing or empty in .env.');
  }
  return value;
}

String _buildAwsAuthorizationHeader({
  required String accessKeyId,
  required String secretAccessKey,
  required String dateStamp,
  required String amzDate,
  required String method,
  required String canonicalUri,
  required String canonicalQueryString,
  required Map<String, String> headers,
  required String payloadHash,
}) {
  final normalizedHeaders = Map.fromEntries(
    headers.entries.map(
      (entry) => MapEntry(
        entry.key.toLowerCase(),
        entry.value.trim().replaceAll(RegExp(r'\s+'), ' '),
      ),
    ),
  );
  final sortedHeaderKeys = normalizedHeaders.keys.toList()..sort();
  final canonicalHeaders = sortedHeaderKeys
      .map((key) => '$key:${normalizedHeaders[key]}')
      .join('\n');
  final signedHeaders = sortedHeaderKeys.join(';');
  final credentialScope = '$dateStamp/auto/s3/aws4_request';
  final canonicalRequest = [
    method,
    canonicalUri,
    canonicalQueryString,
    canonicalHeaders,
    '',
    signedHeaders,
    payloadHash,
  ].join('\n');
  final stringToSign = [
    'AWS4-HMAC-SHA256',
    amzDate,
    credentialScope,
    sha256.convert(utf8.encode(canonicalRequest)).toString(),
  ].join('\n');
  final signingKey = _awsSigningKey(
    secretAccessKey: secretAccessKey,
    dateStamp: dateStamp,
  );
  final signature = _hmacHex(signingKey, stringToSign);

  return 'AWS4-HMAC-SHA256 '
      'Credential=$accessKeyId/$credentialScope, '
      'SignedHeaders=$signedHeaders, '
      'Signature=$signature';
}

List<int> _awsSigningKey({
  required String secretAccessKey,
  required String dateStamp,
}) {
  final dateKey = _hmacBytes(utf8.encode('AWS4$secretAccessKey'), dateStamp);
  final regionKey = _hmacBytes(dateKey, 'auto');
  final serviceKey = _hmacBytes(regionKey, 's3');
  return _hmacBytes(serviceKey, 'aws4_request');
}

List<int> _hmacBytes(List<int> key, String value) {
  return Hmac(sha256, key).convert(utf8.encode(value)).bytes;
}

String _hmacHex(List<int> key, String value) {
  return Hmac(sha256, key).convert(utf8.encode(value)).toString();
}

String _canonicalUri(String bucket, String objectName) {
  final segments = <String>[
    bucket,
    ...objectName.split('/').where((segment) => segment.isNotEmpty),
  ];
  return '/${segments.map(Uri.encodeComponent).join('/')}';
}

String _formatAmzDate(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  final second = value.second.toString().padLeft(2, '0');
  return '$year$month${day}T$hour$minute${second}Z';
}

String _formatDateStamp(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year$month$day';
}

String _shortBody(String body) {
  final collapsed = body.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (collapsed.length <= 500) {
    return collapsed;
  }
  return '${collapsed.substring(0, 500)}...';
}

void _printReleaseSummary(ReleaseVersion releaseVersion) {
  stdout.writeln('==========================');
  stdout.writeln('Release completed');
  stdout.writeln('Version: ${releaseVersion.versionName}');
  stdout.writeln('Build: ${releaseVersion.versionCode}');
  stdout.writeln('APK: OK');
  stdout.writeln('R2 Upload: OK');
  stdout.writeln('Firebase: OK');
  stdout.writeln('==========================');
}

class ReleaseVersion {
  const ReleaseVersion({required this.versionName, required this.versionCode});

  final String versionName;
  final int versionCode;
}

class ReleaseException implements Exception {
  const ReleaseException(this.message);

  final String message;

  @override
  String toString() => message;
}
