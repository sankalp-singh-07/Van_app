import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../data/app_db.dart';
import '../../../data/service_tables.dart';
import '../../../l10n/app_localizations.dart';
import '../../map/directions.dart';
import '../../map/presentation/service_card.dart' show ServiceChips;
import '../../map/presentation/service_list.dart' show freshnessLine;
import '../photo.dart' show photoExistsCache, evictPhotoExists;
import 'detail_facts.dart';
import 'report_sheet.dart';

part 'service_detail_parts.dart';

/// One stop, in full — G3.
///
/// "Community-verified facts, no fluff." Everything on this screen is either a
/// fact from the data set with its source attached, or something a person said
/// with a date attached. There is no editorial, no rating out of five, and no
/// number without a provenance.
class ServiceDetailScreen extends ConsumerWidget {
  const ServiceDetailScreen({required this.servicePointId, super.key});

  final String servicePointId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(serviceDetailProvider(servicePointId));

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        leading: BackButton(color: C.text, onPressed: () => popOrHome(context)),
      ),
      body: SafeArea(
        child: switch (async) {
          AsyncData(value: null) => _Missing(id: servicePointId),
          AsyncData(:final value?) => _Detail(detail: value),
          // A read failure is not a missing stop: "we don't have this stop"
          // over data that exists sends the user away from a working answer.
          AsyncError() => const _LoadFailed(),
          // Static, not a spinner — one frame on a real device, and an
          // indeterminate animation keeps every widget test from settling.
          _ => Center(
            child: Text('…', style: mono(size: 14, color: C.dim)),
          ),
        },
      ),
    );
  }
}

/// A stop and everything said about it.
typedef ServiceDetail = ({
  ServicePoint point,
  Map<String, String> attributes,
  List<ServiceReportRow> reports,
});

final serviceDetailProvider = StreamProvider.family<ServiceDetail?, String>((
  ref,
  id,
) async* {
  final repo = ref.watch(serviceRepoProvider);
  final contributions = ref.watch(contributionRepoProvider);

  await for (final reports in contributions.watchFor(id)) {
    final row = await repo.byId(id);
    if (row == null) {
      yield null;
      continue;
    }
    yield (point: row.point, attributes: row.attributes, reports: reports);
  }
});
