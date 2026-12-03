import 'dart:convert';

import 'package:campus_notify/features/notes/data/providers/note_data_providers.dart';
import 'package:campus_notify/features/notes/data/repositories/cached_note_repository.dart';
import 'package:campus_notify/features/notes/data/repositories/json_note_repository.dart';
import 'package:campus_notify/features/notes/data/repositories/note_repository_impl.dart';
import 'package:campus_notify/features/notes/domain/repositories/note_repository.dart';
import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/notes/presentation/page/note_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_note_repository.dart';

const _canary = 'SYNTHETIC_PRIVATE_MARKER';
const _readMessage = 'Gagal membaca catatan. Silakan coba lagi.';
const _writeMessage = 'Gagal menyimpan catatan. Silakan coba lagi.';

class _UnprintableError implements Exception {
  int descriptions = 0;

  @override
  String toString() {
    descriptions++;
    throw StateError('Exception details must not be inspected.');
  }
}

Future<void> _showNotes(WidgetTester tester, NoteRepository repository) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(
            CachedNoteRepository(repository),
          ),
        ],
        child: const MaterialApp(home: NotesScreen()),
      ),
    );

void main() {
  group('SEC-009: note error privacy', () {
    test(
      'malformed JSON does not disclose source or overwrite old data',
      () async {
        const malformed = '{"title":"$_canary"';
        var stored = malformed;
        var writes = 0;
        final repository = JsonNoteRepository(
          read: () => stored,
          write: (value) {
            writes++;
            stored = value;
          },
        );

        // Proves the Dart parser actually includes the synthetic source.
        expect(
          () => jsonDecode(malformed),
          throwsA(
            predicate<FormatException>((e) => e.toString().contains(_canary)),
          ),
        );
        final result = await repository.fetchNotes();
        expect(result.notes, isEmpty);
        expect(result.failure?.message, isNot(contains(_canary)));
        expect(result.failure?.message, _readMessage);
        final added = await repository.addNote(title: 'Baru');
        expect(added.note, isNull);
        expect(added.failure?.message, _readMessage);
        expect(writes, 0);
        expect(stored, malformed);
      },
    );

    test('browser read errors do not expose exception details', () async {
      final repository = JsonNoteRepository(
        read: () => throw StateError(_canary),
        write: (_) => fail('Must not write after failed read'),
      );
      final result = await repository.fetchNotes();
      expect(result.failure?.message, _readMessage);
      expect(result.failure?.message, isNot(contains(_canary)));
    });

    test(
      'browser write failure remains a failure without raw details',
      () async {
        final repository = JsonNoteRepository(
          read: () => null,
          write: (_) => throw StateError(_canary),
        );
        final result = await repository.addNote(title: 'Baru');
        expect(result.note, isNull);
        expect(result.failure?.message, _writeMessage);
        expect(result.failure?.message, isNot(contains(_canary)));
      },
    );

    test('browser catches never stringify an arbitrary exception', () async {
      final error = _UnprintableError();
      final readRepository = JsonNoteRepository(
        read: () => throw error,
        write: (_) {},
      );
      final writeRepository = JsonNoteRepository(
        read: () => null,
        write: (_) => throw error,
      );
      expect(
        (await readRepository.fetchNotes()).failure?.message,
        _readMessage,
      );
      expect(
        (await writeRepository.addNote(title: 'Baru')).failure?.message,
        _writeMessage,
      );
      expect(error.descriptions, 0);
    });

    test('native database open failure never stringifies the error', () async {
      final error = _UnprintableError();
      final repository = NoteRepositoryImpl(openDb: () async => throw error);
      expect((await repository.fetchNotes()).failure?.message, _readMessage);
      expect(
        (await repository.addNote(title: 'Baru')).failure?.message,
        _writeMessage,
      );
      expect(error.descriptions, 0);
    });

    testWidgets('read UI redacts source and retry recovers after repair', (
      tester,
    ) async {
      String? stored = '{"title":"$_canary"';
      final repository = JsonNoteRepository(
        read: () => stored,
        write: (value) => stored = value,
      );
      await _showNotes(tester, repository);
      await tester.pumpAndSettle();
      expect(find.text(_readMessage), findsOneWidget);
      expect(find.textContaining(_canary), findsNothing);
      stored =
          null; // Controlled repair of synthetic fixture, not app deletion.
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada catatan.'), findsOneWidget);
      expect(find.text(_readMessage), findsNothing);
    });

    testWidgets('read UI also hides raw failures from another repository', (
      tester,
    ) async {
      final repository = FakeNoteRepository(
        fetchFailure: const LocalFailure(_canary),
      );
      await _showNotes(tester, repository);
      await tester.pumpAndSettle();
      expect(find.text(_readMessage), findsOneWidget);
      expect(find.textContaining(_canary), findsNothing);
    });

    testWidgets('save UI also hides raw failures from another repository', (
      tester,
    ) async {
      final repository = FakeNoteRepository()
        ..saveFailure = const LocalFailure(_canary);
      await _showNotes(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tambah catatan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('noteTitle')), 'Judul uji');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text(_writeMessage), findsOneWidget);
      expect(find.textContaining(_canary), findsNothing);
      expect(repository.addCalls, 1);
    });

    testWidgets('save UI keeps draft, hides details, and supports retry', (
      tester,
    ) async {
      String? stored;
      var rejectWrite = true;
      var writes = 0;
      final repository = JsonNoteRepository(
        read: () => stored,
        write: (value) {
          writes++;
          if (rejectWrite) throw StateError(_canary);
          stored = value;
        },
      );
      await _showNotes(tester, repository);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tambah catatan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('noteTitle')), 'Judul uji');
      await tester.enterText(find.byKey(const Key('noteBody')), 'Isi sintetis');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text(_writeMessage), findsOneWidget);
      expect(find.textContaining(_canary), findsNothing);
      expect(find.text('Judul uji'), findsOneWidget);
      expect(find.text('Isi sintetis'), findsOneWidget);
      expect(stored, isNull);
      rejectWrite = false;
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah catatan'), findsNothing);
      expect(find.text('Judul uji'), findsOneWidget);
      expect(writes, 2);
      expect((await repository.fetchNotes()).notes.single.body, 'Isi sintetis');
    });
  });
}
