import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/transaction.dart' as model;
import '../models/entity.dart';
import '../models/expense_type.dart';
import '../services/translation_helper.dart';
import 'package:exoda/l10n/app_localizations.dart';

class AddTransactionScreen extends StatefulWidget {
  final VoidCallback onTransactionAdded;

  const AddTransactionScreen({
    super.key,
    required this.onTransactionAdded,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  final DatabaseService _databaseService = DatabaseService();

  String _direction = 'payment';
  String? _paymentMethod;
  String? _selectedEntity;
  String? _selectedSubcategory;
  String? _selectedType;
  DateTime _selectedDate = DateTime.now();

  List<Entity> _entities = [];
  List<Entity> _subcategories = [];
  List<ExpenseType> _types = [];
  List<String> _paymentMethods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final entities = await _databaseService.getEntities(_direction);
      final types = await _databaseService.getExpenseTypes();
      final paymentMethods = await _databaseService.getPaymentMethods();
      final lastPM = await _databaseService.getSetting('last_payment_method');

      setState(() {
        _entities = entities.where((e) => !e.isSubcategory).toList();
        _types = types;
        _paymentMethods = paymentMethods;
        if (lastPM != null && _paymentMethods.contains(lastPM)) {
          _paymentMethod = lastPM;
        } else if (_paymentMethod == null && _paymentMethods.isNotEmpty) {
          _paymentMethod = _paymentMethods.first;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadSubcategories(
      AppLocalizations tr, String parentEntity) async {
    final subcategories = await _databaseService.getSubcategories(parentEntity);
    setState(() {
      _subcategories = subcategories;
      _selectedSubcategory = null;
    });
  }

  double? _parseAmountExpression(String text) {
    text = text.trim();
    if (text.isEmpty) return null;
    final direct = double.tryParse(text);
    if (direct != null) return direct;

    if (text.contains('+')) {
      final parts = text.split('+');
      double sum = 0;
      for (var p in parts) {
        final val = double.tryParse(p.trim());
        if (val == null) return null;
        sum += val;
      }
      return sum;
    }
    return null;
  }

  void _addQuickAmount(double value) {
    final current = _parseAmountExpression(_amountController.text) ?? 0.0;
    final newAmount = current + value;
    _amountController.text = newAmount % 1 == 0
        ? newAmount.toInt().toString()
        : newAmount.toStringAsFixed(2);
  }

  void _applyQuickPreset({
    required String entityName,
    required String typeName,
    String? note,
    double? defaultAmount,
  }) {
    setState(() {
      _direction = 'payment';
      final matchingEntity = _entities.firstWhere(
        (e) =>
            e.name.toLowerCase() == entityName.toLowerCase() ||
            (e.translationKey != null &&
                e.translationKey!.contains(entityName)),
        orElse: () => _entities.isNotEmpty
            ? _entities.first
            : Entity(name: entityName, type: 'payment'),
      );
      _selectedEntity = matchingEntity.name;

      final matchingType = _types.firstWhere(
        (t) =>
            t.name.toLowerCase() == typeName.toLowerCase() ||
            (t.translationKey != null &&
                t.translationKey!.contains(typeName)),
        orElse: () =>
            _types.isNotEmpty ? _types.first : ExpenseType(name: typeName),
      );
      _selectedType = matchingType.name;

      if (note != null) {
        _notesController.text = note;
      }
      if (defaultAmount != null) {
        _amountController.text = defaultAmount % 1 == 0
            ? defaultAmount.toInt().toString()
            : defaultAmount.toStringAsFixed(2);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم اختيار $entityName بنجاح'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildQuickPresetsBar(AppLocalizations tr) {
    final presets = [
      {'label': 'قهوة ☕', 'entity': 'مطعم', 'type': 'الأسرة', 'note': 'قهوة'},
      {
        'label': 'سوبرماركت 🛒',
        'entity': 'سوبر ماركت',
        'type': 'الأسرة',
        'note': 'مشتريات بقالة'
      },
      {
        'label': 'وقود ⛽',
        'entity': 'مواصلات',
        'type': 'السيارة',
        'note': 'بنزين',
        'amount': 100.0
      },
      {
        'label': 'مطعم 🍽️',
        'entity': 'مطعم',
        'type': 'الأسرة',
        'note': 'وجبة طعام'
      },
      {
        'label': 'صيدلية 💊',
        'entity': 'صيدلية',
        'type': 'الأسرة',
        'note': 'علاج وأدوية'
      },
      {
        'label': 'فواتير ⚡',
        'entity': 'فواتير',
        'type': 'البناء',
        'note': 'فاتورة'
      },
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text(
                'اختصارات يومية سريعة بنقرة واحدة',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: presets.map((p) {
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ActionChip(
                    avatar: const Icon(Icons.add, size: 14, color: Colors.teal),
                    label: Text(p['label'] as String,
                        style: const TextStyle(fontSize: 12)),
                    backgroundColor: Colors.teal.shade50,
                    side: BorderSide(color: Colors.teal.shade200),
                    onPressed: () => _applyQuickPreset(
                      entityName: p['entity'] as String,
                      typeName: p['type'] as String,
                      note: p['note'] as String?,
                      defaultAmount: p['amount'] as double?,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAmountButtons() {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          ActionChip(
            label:
                const Text('+10', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.teal.shade50,
            onPressed: () => _addQuickAmount(10),
          ),
          ActionChip(
            label:
                const Text('+50', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.teal.shade50,
            onPressed: () => _addQuickAmount(50),
          ),
          ActionChip(
            label:
                const Text('+100', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.teal.shade50,
            onPressed: () => _addQuickAmount(100),
          ),
          ActionChip(
            label:
                const Text('+500', style: TextStyle(fontWeight: FontWeight.bold)),
            backgroundColor: Colors.teal.shade50,
            onPressed: () => _addQuickAmount(500),
          ),
          ActionChip(
            label: const Text('مسح', style: TextStyle(color: Colors.red)),
            backgroundColor: Colors.red.shade50,
            onPressed: () => _amountController.clear(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.addTransactionTitle),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildQuickPresetsBar(tr),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.direction,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: Text(tr.payment),
                                    value: 'payment',
                                    groupValue: _direction,
                                    onChanged: (value) {
                                      setState(() {
                                        _direction = value!;
                                        _selectedEntity = null;
                                        _selectedSubcategory = null;
                                        _subcategories.clear();
                                      });
                                      _loadData();
                                    },
                                  ),
                                ),
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: Text(tr.receipt),
                                    value: 'receipt',
                                    groupValue: _direction,
                                    onChanged: (value) {
                                      setState(() {
                                        _direction = value!;
                                        _selectedEntity = null;
                                        _selectedSubcategory = null;
                                        _subcategories.clear();
                                      });
                                      _loadData();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr.entity,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _showAddEntityDialog,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text(tr.addEntity),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.teal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _selectedEntity,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                hintText: tr.pleaseSelectEntity,
                              ),
                              items: _entities.map((entity) {
                                return DropdownMenuItem<String>(
                                  value: entity.name,
                                  child: Text(getDisplayName(entity.name, entity.translationKey, tr)),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedEntity = value;
                                    _selectedSubcategory = null;
                                    _subcategories.clear();
                                  });
                                  if (value != tr.other) {
                                    _loadSubcategories(tr, value);
                                  } else {
                                    _showAddEntityDialog();
                                  }
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return tr.pleaseSelectEntity;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr.type,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _showAddTypeDialog,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text(tr.addType),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.teal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _selectedType,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                hintText: tr.pleaseSelectType,
                              ),
                              items: _types.map((type) {
                                return DropdownMenuItem<String>(
                                  value: type.name,
                                  child: Text(getDisplayName(type.name, type.translationKey, tr)),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedType = value;
                                  });
                                  if (value == tr.other) {
                                    _showAddTypeDialog();
                                  }
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return tr.pleaseSelectType;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr.paymentMethod,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _showAddPaymentMethodDialog,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text(tr.addPaymentMethod),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.teal,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              value: _paymentMethod,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                hintText: tr.pleaseSelectPaymentMethod,
                              ),
                              items: _paymentMethods.map((method) {
                                return DropdownMenuItem<String>(
                                  value: method,
                                  child: Text(getPaymentMethodDisplayName(method, null, tr)),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _paymentMethod = value;
                                  });
                                  if (value == 'آخر') {
                                    _showAddPaymentMethodDialog();
                                  }
                                }
                              },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return tr.pleaseSelectPaymentMethod;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.amount,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _amountController,
                              keyboardType: TextInputType.text,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                hintText: tr.pleaseEnterAmount,
                                suffixText: tr.currency,
                                helperText: 'يمكنك كتابة أرقام أو عمليات جمع مثل 15+30',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return tr.pleaseEnterAmount;
                                }
                                final amount = _parseAmountExpression(value);
                                if (amount == null) {
                                  return tr.pleaseEnterValidAmount;
                                }
                                if (amount <= 0) {
                                  return tr.amountMustBeGreaterThanZero;
                                }
                                return null;
                              },
                            ),
                            _buildQuickAmountButtons(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.notes,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _notesController,
                              maxLines: 3,
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                hintText: tr.notes,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr.date,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _selectDate,
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(),
                                  suffixIcon: Icon(Icons.calendar_today),
                                ),
                                child: Text(
                                  DateFormat('dd/MM/yyyy - HH:mm')
                                      .format(_selectedDate),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saveTransaction,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        tr.save,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  void _showAddEntityDialog() {
    final tr = AppLocalizations.of(context)!;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr.addEntity),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: tr.entityName,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _databaseService.insertEntity(
                  Entity(
                      name: controller.text.trim(),
                      type: _direction,
                      isSubcategory: false),
                );
                Navigator.pop(context);
                await _loadData();
                setState(() {
                  _selectedEntity = controller.text.trim();
                });
              }
            },
            child: Text(tr.save),
          ),
        ],
      ),
    );
  }

  void _showAddTypeDialog() {
    final tr = AppLocalizations.of(context)!;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr.addType),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: tr.typeName,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _databaseService.insertExpenseType(
                  ExpenseType(name: controller.text.trim()),
                );
                Navigator.pop(context);
                await _loadData();
                setState(() {
                  _selectedType = controller.text.trim();
                });
              }
            },
            child: Text(tr.save),
          ),
        ],
      ),
    );
  }

  void _showAddPaymentMethodDialog() {
    final tr = AppLocalizations.of(context)!;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr.addPaymentMethod),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: tr.paymentMethodName,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await _databaseService
                    .insertPaymentMethod(controller.text.trim());
                Navigator.pop(context);
                await _loadData();
                setState(() {
                  _paymentMethod = controller.text.trim();
                });
              }
            },
            child: Text(tr.save),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDate),
      );

      if (time != null) {
        setState(() {
          _selectedDate = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _saveTransaction() async {
    final tr = AppLocalizations.of(context)!;
    if (_formKey.currentState!.validate()) {
      if (_selectedEntity == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr.pleaseSelectEntity),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedType == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr.pleaseSelectType),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      try {
        final parsedAmount = _parseAmountExpression(_amountController.text) ??
            double.parse(_amountController.text);

        final transaction = model.Transaction(
          direction: _direction,
          paymentMethod: _paymentMethod!,
          amount: parsedAmount,
          entity: _selectedEntity!,
          subcategory: _selectedSubcategory ?? _selectedEntity!,
          date: _selectedDate,
          type: _selectedType!,
          notes:
              _notesController.text.isNotEmpty ? _notesController.text : null,
        );

        await _databaseService.insertTransaction(transaction);
        // حفظ آخر طريقة دفع مستخدمة
        await _databaseService.setSetting('last_payment_method', _paymentMethod!);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr.transactionAdded),
            backgroundColor: Colors.green,
          ),
        );

        widget.onTransactionAdded();

        // Reset form
        _amountController.clear();
        setState(() {
          _selectedEntity = null;
          _selectedSubcategory = null;
          _selectedType = null;
          _selectedDate = DateTime.now();
          _subcategories.clear();
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr.error + ': $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
