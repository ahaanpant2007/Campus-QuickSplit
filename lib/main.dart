import 'package:flutter/material.dart';

void main() {
  runApp(const CampusQuickSplitApp());
}

class CampusQuickSplitApp extends StatefulWidget {
  const CampusQuickSplitApp({super.key});

  @override
  State<CampusQuickSplitApp> createState() => _CampusQuickSplitAppState();
}

class _CampusQuickSplitAppState extends State<CampusQuickSplitApp> {
  ThemeMode _themeMode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus QuickSplit',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        brightness: Brightness.dark,
      ),
      home: MainDashboard(onToggleTheme: _toggleTheme),
    );
  }
}

enum SplitType { uniform, specific, ratio }

class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime timestamp;
  final String payer;
  final SplitType splitType;
  final Map<String, double> memberShares;

  Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.timestamp,
    required this.payer,
    required this.splitType,
    required this.memberShares,
  });
}

class MainDashboard extends StatefulWidget {
  final VoidCallback onToggleTheme;
  const MainDashboard({super.key, required this.onToggleTheme});

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _selectedIndex = 0;
  final List<String> _members = ['Ahaan', 'Aryan', 'Atul', 'Keshav', 'Shabbir', 'Tanuj'];
  final List<Expense> _expenses = [];

  Map<String, double> get _netBalances {
    Map<String, double> balances = {for (var m in _members) m: 0.0};
    for (var exp in _expenses) {
      balances[exp.payer] = (balances[exp.payer] ?? 0) + exp.amount;
      exp.memberShares.forEach((member, share) {
        balances[member] = (balances[member] ?? 0) - share;
      });
    }
    return balances;
  }

  List<Map<String, dynamic>> get _settlements {
    Map<String, double> balances = Map.from(_netBalances);
    List<Map<String, dynamic>> transfers = [];

    List<String> debtors = balances.keys.where((k) => balances[k]! < -0.01).toList();
    List<String> creditors = balances.keys.where((k) => balances[k]! > 0.01).toList();

    int dIdx = 0, cIdx = 0;
    while (dIdx < debtors.length && cIdx < creditors.length) {
      String debtor = debtors[dIdx];
      String creditor = creditors[cIdx];
      double debtAmount = -balances[debtor]!;
      double creditAmount = balances[creditor]!;

      double settleAmount = debtAmount < creditAmount ? debtAmount : creditAmount;
      transfers.add({'from': debtor, 'to': creditor, 'amount': settleAmount});

      balances[debtor] = balances[debtor]! + settleAmount;
      balances[creditor] = balances[creditor]! - settleAmount;

      if (balances[debtor]!.abs() < 0.01) dIdx++;
      if (balances[creditor]!.abs() < 0.01) cIdx++;
    }
    return transfers;
  }

  void _addExpense(Expense exp) {
    setState(() {
      _expenses.insert(0, exp);
    });
  }

