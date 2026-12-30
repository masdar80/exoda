import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/database_service.dart';
import 'package:exoda/l10n/app_localizations.dart';
import '../services/translation_helper.dart';
import '../models/entity.dart';
import '../models/transaction.dart' as model;

class AdvancedReportsScreen extends StatefulWidget {
  const AdvancedReportsScreen({super.key});

  @override
  State<AdvancedReportsScreen> createState() => _AdvancedReportsScreenState();
}

class _AdvancedReportsScreenState extends State<AdvancedReportsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  int _selectedIndex = 0;

  // Date filter variables
  DateTime? _chartStartDate;
  DateTime? _chartEndDate;
  String _selectedPeriod = 'thisMonth';

  // Month-vs-Month comparison variables
  int _firstMonth = DateTime.now().month;
  int _firstYear = DateTime.now().year;
  int _secondMonth = DateTime.now().month == 1 ? 12 : DateTime.now().month - 1;
  int _secondYear =
      DateTime.now().month == 1 ? DateTime.now().year - 1 : DateTime.now().year;

  // Category Monthly Trend variables
  String? _trendCategory;
  int _trendYear = DateTime.now().year;
  List<Entity> _availableEntities = [];

  // Year-over-Year variables
  int _yoyMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    _setDateRangeFromPeriod();
    _loadEntities();
  }

  Future<void> _loadEntities() async {
    final entities = await _databaseService.getEntities('payment');
    if (mounted) {
      setState(() {
        _availableEntities = entities.where((e) => !e.isSubcategory).toList();
        if (_trendCategory == null && _availableEntities.isNotEmpty) {
          _trendCategory = _availableEntities.first.name;
        }
      });
    }
  }

  void _setDateRangeFromPeriod() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 'thisMonth':
        _chartStartDate = DateTime(now.year, now.month, 1);
        _chartEndDate = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
      case 'lastMonth':
        _chartStartDate = DateTime(now.year, now.month - 1, 1);
        _chartEndDate = DateTime(now.year, now.month, 0, 23, 59, 59);
        break;
      case 'thisYear':
        _chartStartDate = DateTime(now.year, 1, 1);
        _chartEndDate = DateTime(now.year, 12, 31, 23, 59, 59);
        break;
      case 'lastYear':
        _chartStartDate = DateTime(now.year - 1, 1, 1);
        _chartEndDate = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        break;
      case 'custom':
        // Keep existing dates
        break;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.advancedReportsTitle),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildTabBar(tr),
          Expanded(
            child: _buildSelectedView(tr),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(AppLocalizations tr) {
    final tabs = [
      {'title': 'أين تذهب أموالي؟ 🎯', 'index': 0},
      {'title': 'توزيع المصاريف 🥧', 'index': 1},
      {'title': 'تطور صنف عبر الأشهر 📈', 'index': 2},
      {'title': 'مقارنة الشهور 📊', 'index': 3},
      {'title': 'مقارنة السنوات 📅', 'index': 4},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: Colors.grey.shade100,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: tabs.map((t) {
            final isSelected = _selectedIndex == t['index'];
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ChoiceChip(
                label: Text(
                  t['title'] as String,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? Colors.white : Colors.grey.shade800,
                  ),
                ),
                selected: isSelected,
                selectedColor: Colors.teal,
                backgroundColor: Colors.white,
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedIndex = t['index'] as int);
                  }
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSelectedView(AppLocalizations tr) {
    switch (_selectedIndex) {
      case 0:
        return _buildWhereMoneyGoesView(tr);
      case 1:
        return _buildPieChartView(tr);
      case 2:
        return _buildCategoryTrendView(tr);
      case 3:
        return _buildMonthlyComparisonView(tr);
      case 4:
        return _buildYearOverYearView(tr);
      default:
        return _buildWhereMoneyGoesView(tr);
    }
  }

  // ==========================================
  // التبويب 1: أين تذهب أموالي؟ (Where Does Money Go?)
  // ==========================================
  Widget _buildWhereMoneyGoesView(AppLocalizations tr) {
    final currency = tr.currency.isNotEmpty ? tr.currency : 'ريال';
    return Column(
      children: [
        _buildPeriodSelector(tr),
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _databaseService.getWhereMoneyGoesAnalysis(
              startDate: _chartStartDate,
              endDate: _chartEndDate,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData ||
                  (snapshot.data!['totalSpent'] as double) == 0.0) {
                return Center(child: Text(tr.noDataForPeriod));
              }

              final data = snapshot.data!;
              final double totalSpent = data['totalSpent'] as double;
              final double dailyAverage = data['dailyAverage'] as double;
              final int txCount = data['transactionCount'] as int;
              final List<Map<String, dynamic>> topCategories =
                  data['topCategories'] as List<Map<String, dynamic>>;
              final List<Map<String, dynamic>> paretoCategories =
                  data['paretoCategories'] as List<Map<String, dynamic>>;
              final List<model.Transaction> topTransactions =
                  data['topTransactions'] as List<model.Transaction>;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // KPI Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricCard(
                          title: 'إجمالي المصروفات',
                          value: '${totalSpent.toStringAsFixed(1)} $currency',
                          color: Colors.red,
                          icon: Icons.account_balance_wallet,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'المعدل اليومي',
                          value: '${dailyAverage.toStringAsFixed(1)} $currency',
                          color: Colors.orange,
                          icon: Icons.speed,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildMetricCard(
                          title: 'عدد الحركات',
                          value: '$txCount',
                          color: Colors.teal,
                          icon: Icons.receipt_long,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Pareto Insight Card
                  Card(
                    color: Colors.amber.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.amber.shade300),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.lightbulb,
                                  color: Colors.amber.shade900, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                'تحليل باريتو (قاعدة 80/20 المالية):',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber.shade900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'تتركز أغلب مصروفاتك (~80%) في البنود التالية فقط، والترشيد فيها سيصنع الفارق الأكبر في ميزانيتك:',
                            style: TextStyle(
                                fontSize: 12, color: Colors.amber.shade900),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: paretoCategories.map((p) {
                              final pcent = (p['percentage'] as double)
                                  .toStringAsFixed(1);
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border:
                                      Border.all(color: Colors.amber.shade400),
                                ),
                                child: Text(
                                  '${p['name']} ($pcent%)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade900,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Top Spending Categories Breakdown
                  Text(
                    'أعلى مصارف أموالك (ترتيب تنازلي):',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...topCategories.map((cat) {
                    final amount = cat['amount'] as double;
                    final pcent = cat['percentage'] as double;
                    final ratio = totalSpent > 0 ? amount / totalSpent : 0.0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  getDisplayName(
                                      cat['name'] as String, null, tr),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14),
                                ),
                                Text(
                                  '${amount.toStringAsFixed(2)} $currency (${pcent.toStringAsFixed(1)}%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade800,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                backgroundColor: Colors.grey.shade200,
                                color: _getBarColor(ratio),
                                minHeight: 8,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Top individual transactions
                  if (topTransactions.isNotEmpty) ...[
                    Text(
                      'أكبر الحركات الفردية في هذه الفترة:',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...topTransactions.map((tx) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.red,
                            radius: 16,
                            child: Icon(Icons.arrow_downward,
                                color: Colors.white, size: 16),
                          ),
                          title: Text(
                            getDisplayName(tx.entity, null, tr),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${DateFormat('dd/MM/yyyy').format(tx.date)}${tx.notes != null ? ' • ${tx.notes}' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            '${tx.amount.toStringAsFixed(2)} $currency',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Color _getBarColor(double ratio) {
    if (ratio > 0.4) return Colors.red;
    if (ratio > 0.2) return Colors.orange;
    if (ratio > 0.1) return Colors.amber;
    return Colors.teal;
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(title,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.bold, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // التبويب 2: توزيع المصاريف (Pie Chart)
  // ==========================================
  Widget _buildPieChartView(AppLocalizations tr) {
    return Column(
      children: [
        _buildPeriodSelector(tr),
        Expanded(
          child: FutureBuilder<Map<String, double>>(
            future: _getExpensesByCategory(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(child: Text(tr.noDataForPeriod));
              }

              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      tr.expensesByCategoryTitle,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sections: _buildPieChartSections(snapshot.data!),
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildLegend(snapshot.data!),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ==========================================
  // التبويب 3: مسار صنف معين عبر شهور السنة
  // ==========================================
  Widget _buildCategoryTrendView(AppLocalizations tr) {
    final currency = tr.currency.isNotEmpty ? tr.currency : 'ريال';
    return Column(
      children: [
        Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'اختر الصنف لمتابعة مساره',
                      border: OutlineInputBorder(),
                    ),
                    value: _trendCategory,
                    items: _availableEntities.map((e) {
                      return DropdownMenuItem<String>(
                        value: e.name,
                        child:
                            Text(getDisplayName(e.name, e.translationKey, tr)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _trendCategory = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                      labelText: 'السنة',
                      border: OutlineInputBorder(),
                    ),
                    value: _trendYear,
                    items:
                        List.generate(5, (index) => DateTime.now().year - index)
                            .map((y) {
                      return DropdownMenuItem<int>(
                        value: y,
                        child: Text('$y'),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _trendYear = val);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _trendCategory == null
              ? const Center(child: Text('يرجى اختيار صنف'))
              : FutureBuilder<List<double>>(
                  future: _databaseService.getCategoryMonthlyTrend(
                    category: _trendCategory!,
                    year: _trendYear,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData ||
                        snapshot.data!.every((v) => v == 0.0)) {
                      return Center(
                          child: Text(
                              'لا توجد مصاريف لصنف "$_trendCategory" في عام $_trendYear'));
                    }

                    final monthlyData = snapshot.data!;
                    final totalYear =
                        monthlyData.fold(0.0, (sum, val) => sum + val);
                    final maxVal = monthlyData.reduce((a, b) => a > b ? a : b);

                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            'مسار مصروفات "$_trendCategory" في $_trendYear (الإجمالي: ${totalYear.toStringAsFixed(2)} $currency)',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: BarChart(
                              BarChartData(
                                maxY: maxVal > 0 ? maxVal * 1.2 : 100,
                                titlesData: FlTitlesData(
                                  topTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  rightTitles: const AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (val, meta) {
                                        final m = val.toInt();
                                        if (m >= 1 && m <= 12) {
                                          return Padding(
                                            padding:
                                                const EdgeInsets.only(top: 4),
                                            child: Text('$m',
                                                style: const TextStyle(
                                                    fontSize: 10)),
                                          );
                                        }
                                        return const Text('');
                                      },
                                    ),
                                  ),
                                ),
                                barGroups: List.generate(12, (index) {
                                  return BarChartGroupData(
                                    x: index + 1,
                                    barRods: [
                                      BarChartRodData(
                                        toY: monthlyData[index],
                                        color: Colors.teal,
                                        width: 14,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'أشهر السنة: 1 (يناير) إلى 12 (ديسمبر)',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ==========================================
  // التبويب 4: مقارنة الشهور تفصيلياً
  // ==========================================
  Widget _buildMonthlyComparisonView(AppLocalizations tr) {
    final currency = tr.currency.isNotEmpty ? tr.currency : 'ريال';
    return Column(
      children: [
        _buildComparisonSelector(tr),
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _databaseService.getMonthOverMonthSummary(
              month1: _firstMonth,
              year1: _firstYear,
              month2: _secondMonth,
              year2: _secondYear,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData ||
                  (snapshot.data!['total1'] == 0.0 &&
                      snapshot.data!['total2'] == 0.0)) {
                return Center(child: Text(tr.noDataForComparison));
              }

              final data = snapshot.data!;
              final double t1 = data['total1'] as double;
              final double t2 = data['total2'] as double;
              final double diff = data['diff'] as double;
              final double pcent = data['percentChange'] as double;
              final categories =
                  data['categories'] as List<Map<String, dynamic>>;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // KPI comparison card
                  Card(
                    color: Colors.blue.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.blue.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(
                                      '${_getMonthName(_firstMonth)} $_firstYear',
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.blue)),
                                  const SizedBox(height: 4),
                                  Text('${t1.toStringAsFixed(2)} $currency',
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const Icon(Icons.compare_arrows,
                                  size: 28, color: Colors.blue),
                              Column(
                                children: [
                                  Text(
                                      '${_getMonthName(_secondMonth)} $_secondYear',
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.red)),
                                  const SizedBox(height: 4),
                                  Text('${t2.toStringAsFixed(2)} $currency',
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'الفارق: ${diff > 0 ? '+' : ''}${diff.toStringAsFixed(2)} $currency (${diff > 0 ? '+' : ''}${pcent.toStringAsFixed(1)}%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: diff > 0
                                      ? Colors.red.shade800
                                      : Colors.green.shade800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Text('المقارنة حسب التصنيفات:',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),

                  ...categories.map((c) {
                    final m1 = c['month1'] as double;
                    final m2 = c['month2'] as double;
                    final d = c['diff'] as double;
                    final p = c['percentChange'] as double;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                    getDisplayName(
                                        c['category'] as String, null, tr),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold)),
                                Text(
                                  '${d > 0 ? '+' : ''}${d.toStringAsFixed(1)} $currency (${d > 0 ? '+' : ''}${p.toStringAsFixed(1)}%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: d > 0 ? Colors.red : Colors.green,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                    'الشهر 1: ${m1.toStringAsFixed(1)} $currency',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.blue)),
                                Text(
                                    'الشهر 2: ${m2.toStringAsFixed(1)} $currency',
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.red)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  // ==========================================
  // التبويب 5: مقارنة نفس الشهر عبر سنوات متعددة (Year-over-Year)
  // ==========================================
  Widget _buildYearOverYearView(AppLocalizations tr) {
    final currency = tr.currency.isNotEmpty ? tr.currency : 'ريال';
    final currentYear = DateTime.now().year;
    final years = [currentYear - 2, currentYear - 1, currentYear];

    return Column(
      children: [
        Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Text('اختر الشهر لمقارنة السنوات:',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                    value: _yoyMonth,
                    items: List.generate(12, (index) => index + 1).map((m) {
                      return DropdownMenuItem<int>(
                        value: m,
                        child: Text(_getMonthName(m)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _yoyMonth = val);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<Map<int, double>>(
            future: _databaseService.getYearOverYearForMonth(
              month: _yoyMonth,
              years: years,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData ||
                  snapshot.data!.values.every((v) => v == 0.0)) {
                return Center(
                    child: Text(
                        'لا توجد بيانات مسجلة لشهر ${_getMonthName(_yoyMonth)} عبر السنوات'));
              }

              final yearTotals = snapshot.data!;
              final maxVal = yearTotals.values.reduce((a, b) => a > b ? a : b);

              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'مقارنة شهر (${_getMonthName(_yoyMonth)}) عبر السنوات',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: BarChart(
                        BarChartData(
                          maxY: maxVal > 0 ? maxVal * 1.2 : 100,
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, meta) {
                                  final y = val.toInt();
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text('$y',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12)),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: years.map((y) {
                            return BarChartGroupData(
                              x: y,
                              barRods: [
                                BarChartRodData(
                                  toY: yearTotals[y] ?? 0.0,
                                  color: y == currentYear
                                      ? Colors.teal
                                      : Colors.blueGrey,
                                  width: 24,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: years.map((y) {
                        final val = yearTotals[y] ?? 0.0;
                        return Expanded(
                          child: Card(
                            color: y == currentYear
                                ? Colors.teal.shade50
                                : Colors.grey.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                children: [
                                  Text('$y',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${val.toStringAsFixed(1)} $currency',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: y == currentYear
                                          ? Colors.teal.shade800
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // Common UI Widgets
  Widget _buildPeriodSelector(AppLocalizations tr) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: [
                _buildPeriodChip(tr, tr.thisMonth, 'thisMonth'),
                _buildPeriodChip(tr, tr.lastMonth, 'lastMonth'),
                _buildPeriodChip(tr, tr.thisYear, 'thisYear'),
                _buildPeriodChip(tr, tr.lastYear, 'lastYear'),
                _buildPeriodChip(tr, tr.customPeriod, 'custom'),
              ],
            ),
            if (_selectedPeriod == 'custom') ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => _selectDate(true),
                      child: Text(
                        _chartStartDate != null
                            ? DateFormat('dd/MM/yyyy').format(_chartStartDate!)
                            : tr.fromDate,
                      ),
                    ),
                  ),
                  Text(tr.to),
                  Expanded(
                    child: TextButton(
                      onPressed: () => _selectDate(false),
                      child: Text(
                        _chartEndDate != null
                            ? DateFormat('dd/MM/yyyy').format(_chartEndDate!)
                            : tr.toDate,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodChip(AppLocalizations tr, String label, String value) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: _selectedPeriod == value,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedPeriod = value;
            _setDateRangeFromPeriod();
          });
        }
      },
    );
  }

  Widget _buildComparisonSelector(AppLocalizations tr) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text('الشهر الأول',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue)),
                  DropdownButton<int>(
                    value: _firstMonth,
                    items: List.generate(12, (index) => index + 1).map((m) {
                      return DropdownMenuItem(
                          value: m,
                          child: Text(_getMonthName(m),
                              style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) => setState(() => _firstMonth = v!),
                  ),
                  DropdownButton<int>(
                    value: _firstYear,
                    items:
                        List.generate(5, (index) => DateTime.now().year - index)
                            .map((y) {
                      return DropdownMenuItem(
                          value: y,
                          child:
                              Text('$y', style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) => setState(() => _firstYear = v!),
                  ),
                ],
              ),
            ),
            const Text('مقارنة بـ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            Expanded(
              child: Column(
                children: [
                  Text('الشهر الثاني',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.red)),
                  DropdownButton<int>(
                    value: _secondMonth,
                    items: List.generate(12, (index) => index + 1).map((m) {
                      return DropdownMenuItem(
                          value: m,
                          child: Text(_getMonthName(m),
                              style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) => setState(() => _secondMonth = v!),
                  ),
                  DropdownButton<int>(
                    value: _secondYear,
                    items:
                        List.generate(5, (index) => DateTime.now().year - index)
                            .map((y) {
                      return DropdownMenuItem(
                          value: y,
                          child:
                              Text('$y', style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (v) => setState(() => _secondYear = v!),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, double> data) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.amber,
      Colors.pink,
      Colors.indigo,
      Colors.cyan,
    ];

    int colorIndex = 0;
    final total = data.values.fold(0.0, (sum, value) => sum + value);

    return data.entries.map((entry) {
      final percentage = (entry.value / total * 100);
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      return PieChartSectionData(
        color: color,
        value: entry.value,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 70,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildLegend(Map<String, double> data) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.amber,
      Colors.pink,
      Colors.indigo,
      Colors.cyan,
    ];

    int colorIndex = 0;
    final total = data.values.fold(0.0, (sum, value) => sum + value);

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: data.entries.map((entry) {
        final color = colors[colorIndex % colors.length];
        colorIndex++;
        final percentage = (entry.value / total * 100);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Text(
                '${getDisplayName(entry.key, null, AppLocalizations.of(context)!)}: ${percentage.toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _selectDate(bool isStartDate) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? (_chartStartDate ?? DateTime.now())
          : (_chartEndDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      setState(() {
        if (isStartDate) {
          _chartStartDate = date;
        } else {
          _chartEndDate = date;
        }
      });
    }
  }

  Future<Map<String, double>> _getExpensesByCategory() async {
    final transactions = await _databaseService.getTransactions(
      direction: 'payment',
      startDate: _chartStartDate,
      endDate: _chartEndDate,
    );

    final Map<String, double> categoryExpenses = {};
    for (var transaction in transactions) {
      categoryExpenses[transaction.entity] =
          (categoryExpenses[transaction.entity] ?? 0) + transaction.amount;
    }

    return categoryExpenses;
  }

  String _getMonthName(int month) {
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ];
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '$month';
  }
}
