import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/api_client.dart';
import '../access/access_controller.dart';
import 'finance_controller.dart';
import 'models.dart';
import 'report.dart';

/// Membagikan atau menyimpan file; diganti saat tes.
typedef FileSharer = Future<void> Function(
  Report report,
  String business, {
  required bool pdf,
});

final fileSharerProvider = Provider<FileSharer>(
  (ref) => (report, business, {required pdf}) async {
    if (pdf) {
      await Printing.sharePdf(
        bytes: await report.pdf(business),
        filename: '${report.fileName}.pdf',
      );
    } else {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(report.csv(), mimeType: 'text/csv')],
          fileNameOverrides: ['${report.fileName}.csv'],
          downloadFallbackEnabled: true,
        ),
      );
    }
  },
);

typedef ReportBuilder = Future<Report> Function(
  ApiClient api,
  String token,
  FinancePeriod period,
);

/// Tombol ekspor di AppBar: PDF atau CSV (Excel) untuk periode yang dipilih.
class ExportButton extends ConsumerWidget {
  const ExportButton(this.report, {super.key});

  final ReportBuilder report;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<bool>(
    tooltip: 'Ekspor',
    icon: const Icon(Icons.file_download_outlined),
    onSelected: (pdf) async {
      final access = ref.read(accessProvider).value;
      if (access is! SignedIn) return;
      final messenger = ScaffoldMessenger.of(context);
      try {
        final token = access.employee.token;
        if (token == null) throw const ApiFailure.network();
        final result = await report(
          ref.read(apiClientProvider),
          token,
          ref.read(financePeriodProvider),
        );
        await ref.read(fileSharerProvider)(
          result,
          access.device.businessName,
          pdf: pdf,
        );
      } on Exception catch (e) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              e is ApiFailure ? financeError(e) : 'Ekspor gagal. Coba lagi.',
            ),
          ),
        );
      }
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: true, child: Text('Ekspor PDF')),
      PopupMenuItem(value: false, child: Text('Ekspor Excel (CSV)')),
    ],
  );
}
