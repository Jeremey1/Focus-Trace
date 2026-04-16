import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/cpt_trial_result.dart';
import '../models/session_record.dart';

class ExportService {
  static Future<void> shareCsv({
    required SessionRecord session,
    List<NBackBlockResult> nbackBlocks = const [],
    List<CptTrialResult> cptTrials = const [],
  }) async {
    final csv = _buildCsv(session: session, nbackBlocks: nbackBlocks, cptTrials: cptTrials);
    final timestamp = DateFormat('yyyyMMdd_HHmm').format(session.startedAt);
    await Share.share(csv, subject: 'FocusTrace_$timestamp');
  }

  static Future<void> sharePdf({
    required SessionRecord session,
    List<NBackBlockResult> nbackBlocks = const [],
    List<CptTrialResult> cptTrials = const [],
  }) async {
    final bytes = await _buildPdf(session: session, nbackBlocks: nbackBlocks, cptTrials: cptTrials);
    final timestamp = DateFormat('yyyyMMdd_HHmm').format(session.startedAt);
    await Printing.sharePdf(bytes: bytes, filename: 'FocusTrace_$timestamp.pdf');
  }

  static String _buildCsv({
    required SessionRecord session,
    required List<NBackBlockResult> nbackBlocks,
    required List<CptTrialResult> cptTrials,
  }) {
    final b = StringBuffer();
    b.writeln('session_id,started_at,test_type,protocol_tag,notes,accuracy_pct,omissions,commissions,mean_rt_ms,rtv_ms,nback_start_n,nback_peak_n');
    b.writeln('${session.id ?? ''},${session.startedAt.toIso8601String()},${session.testType.name},${session.protocolTag.name},"${session.notes.replaceAll('"', '""')}",${session.accuracyPct.toStringAsFixed(2)},${session.omissions},${session.commissions},${session.meanRtMs.toStringAsFixed(2)},${session.rtvMs.toStringAsFixed(2)},${session.nbackStartN},${session.nbackPeakN}');

    if (nbackBlocks.isNotEmpty) {
      b.writeln();
      b.writeln('block_index,n_level,hits,targets,non_targets,omissions,commissions,accuracy_pct,mean_rt_ms,rtv_ms');
      for (final block in nbackBlocks) {
        b.writeln('${block.blockIndex},${block.nLevel},${block.hits},${block.targets},${block.nonTargets},${block.omissions},${block.commissions},${block.accuracyPct.toStringAsFixed(2)},${block.meanRtMs.toStringAsFixed(2)},${block.rtvMs.toStringAsFixed(2)}');
      }
    }

    if (cptTrials.isNotEmpty) {
      b.writeln();
      b.writeln('trial_index,stimulus_letter,is_target,responded,reaction_time_ms,isi_ms,isi_bin');
      for (final trial in cptTrials) {
        b.writeln('${trial.trialIndex},${trial.stimulusLetter},${trial.isTarget ? 1 : 0},${trial.responded ? 1 : 0},${trial.reactionTimeMs?.toStringAsFixed(2) ?? ''},${trial.isiMs},${trial.isiBin}');
      }
    }
    return b.toString();
  }

  static Future<Uint8List> _buildPdf({
    required SessionRecord session,
    required List<NBackBlockResult> nbackBlocks,
    required List<CptTrialResult> cptTrials,
  }) async {
    final doc = pw.Document();
    final timestamp = DateFormat('yyyy-MM-dd HH:mm').format(session.startedAt);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(level: 0, child: pw.Text('FocusTrace Session Report')),
          pw.Text('Date: $timestamp'),
          pw.Text('Test: ${session.testType.name.toUpperCase()}'),
          pw.Text('Protocol: ${session.protocolTag.name}'),
          if (session.notes.isNotEmpty) pw.Text('Notes: ${session.notes}'),
          pw.SizedBox(height: 12),
          pw.Text('Summary', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Bullet(text: 'Accuracy: ${session.accuracyPct.toStringAsFixed(1)}%'),
          pw.Bullet(text: 'Omissions: ${session.omissions}'),
          pw.Bullet(text: 'Commissions: ${session.commissions}'),
          pw.Bullet(text: 'Mean RT: ${session.meanRtMs.toStringAsFixed(1)} ms'),
          pw.Bullet(text: 'RT Variability: ${session.rtvMs.toStringAsFixed(1)} ms'),
          if (session.testType == TestType.nback)
            pw.Bullet(text: 'N level: start ${session.nbackStartN}, peak ${session.nbackPeakN}'),
          if (nbackBlocks.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('N-Back Blocks', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.TableHelper.fromTextArray(
              headers: ['Block', 'N', 'Hits', 'Omissions', 'Commissions', 'Acc %', 'Mean RT', 'RTV'],
              data: nbackBlocks
                  .map((b) => [
                        b.blockIndex,
                        b.nLevel,
                        b.hits,
                        b.omissions,
                        b.commissions,
                        b.accuracyPct.toStringAsFixed(1),
                        b.meanRtMs.toStringAsFixed(1),
                        b.rtvMs.toStringAsFixed(1),
                      ])
                  .toList(),
            ),
          ],
          if (cptTrials.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('CPT Trials Recorded: ${cptTrials.length}'),
          ],
        ],
      ),
    );
    return doc.save();
  }
}
