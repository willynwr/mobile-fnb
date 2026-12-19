import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../access/access_controller.dart';
import 'models.dart';

export '../../core/uuid.dart';

/// Token karyawan yang sedang masuk; kosong bila masuk tanpa internet.
String? _token(Ref ref) {
  final state = ref.watch(accessProvider).value;
  return state is SignedIn ? state.employee.token : null;
}

class SelectedPeriod extends Notifier<FinancePeriod> {
  @override
  FinancePeriod build() {
    final now = DateTime.now();
    return FinancePeriod.month(now.year, now.month);
  }

  void select(FinancePeriod period) => state = period;
}

final financePeriodProvider = NotifierProvider<SelectedPeriod, FinancePeriod>(
  SelectedPeriod.new,
);

final financeProvider = FutureProvider.autoDispose<FinanceSummary>((ref) {
  final token = _token(ref);
  final period = ref.watch(financePeriodProvider);
  if (token == null) throw const ApiFailure.network();
  return ref.watch(apiClientProvider).financeSummary(token, period);
}, retry: (_, _) => null);

final monitorProvider = FutureProvider.autoDispose<Monitor>((ref) {
  final token = _token(ref);
  if (token == null) throw const ApiFailure.network();
  return ref.watch(apiClientProvider).monitor(token);
}, retry: (_, _) => null);

/// Pesan gagal yang menjelaskan apa yang harus dilakukan.
String financeError(Object error) => switch (error) {
  ApiFailure(isNetwork: true) =>
    'Pembukuan butuh internet. Sambungkan lalu masuk lagi dengan PIN.',
  ApiFailure(status: 401) => 'Sesi habis. Kunci lalu masuk lagi dengan PIN.',
  ApiFailure(status: 403) => 'Akun ini tidak punya izin pembukuan.',
  ApiFailure(:final message) => message,
  _ => 'Gagal memuat pembukuan.',
};