  void _deleteExpense(int index, Expense exp) {
    setState(() {
      _expenses.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted "${exp.title}"'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () {
            setState(() {
              _expenses.insert(index, exp);
            });
          },
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat.toLowerCase()) {
      case 'food': return Icons.fastfood;
      case 'auto ride': return Icons.directions_car;
      case 'printout': return Icons.print;
      case 'subscription': return Icons.subscriptions;
      default: return Icons.receipt_long;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalSpending = _expenses.fold(0, (sum, item) => sum + item.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus QuickSplit'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Group Spending', style: TextStyle(fontSize: 16)),
                        Text('Rs. ${totalSpending.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Net Balances', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._netBalances.entries.map((e) => ListTile(
                      title: Text(e.key),
                      trailing: Text(
                        '${e.value >= 0 ? "+" : ""}Rs. ${e.value.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: e.value >= 0 ? Colors.green : Colors.red,
                        ),
                      ),
                    )),
                const SizedBox(height: 16),
                const Text('Category Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SizedBox(
                  height: 120,
                  child: AnalyticsBarWidget(expenses: _expenses),
                ),
              ],
            ),
          ),
          _expenses.isEmpty
              ? const Center(child: Text('No expenses recorded yet.'))
              : ListView.builder(
                  itemCount: _expenses.length,
                  itemBuilder: (ctx, idx) {
                    final exp = _expenses[idx];
                    return Dismissible(
                      key: Key(exp.id),
                      background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
                      onDismissed: (_) => _deleteExpense(idx, exp),
                      child: Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        child: ListTile(
                          leading: CircleAvatar(child: Icon(_getCategoryIcon(exp.category))),
                          title: Text(exp.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Paid by ${exp.payer} • ${exp.splitType.name.toUpperCase()}'),
                          trailing: Text('Rs. ${exp.amount.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    );
                  },
                ),
          _settlements.isEmpty
              ? const Center(child: Text('All debts settled!'))
              : ListView.builder(
                  itemCount: _settlements.length,
                  itemBuilder: (ctx, idx) {
                    final item = _settlements[idx];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: const Icon(Icons.swap_horiz, color: Colors.teal),
                        title: Text('${item['from']} pays ${item['to']}'),
                        trailing: Text('Rs. ${(item['amount'] as double).toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal)),
                      ),
                    );
                  },
                ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (idx) => setState(() => _selectedIndex = idx),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Activity'),
          BottomNavigationBarItem(icon: Icon(Icons.handshake), label: 'Settle Debt'),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddExpenseModal(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showAddExpenseModal(BuildContext context) {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final Map<String, TextEditingController> memberControllers = {
      for (var m in _members) m: TextEditingController()
    };

    String selectedPayer = _members.first;
    String selectedCategory = 'Food';
    SplitType selectedSplitType = SplitType.uniform;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 16, top: 16, left: 16, right: 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Log New Expense', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
                TextField(controller: amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Amount (Rs.)')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedPayer,
                        decoration: const InputDecoration(labelText: 'Payer'),
                        items: _members.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (v) => setModalState(() => selectedPayer = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedCategory,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: ['Food', 'Auto Ride', 'Printout', 'Subscription']
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: (v) => setModalState(() => selectedCategory = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Split Method:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                SegmentedButton<SplitType>(
                  segments: const [
                    ButtonSegment(value: SplitType.uniform, label: Text('Equal')),
                    ButtonSegment(value: SplitType.specific, label: Text('Specific')),
                    ButtonSegment(value: SplitType.ratio, label: Text('Ratio %')),
                  ],
                  selected: {selectedSplitType},
                  onSelectionChanged: (set) => setModalState(() => selectedSplitType = set.first),
                ),
                const SizedBox(height: 12),

                if (selectedSplitType == SplitType.specific) ...[
                  const Text('Enter specific amount for each member (Rs.):', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ..._members.map((m) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: TextField(
                          controller: memberControllers[m],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: '$m Share (Rs.)', isDense: true),
                        ),
                      )),
                ] else if (selectedSplitType == SplitType.ratio) ...[
                  const Text('Enter percentage share for each member (%):', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ..._members.map((m) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                        child: TextField(
                          controller: memberControllers[m],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: '$m Share (%)', isDense: true),
                        ),
                      )),
                ],

                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(45)),
                  onPressed: () {
                    final title = titleController.text.trim();
                    final amount = double.tryParse(amountController.text) ?? 0.0;

                    if (title.isEmpty || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter valid title and positive amount')));
                      return;
                    }

                    Map<String, double> shares = {};

                    if (selectedSplitType == SplitType.specific) {
                      double sumAllocated = 0.0;
                      for (var m in _members) {
                        double val = double.tryParse(memberControllers[m]!.text) ?? 0.0;
                        shares[m] = val;
                        sumAllocated += val;
                      }
                      if ((sumAllocated - amount).abs() > 0.01) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Sum of amounts (Rs. ${sumAllocated.toStringAsFixed(2)}) must equal Total Amount (Rs. ${amount.toStringAsFixed(2)})')),
                        );
                        return;
                      }
                    } else if (selectedSplitType == SplitType.ratio) {
                      double sumRatio = 0.0;
                      for (var m in _members) {
                        double pct = double.tryParse(memberControllers[m]!.text) ?? 0.0;
                        sumRatio += pct;
                        shares[m] = amount * (pct / 100.0);
                      }
                      if ((sumRatio - 100.0).abs() > 0.01) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Sum of percentages (${sumRatio.toStringAsFixed(1)}%) must equal 100%')),
                        );
                        return;
                      }
                    } else {
                      double perPerson = amount / _members.length;
                      for (var m in _members) {
                        shares[m] = perPerson;
                      }
                    }

                    _addExpense(Expense(
                      id: DateTime.now().toIso8601String(),
                      title: title,
                      amount: amount,
                      category: selectedCategory,
                      timestamp: DateTime.now(),
                      payer: selectedPayer,
                      splitType: selectedSplitType,
                      memberShares: shares,
                    ));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Save Expense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AnalyticsBarWidget extends StatelessWidget {
  final List<Expense> expenses;
  const AnalyticsBarWidget({super.key, required this.expenses});

  @override
  Widget build(BuildContext context) {
    Map<String, double> catTotals = {};
    for (var exp in expenses) {
      catTotals[exp.category] = (catTotals[exp.category] ?? 0) + exp.amount;
    }
    double maxVal = catTotals.values.isEmpty ? 1.0 : catTotals.values.reduce((a, b) => a > b ? a : b);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: ['Food', 'Auto Ride', 'Printout', 'Subscription'].map((cat) {
        double val = catTotals[cat] ?? 0;
        double heightFactor = maxVal == 0 ? 0 : (val / maxVal);
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Rs. ${val.toInt()}', style: const TextStyle(fontSize: 10)),
            const SizedBox(height: 4),
            Container(
              width: 28,
              height: 70 * heightFactor + 5,
              color: Colors.teal,
            ),
            const SizedBox(height: 4),
            Text(cat.split(' ')[0], style: const TextStyle(fontSize: 10)),
          ],
        );
      }).toList(),
    );
  }
}