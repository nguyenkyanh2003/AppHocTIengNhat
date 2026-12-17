import '../../../core/state/paged_list.dart';
import '../../../core/state/view_state.dart';
import '../models/admin_transaction.dart';
import '../services/admin_service.dart';
import 'admin_screen_provider.dart';

/// Giao dịch chờ duyệt và lịch sử thanh toán, lọc theo trạng thái phía server.
class AdminTransactionsProvider extends AdminScreenProvider {
  AdminTransactionsProvider({AdminService? service}) : _service = service ?? AdminService();

  static const statuses = {
    'pending': 'Chờ xử lý',
    'processing': 'Đang xử lý',
    'completed': 'Hoàn thành',
    'failed': 'Thất bại',
    'refunded': 'Hoàn tiền',
    'cancelled': 'Đã huỷ',
  };

  final AdminService _service;
  late final _transactions = PagedList<AdminTransaction>(onChanged: notify);
  ViewState<AdminTransactionStats> _stats = const ViewState.idle();
  String? _status;

  ViewState<List<AdminTransaction>> get transactions => _transactions.state;
  bool get hasMore => _transactions.hasMore;
  bool get isLoadingMore => _transactions.isLoadingMore;
  String? get loadMoreError => _transactions.loadMoreError;
  bool get isRefreshing => _transactions.isRefreshing;
  ViewState<AdminTransactionStats> get stats => _stats;

  /// `null` là mọi trạng thái.
  String? get status => _status;

  /// Tải danh sách theo bộ lọc đang chọn cùng số liệu toàn hệ thống.
  Future<void> load() => Future.wait([_loadTransactions(), _loadStats()]);

  Future<void> loadMore() => _transactions.loadMore();

  Future<void> selectStatus(String? status) {
    _status = status;
    return _loadTransactions(keepCurrent: true);
  }

  Future<String?> updateStatus(AdminTransaction transaction, String status) => write(
        () => _service.updateTransactionStatus(transaction.id, status),
        refresh: () => Future.wait([_transactions.reload(keepCurrent: true), _loadStats()]),
      );

  Future<void> _loadTransactions({bool keepCurrent = false}) {
    final status = _status;
    return _transactions.load((page) => _service.transactions(page: page, status: status), keepCurrent: keepCurrent);
  }

  /// Số liệu chỉ là phần phụ: hỏng thì giữ số cũ, danh sách vẫn dùng được.
  Future<void> _loadStats() async {
    final result = await ViewState.guard(_service.transactionStats);
    if (result.hasData || !_stats.hasData) _stats = result;
    notify();
  }
}
