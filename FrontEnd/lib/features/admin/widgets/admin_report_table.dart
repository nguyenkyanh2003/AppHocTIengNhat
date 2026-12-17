import 'package:flutter/material.dart';

import '../../../shared/widgets/adaptive_table.dart';
import '../models/admin_report.dart';
import '../providers/admin_reports_provider.dart';
import '../utils/admin_format.dart';
import 'admin_report_actions.dart';
import 'admin_report_style.dart';

/// Cột bảng báo cáo trên vùng rộng; cùng dữ liệu với thẻ ở màn hẹp.
List<AdaptiveColumn<AdminReport>> adminReportColumns() => [
      AdaptiveColumn(
        label: 'Tiêu đề',
        minWidth: 240,
        cell: (context, item) => Text(item.report.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      AdaptiveColumn(
        label: 'Người gửi',
        minWidth: 160,
        cell: (context, item) => Text(item.reporter, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      AdaptiveColumn(
        label: 'Loại',
        width: 120,
        cell: (context, item) => Text(AdminReportsProvider.types[item.report.type] ?? item.report.type),
      ),
      AdaptiveColumn(
        label: 'Ngày gửi',
        width: 110,
        cell: (context, item) => Text(adminDate(item.report.createdAt)),
      ),
      AdaptiveColumn(
        label: 'Trạng thái',
        width: 130,
        cell: (context, item) => Align(
          alignment: Alignment.centerLeft,
          child: AdminReportStatusBadge(status: item.report.status),
        ),
      ),
      AdaptiveColumn(
        label: 'Thao tác',
        width: 72,
        alignEnd: true,
        cell: (context, item) => AdminReportMenu(item: item),
      ),
    ];
