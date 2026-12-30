import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/transaction.dart' as model;
import 'advanced_reports_screen.dart';
import 'yearly_report_screen.dart';
import 'edit_transaction_screen.dart';
import '../services/translation_helper.dart';
import 'package:exoda/l10n/app_localizations.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final TextEditingController _searchController = TextEditingController();

  List<model.Transaction> _transactions = [];
  bool _isLoading = true;

  // Filter options
  String _selectedDirection = 'all'; // 'all', 'payment', 'receipt'
  String _selectedPeriod =
      'all'; // 'all', 'today', 'thisWeek', 'thisMonth', 'custom'
  String _selectedPaymentMethod = 'all'; // 'all', 'cash', 'creditCard'
  String _selectedSort =
      'date_desc'; // 'date_desc', 'date_asc', 'amount_desc', 'amount_asc'

  DateTime? _fromDate;
  DateTime? _toDate;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _calculateTotalPayments() {
    return _transactions
        .where((t) => t.direction == 'payment')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double _calculateTotalReceipts() {
    return _transactions
        .where((t) => t.direction == 'receipt')
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  void _setDateRangeFromPeriod() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'today':
        _fromDate = DateTime(now.year, now.month, now.day);
        _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'thisWeek':
        final monday = now.subtract(Duration(days: now.weekday - 1));
        _fromDate = DateTime(monday.year, monday.month, monday.day);
        _toDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'thisMonth':
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case 'all':
        _fromDate = null;
        _toDate = null;
        break;
      case 'custom':
        // Keep existing _fromDate and _toDate
        break;
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
    });

    _setDateRangeFromPeriod();

    String orderBy = 'date DESC';
    switch (_selectedSort) {
      case 'date_asc':
        orderBy = 'date ASC';
        break;
      case 'amount_desc':
        orderBy = 'amount DESC';
        break;
      case 'amount_asc':
        orderBy = 'amount ASC';
        break;
      default:
        orderBy = 'date DESC';
    }

    try {
      final transactions = await _databaseService.getTransactions(
        direction: _selectedDirection == 'all' ? null : _selectedDirection,
        paymentMethod:
            _selectedPaymentMethod == 'all' ? null : _selectedPaymentMethod,
        startDate: _fromDate,
        endDate: _toDate,
        searchQuery: _searchController.text.trim(),
        orderBy: orderBy,
      );

      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // تجميع الحركات المالية حسب التاريخ لسهولة التصفح
  Map<String, List<model.Transaction>> _groupTransactionsByDate() {
    final Map<String, List<model.Transaction>> grouped = {};
    for (var tx in _transactions) {
      final key = DateFormat('yyyy-MM-dd').format(tx.date);
      grouped.putIfAbsent(key, () => []).add(tx);
    }
    return grouped;
  }

  String _formatDateHeader(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final txDate = DateTime(date.year, date.month, date.day);

      if (txDate == today) {
        return 'اليوم - ${DateFormat('dd MMMM yyyy', 'ar').format(date)}';
      } else if (txDate == yesterday) {
        return 'أمس - ${DateFormat('dd MMMM yyyy', 'ar').format(date)}';
      } else {
        return DateFormat('EEEE dd MMMM yyyy', 'ar').format(date);
      }
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;
    final currency = tr.currency.isNotEmpty ? tr.currency : 'ريال';
    final groupedTxs = _groupTransactionsByDate();

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.reportsTitle),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AdvancedReportsScreen(),
                ),
              );
            },
            tooltip: tr.advancedReportsTitle,
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const YearlyReportScreen(),
                ),
              );
            },
            tooltip: 'Yearly Report',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'ترتيب الحركات',
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
              _loadTransactions();
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'date_desc',
                child: Text('التاريخ: الأحدث أولاً'),
              ),
              const PopupMenuItem(
                value: 'date_asc',
                child: Text('التاريخ: الأقدم أولاً'),
              ),
              const PopupMenuItem(
                value: 'amount_desc',
                child: Text('المبلغ: الأعلى أولاً'),
              ),
              const PopupMenuItem(
                value: 'amount_asc',
                child: Text('المبلغ: الأقل أولاً'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // شريط البحث المباشر
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'بحث في الجهات، الملاحظات، أو الأنواع...',
                prefixIcon: const Icon(Icons.search, color: Colors.teal),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _loadTransactions();
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onChanged: (value) => _loadTransactions(),
            ),
          ),

          // شريط الفلاتر السريعة
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                // Direction filter
                _buildFilterChip('الكل', _selectedDirection == 'all', () {
                  setState(() => _selectedDirection = 'all');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('مصاريف 🔴', _selectedDirection == 'payment',
                    () {
                  setState(() => _selectedDirection = 'payment');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('مقبوضات 🟢', _selectedDirection == 'receipt',
                    () {
                  setState(() => _selectedDirection = 'receipt');
                  _loadTransactions();
                }),
                const SizedBox(width: 12),
                Container(width: 1, height: 24, color: Colors.grey.shade300),
                const SizedBox(width: 12),
                // Payment Method filter
                _buildFilterChip(
                    'كاش 💵',
                    _selectedPaymentMethod == 'Cash' ||
                        _selectedPaymentMethod == 'كاش', () {
                  setState(() {
                    _selectedPaymentMethod =
                        (_selectedPaymentMethod == 'Cash' ||
                                _selectedPaymentMethod == 'كاش')
                            ? 'all'
                            : 'Cash';
                  });
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip(
                    'فيزا/مدى 💳',
                    _selectedPaymentMethod == 'Credit Card' ||
                        _selectedPaymentMethod == 'فيزا', () {
                  setState(() {
                    _selectedPaymentMethod =
                        (_selectedPaymentMethod == 'Credit Card' ||
                                _selectedPaymentMethod == 'فيزا')
                            ? 'all'
                            : 'Credit Card';
                  });
                  _loadTransactions();
                }),
                const SizedBox(width: 12),
                Container(width: 1, height: 24, color: Colors.grey.shade300),
                const SizedBox(width: 12),
                // Period filter
                _buildFilterChip('كل الفترات', _selectedPeriod == 'all', () {
                  setState(() => _selectedPeriod = 'all');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('اليوم', _selectedPeriod == 'today', () {
                  setState(() => _selectedPeriod = 'today');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('هذا الأسبوع', _selectedPeriod == 'thisWeek',
                    () {
                  setState(() => _selectedPeriod = 'thisWeek');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('هذا الشهر', _selectedPeriod == 'thisMonth',
                    () {
                  setState(() => _selectedPeriod = 'thisMonth');
                  _loadTransactions();
                }),
                const SizedBox(width: 6),
                _buildFilterChip('فترة مخصصة 📅', _selectedPeriod == 'custom',
                    () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                    initialDateRange: _fromDate != null && _toDate != null
                        ? DateTimeRange(start: _fromDate!, end: _toDate!)
                        : null,
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedPeriod = 'custom';
                      _fromDate = picked.start;
                      _toDate = picked.end;
                    });
                    _loadTransactions();
                  }
                }),
              ],
            ),
          ),

          // بطاقات الملخص المالي
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.red.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.red.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      child: Column(
                        children: [
                          Text(tr.payments,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.red.shade700)),
                          const SizedBox(height: 2),
                          Text(
                            '${_calculateTotalPayments().toStringAsFixed(2)} $currency',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    color: Colors.green.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.green.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      child: Column(
                        children: [
                          Text(tr.receipts,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.green.shade700)),
                          const SizedBox(height: 2),
                          Text(
                            '${_calculateTotalReceipts().toStringAsFixed(2)} $currency',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Card(
                    color: Colors.blue.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.blue.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      child: Column(
                        children: [
                          Text(tr.net,
                              style: TextStyle(
                                  fontSize: 12, color: Colors.blue.shade700)),
                          const SizedBox(height: 2),
                          Text(
                            '${(_calculateTotalReceipts() - _calculateTotalPayments()).toStringAsFixed(2)} $currency',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // قائمة الحركات المجمعة حسب التاريخ
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _transactions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off,
                                size: 54, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              tr.noTransactionsYet,
                              style: TextStyle(
                                  fontSize: 15, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: groupedTxs.keys.length,
                        itemBuilder: (context, index) {
                          final dateKey = groupedTxs.keys.elementAt(index);
                          final txList = groupedTxs[dateKey]!;
                          final dayTotal = txList.fold(
                            0.0,
                            (sum, t) =>
                                sum +
                                (t.direction == 'payment'
                                    ? -t.amount
                                    : t.amount),
                          );

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ترويسة اليوم
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 12, bottom: 6),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatDateHeader(dateKey),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.teal.shade800,
                                      ),
                                    ),
                                    Text(
                                      '${dayTotal > 0 ? '+' : ''}${dayTotal.toStringAsFixed(2)} $currency',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: dayTotal < 0
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ...txList.map((tx) =>
                                  _buildTransactionCard(tx, tr, currency)),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: isSelected,
      onSelected: (_) => onTap(),
      selectedColor: Colors.teal.shade100,
      backgroundColor: Colors.grey.shade100,
    );
  }

  Widget _buildTransactionCard(
      model.Transaction transaction, AppLocalizations tr, String currency) {
    final isPayment = transaction.direction == 'payment';
    final color = isPayment ? Colors.red : Colors.green;
    final icon = isPayment ? Icons.arrow_downward : Icons.arrow_upward;
    final hasNotes = transaction.notes != null && transaction.notes!.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showTransactionOptions(transaction),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: color.withValues(alpha: 0.1),
                    child: Icon(icon, color: color, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getDisplayName(transaction.entity, null, tr),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${getDisplayName(transaction.type, null, tr)} • ${getPaymentMethodDisplayName(transaction.paymentMethod, null, tr)} • ${DateFormat('HH:mm').format(transaction.date)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isPayment ? '-' : '+'}${transaction.amount.toStringAsFixed(2)} $currency',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (hasNotes)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notes, size: 14, color: Colors.amber.shade800),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          transaction.notes!,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.amber.shade900,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTransactionOptions(model.Transaction transaction) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.blue),
              title: const Text('تعديل الحركة'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditTransactionScreen(
                      transaction: transaction,
                      onTransactionUpdated: _loadTransactions,
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('حذف الحركة'),
              onTap: () async {
                Navigator.pop(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('تأكيد الحذف'),
                    content: const Text('هل أنت متأكد من حذف هذه الحركة؟'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('إلغاء'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('حذف'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true && transaction.id != null) {
                  await _databaseService.deleteTransaction(transaction.id!);
                  _loadTransactions();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
