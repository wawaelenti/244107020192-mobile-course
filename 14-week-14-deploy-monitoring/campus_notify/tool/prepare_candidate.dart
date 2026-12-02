import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

import 'check_version.dart';

Future<String> git(Directory project, List<String> arguments) async {
  final result = await Process.run(
    'git',
    arguments,
    workingDirectory: project.path,
  );
  if (result.exitCode != 0) throw StateError('Git source verification failed.');
  return (result.stdout as String).trim();
}

Future<void> requireCleanSource(Directory project) async {
  final dirty = await git(project, [
    'status',
    '--porcelain',
    '--',
    ':(top)14-week-14-deploy-monitoring',
    ':(top).github/workflows/week14-release-candidate.yml',
  ]);
  if (dirty.isNotEmpty) {
    throw StateError(
      'Commit candidate source before preparing a release bundle.',
    );
  }
}

Future<int> runCheck(
  Directory project,
  String executable,
  List<String> arguments,
  File log,
) async {
  final sink = log.openWrite();
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: project.path,
    runInShell: Platform.isWindows,
  );
  final streams = [
    process.stdout.forEach((data) {
      stdout.add(data);
      sink.add(data);
    }),
    process.stderr.forEach((data) {
      stderr.add(data);
      sink.add(data);
    }),
  ];
  final code = await process.exitCode;
  await Future.wait(streams);
  await sink.close();
  return code;
}

Future<void> main() async {
  try {
    final project = Directory.current.absolute;
    final version = readAppVersion(File('pubspec.yaml').readAsStringSync());
    await requireCleanSource(project);
    final sourceCommit = await git(project, ['rev-parse', 'HEAD']);
    final repo = await git(project, ['rev-parse', '--show-toplevel']);
    final timestamp = DateTime.now().toUtc().toIso8601String().replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    final output = Directory(
      path.join(
        repo,
        '14-week-14-deploy-monitoring',
        'releases',
        version.fullVersion,
        sourceCommit.substring(0, 12),
        timestamp,
      ),
    );
    output.createSync(recursive: true);
    final receipt = File(path.join(output.path, 'candidate.json'));
    final checks = <Map<String, Object?>>[];
    final toolchainResult = await Process.run('flutter', [
      '--version',
      '--machine',
    ], runInShell: Platform.isWindows);
    if (toolchainResult.exitCode != 0) {
      throw StateError('Flutter SDK could not be identified.');
    }
    final toolchain =
        jsonDecode(toolchainResult.stdout as String) as Map<String, dynamic>;
    final data = <String, Object?>{
      'version': version.fullVersion,
      'source_commit': sourceCommit,
      'build_origin': 'local',
      'source_clean': true,
      'toolchain': {
        'flutter': toolchain['frameworkVersion'],
        'framework_revision': toolchain['frameworkRevision'],
        'dart': toolchain['dartSdkVersion'],
      },
      'created_at_utc': DateTime.now().toUtc().toIso8601String(),
      'signing_mode': Platform.environment.containsKey('ANDROID_KEY_PROPERTIES')
          ? 'external-release-pending-review'
          : 'internal-debug',
      'production_ready': false,
      'checks': checks,
      'ci': {'status': 'pending', 'run_url': null, 'source_commit': null},
      'status': 'checking',
    };
    void save() => receipt.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(data)}\n',
    );
    save();
    stdout.writeln('Preparing ${version.fullVersion} from $sourceCommit');
    final commands = <(String, List<String>, String)>[
      ('flutter', ['pub', 'get'], '01_pub_get.log'),
      (
        'dart',
        ['format', '--output=none', '--set-exit-if-changed', '.'],
        '02_format.log',
      ),
      ('flutter', ['analyze', '--fatal-infos'], '03_analyze.log'),
      ('flutter', ['test'], '04_test.log'),
      ('flutter', ['build', 'appbundle', '--release'], '05_appbundle.log'),
    ];
    for (final (executable, arguments, name) in commands) {
      final started = DateTime.now().toUtc().toIso8601String();
      stdout.writeln('Running $executable ${arguments.join(' ')}');
      final code = await runCheck(
        project,
        executable,
        arguments,
        File(path.join(output.path, name)),
      );
      checks.add({
        'command': '$executable ${arguments.join(' ')}',
        'exit_code': code,
        'started_at_utc': started,
        'finished_at_utc': DateTime.now().toUtc().toIso8601String(),
        'log_file': name,
      });
      save();
      if (code != 0) {
        data['status'] = 'failed';
        save();
        throw StateError(
          'Candidate check failed. Private receipt: ${receipt.path}',
        );
      }
    }
    await requireCleanSource(project);
    if (await git(project, ['rev-parse', 'HEAD']) != sourceCommit) {
      throw StateError('Source commit changed during candidate preparation.');
    }
    final bundle = File(
      path.join(
        project.path,
        'build',
        'app',
        'outputs',
        'bundle',
        'release',
        'app-release.aab',
      ),
    );
    if (!bundle.existsSync() || bundle.lengthSync() == 0) {
      throw StateError('Release bundle is missing.');
    }
    final privateBundle = await bundle.copy(
      path.join(output.path, 'campus-notify-${version.fullVersion}.aab'),
    );
    final digest = await sha256.bind(privateBundle.openRead()).first;
    data['artifact'] = {
      'file': path.basename(privateBundle.path),
      'size_bytes': privateBundle.lengthSync(),
      'sha256': digest.toString(),
    };
    data['status'] = 'built-pending-manual-review';
    save();
    stdout.writeln('Private candidate saved: ${privateBundle.path}');
    stdout.writeln('Receipt: ${receipt.path}');
  } catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
