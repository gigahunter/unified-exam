import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'exporter.dart';

final class CheckpointLoadResult {
  const CheckpointLoadResult({
    required this.recordsByTaskKey,
    required this.truncatedTrailingLine,
    required this.lineCount,
  });

  final Map<String, BatchQuestionRecord> recordsByTaskKey;
  final bool truncatedTrailingLine;
  final int lineCount;
}

final class CheckpointStore {
  CheckpointStore._(this.file, this._sink);

  final File file;
  final IOSink _sink;
  Future<void> _writeQueue = Future<void>.value();
  bool _closed = false;

  static File defaultFile(Directory repoRoot, String batchId) {
    BatchExporter.validateBatchId(batchId);
    return File('${repoRoot.path}/tools/ai_batch_cli/.runs/$batchId/checkpoint.jsonl');
  }

  static CheckpointLoadResult loadSync(
    File file, {
    bool rewriteTruncatedTail = false,
    void Function(String warning)? onWarning,
  }) {
    if (!file.existsSync()) {
      return const CheckpointLoadResult(
        recordsByTaskKey: {},
        truncatedTrailingLine: false,
        lineCount: 0,
      );
    }

    final content = file.readAsStringSync();
    final rawLines = content.replaceAll('\r\n', '\n').split('\n');
    final nonEmptyLines = <({int lineNumber, String text})>[];
    for (var i = 0; i < rawLines.length; i++) {
      final trimmed = rawLines[i].trim();
      if (trimmed.isNotEmpty) {
        nonEmptyLines.add((lineNumber: i + 1, text: trimmed));
      }
    }

    if (nonEmptyLines.isEmpty) {
      return const CheckpointLoadResult(
        recordsByTaskKey: {},
        truncatedTrailingLine: false,
        lineCount: 0,
      );
    }

    final recordsByTaskKey = <String, BatchQuestionRecord>{};
    final validLines = <String>[];
    var truncatedTrailingLine = false;

    for (var i = 0; i < nonEmptyLines.length; i++) {
      final entry = nonEmptyLines[i];
      final isLast = i == nonEmptyLines.length - 1;
      try {
        final decoded = jsonDecode(entry.text);
        if (decoded is! Map) {
          throw const FormatException('JSONL 行必須為 JSON 物件');
        }
        final map = decoded.map((k, v) => MapEntry(k.toString(), v));
        final taskKey = (map['taskKey'] ?? '').toString().trim();
        final status = BatchOutcomeStatus.tryParse(map['status'] as String?);
        if (taskKey.isEmpty || status == null) {
          throw const FormatException('JSONL 行缺少合法 taskKey 或 status');
        }
        final record = BatchQuestionRecord.fromJson(map);
        recordsByTaskKey[record.taskKey] = record;
        validLines.add(entry.text);
      } on FormatException catch (e) {
        if (!isLast) {
          throw FormatException(
            'Checkpoint 第 ${entry.lineNumber} 行損毀（非最末行），拒絕續跑：${e.message}',
          );
        }
        truncatedTrailingLine = true;
        final warning =
            '警告：checkpoint 末行（第 ${entry.lineNumber} 行）格式殘缺已安全捨棄：${e.message}';
        if (onWarning != null) {
          onWarning(warning);
        } else {
          stderr.writeln(warning);
        }
      }
    }

    if (truncatedTrailingLine && rewriteTruncatedTail) {
      final cleaned = validLines.isEmpty ? '' : '${validLines.join('\n')}\n';
      final tmpFile = File('${file.path}.tmp');
      tmpFile.writeAsStringSync(cleaned, flush: true);
      tmpFile.renameSync(file.path);
    }

    return CheckpointLoadResult(
      recordsByTaskKey: Map<String, BatchQuestionRecord>.unmodifiable(
        recordsByTaskKey,
      ),
      truncatedTrailingLine: truncatedTrailingLine,
      lineCount: validLines.length,
    );
  }

  static Future<CheckpointStore> open(
    File file, {
    bool append = false,
  }) async {
    file.parent.createSync(recursive: true);
    if (append && file.existsSync()) {
      final len = file.lengthSync();
      if (len > 0) {
        final raf = file.openSync(mode: FileMode.read);
        int lastByte;
        try {
          raf.setPositionSync(len - 1);
          lastByte = raf.readByteSync();
        } finally {
          raf.closeSync();
        }
        if (lastByte != 0x0A) {
          file.writeAsStringSync('\n', mode: FileMode.append, flush: true);
        }
      }
    }
    final sink = file.openWrite(
      mode: append ? FileMode.append : FileMode.write,
      encoding: utf8,
    );
    return CheckpointStore._(file, sink);
  }

  Future<void> append(BatchQuestionRecord record) {
    final next = _writeQueue.then((_) async {
      if (_closed) {
        throw StateError('CheckpointStore 已關閉，無法寫入 ${record.taskKey}');
      }
      _sink.writeln(jsonEncode(record.toJson()));
      await _sink.flush();
    });
    _writeQueue = next.catchError((_) {});
    return next;
  }

  Future<void> close() async {
    await _writeQueue;
    if (_closed) return;
    _closed = true;
    await _sink.flush();
    await _sink.close();
  }
}
