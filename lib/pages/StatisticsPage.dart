import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String userId = FirebaseAuth.instance.currentUser!.uid;

  DateTime selectedDate = DateTime.now();
  double totalExpenses = 0;
  double totalIncome = 0;
  Map<String, double> categoryExpenses = {};

  Map<String, double> monthlyExpenses = {};
  Map<String, double> monthlyIncome = {};

  // --- NEW: Dynamic Currency Variable ---
  String _userCurrency = "Rs";

  @override
  void initState() {
    super.initState();
    _listenToUserCurrency(); // Start listening for currency changes
    _fetchAndProcessData();
  }

  // --- NEW: Listen for Currency changes in Firestore ---
  void _listenToUserCurrency() {
    _firestore.collection('users').doc(userId).snapshots().listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        setState(() {
          _userCurrency = snapshot.data()!['currency'] ?? "Rs";
        });
      }
    });
  }

  Future<void> _fetchAndProcessData() async {
    try {
      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .get();

      double currentMonthExpenses = 0;
      double currentMonthIncome = 0;
      Map<String, double> categories = {};
      Map<String, double> mExpenses = {};
      Map<String, double> mIncome = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num).toDouble();
        final type = data['type'] as String;
        final category = data['category'] as String? ?? 'Others';
        final timestamp = data['date'] as Timestamp?;

        if (timestamp != null) {
          final date = timestamp.toDate();
          String monthKey = "${date.year}-${date.month}";

          if (type == 'expense') {
            mExpenses[monthKey] = (mExpenses[monthKey] ?? 0) + amount;
          } else {
            mIncome[monthKey] = (mIncome[monthKey] ?? 0) + amount;
          }

          if (date.month == selectedDate.month && date.year == selectedDate.year) {
            if (type == 'expense') {
              currentMonthExpenses += amount;
              categories[category] = (categories[category] ?? 0) + amount;
            } else if (type == 'income') {
              currentMonthIncome += amount;
            }
          }
        }
      }

      setState(() {
        totalExpenses = currentMonthExpenses;
        totalIncome = currentMonthIncome;
        categoryExpenses = categories;
        monthlyExpenses = mExpenses;
        monthlyIncome = mIncome;
      });
    } catch (e) {
      debugPrint("Error: $e");
    }
  }

  void _showMonthPicker() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Select Month & Year"),
          content: SizedBox(
            width: 300,
            height: 300,
            child: Column(
              children: [
                DropdownButton<int>(
                  value: selectedDate.year,
                  items: List.generate(10, (index) => 2020 + index)
                      .map((year) => DropdownMenuItem(value: year, child: Text(year.toString())))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => selectedDate = DateTime(val, selectedDate.month));
                      Navigator.pop(context);
                      _showMonthPicker();
                    }
                  },
                ),
                const Divider(),
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1.5,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      final monthNum = index + 1;
                      final isSelected = selectedDate.month == monthNum;
                      return InkWell(
                        onTap: () {
                          setState(() {
                            selectedDate = DateTime(selectedDate.year, monthNum);
                            categoryExpenses = {};
                          });
                          Navigator.pop(context);
                          _fetchAndProcessData();
                        },
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF7B4FA0) : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _getMonthName(monthNum),
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final balance = totalIncome - totalExpenses;
    final totalSpent = categoryExpenses.values.fold(0.0, (a, b) => a + b);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF5),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchAndProcessData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(balance),
                const SizedBox(height: 20),
                _buildMonthTrigger(),
                const SizedBox(height: 15),
                _buildChartSection(totalSpent),
                const SizedBox(height: 25),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 25),
                  child: Text("Spending Breakdown", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                _buildCategoryList(totalSpent),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double balance) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF7B4FA0), Color(0xFFA168C9)]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        children: [
          const Text("Statistics", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem("Income", totalIncome, Icons.arrow_upward, Colors.greenAccent),
              _buildStatItem("Expense", totalExpenses, Icons.arrow_downward, Colors.redAccent),
              _buildStatItem("Balance", balance, Icons.wallet, Colors.white),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _showMonthlyComparison,
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
            ),
            child: const Text("View 3-Month Analysis", style: TextStyle(color: Color(0xFF7B4FA0), fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildMonthTrigger() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: InkWell(
        onTap: _showMonthPicker,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey[200]!)
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_month, size: 18, color: Color(0xFF7B4FA0)),
              const SizedBox(width: 8),
              Text(
                "Filter: ${_getMonthName(selectedDate.month)} ${selectedDate.year}",
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7B4FA0)),
              ),
              const Icon(Icons.arrow_drop_down, color: Color(0xFF7B4FA0)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartSection(double totalSpent) {
    if (categoryExpenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25)),
          child: const Column(
            children: [
              Icon(Icons.pie_chart_outline, size: 50, color: Colors.grey),
              SizedBox(height: 10),
              Text("No data for this month", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
        child: Column(
          children: [
            Text("Distribution for ${_getMonthName(selectedDate.month)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 45,
                  sections: categoryExpenses.entries.map((entry) {
                    return PieChartSectionData(
                      color: _getCategoryColor(entry.key),
                      value: entry.value,
                      title: '${(entry.value / totalSpent * 100).toStringAsFixed(0)}%',
                      radius: 55,
                      titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMonthlyComparison() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
        decoration: const BoxDecoration(color: Color(0xFFFFFBF5), borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              const Text("3-Month Analysis", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              _buildBarChart(),
              const SizedBox(height: 30),
              _buildThreeMonthStats(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    List<DateTime> months = List.generate(3, (i) => DateTime(selectedDate.year, selectedDate.month - (2 - i), 1));
    return SizedBox(
      height: 250,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: _getMaxValue() * 1.2,
          titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, meta) {
                if (val < 0 || val >= 3) return const SizedBox();
                return Text(_getMonthName(months[val.toInt()].month), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold));
              }))),
          barGroups: List.generate(3, (i) {
            String key = "${months[i].year}-${months[i].month}";
            return BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: monthlyIncome[key] ?? 0, color: Colors.green, width: 14),
              BarChartRodData(toY: monthlyExpenses[key] ?? 0, color: Colors.redAccent, width: 14),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _buildThreeMonthStats() {
    List<DateTime> months = List.generate(3, (i) => DateTime(selectedDate.year, selectedDate.month - (2 - i), 1));
    return Column(
      children: months.reversed.map((date) {
        String key = "${date.year}-${date.month}";
        double inc = monthlyIncome[key] ?? 0;
        double exp = monthlyExpenses[key] ?? 0;
        return ListTile(
          title: Text("${_getMonthName(date.month)} ${date.year}", style: const TextStyle(fontWeight: FontWeight.bold)),
          // --- UPDATED: Dynamic Currency ---
          subtitle: Text("Inc: $_userCurrency ${inc.toStringAsFixed(0)} | Exp: $_userCurrency ${exp.toStringAsFixed(0)}"),
          trailing: Text("Bal: $_userCurrency ${(inc - exp).toStringAsFixed(0)}", style: TextStyle(color: (inc - exp) >= 0 ? Colors.blue : Colors.orange, fontWeight: FontWeight.bold)),
        );
      }).toList(),
    );
  }

  Widget _buildStatItem(String label, double val, IconData icon, Color col) {
    return Column(
      children: [
        Icon(icon, color: col, size: 18),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        // --- UPDATED: Dynamic Currency ---
        Text("$_userCurrency ${val.toStringAsFixed(0)}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildCategoryList(double totalSpent) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
      itemCount: categoryExpenses.length,
      itemBuilder: (context, index) {
        String key = categoryExpenses.keys.elementAt(index);
        double val = categoryExpenses[key]!;
        return ListTile(
          title: Text(key),
          // --- UPDATED: Dynamic Currency ---
          trailing: Text("$_userCurrency ${val.toStringAsFixed(0)}", style: TextStyle(color: _getCategoryColor(key), fontWeight: FontWeight.bold)),
        );
      },
    );
  }

  String _getMonthName(int month) => ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][month - 1];

  double _getMaxValue() {
    double maxVal = 1000;
    monthlyIncome.values.forEach((v) => maxVal = v > maxVal ? v : maxVal);
    monthlyExpenses.values.forEach((v) => maxVal = v > maxVal ? v : maxVal);
    return maxVal;
  }

  Color _getCategoryColor(String category) {
    final Map<String, Color> colorMap = {'Food': Colors.orange, 'Shopping': Colors.pink, 'Salary': Colors.green};
    return colorMap[category] ?? Colors.primaries[category.hashCode % Colors.primaries.length];
  }
}