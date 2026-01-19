import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart'; // Added this

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String userId = FirebaseAuth.instance.currentUser!.uid;

  double totalExpenses = 0;
  double totalIncome = 0;
  Map<String, double> categoryExpenses = {};

  @override
  void initState() {
    super.initState();
    _calculateTotals();
  }

  Future<void> _calculateTotals() async {
    try {
      final snapshot = await _firestore
          .collection('transactions')
          .where('userId', isEqualTo: userId)
          .get();

      double expenses = 0;
      double income = 0;
      Map<String, double> categories = {};

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] as num).toDouble();
        final type = data['type'] as String;
        final category = data['category'] as String? ?? 'Others';

        if (type == 'expense') {
          expenses += amount;
          categories[category] = (categories[category] ?? 0) + amount;
        } else if (type == 'income') {
          income += amount;
        }
      }

      setState(() {
        totalExpenses = expenses;
        totalIncome = income;
        categoryExpenses = categories;
      });
    } catch (e) {
      print("Error fetching transactions: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = totalIncome - totalExpenses;
    final totalSpent = categoryExpenses.values.fold(0.0, (a, b) => a + b);

    return Scaffold(
      backgroundColor: const Color(0xFFFFFBF5),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(25),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF7B4FA0), Color(0xFF8E5CB5), Color(0xFFA168C9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      "Statistics",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 25),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            "Financial Overview",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "${DateTime.now().month}/${DateTime.now().year}",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatCard("Income", "Rs ${totalIncome.toStringAsFixed(0)}", Icons.trending_up),
                              _buildStatCard("Expense", "Rs ${totalExpenses.toStringAsFixed(0)}", Icons.trending_down),
                              _buildStatCard("Balance", "Rs ${balance.toStringAsFixed(0)}", Icons.account_balance_wallet),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- ADDED GRAPHS SECTION ---
              const SizedBox(height: 25),
              _buildChartSection(totalSpent),
              // ----------------------------

              const SizedBox(height: 25),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 25),
                child: Text(
                  "Spending by Category",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              categoryExpenses.isEmpty
                  ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.pie_chart_outline, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 20),
                      Text(
                        "No expense data yet",
                        style: TextStyle(color: Colors.grey[500], fontSize: 16),
                      ),
                    ],
                  ),
                ),
              )
                  : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: categoryExpenses.entries.map((entry) {
                    final percentage = totalSpent > 0 ? (entry.value / totalSpent).toDouble() : 0.0;
                    final color = _getCategoryColor(entry.key);
                    return _buildCategoryCard(
                      entry.key,
                      entry.value,
                      percentage,
                      color,
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // NEW METHOD: UI for the Graph Section
  Widget _buildChartSection(double totalSpent) {
    if (categoryExpenses.isEmpty && totalIncome == 0) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            const Text(
              "Visual Distribution",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: categoryExpenses.entries.map((entry) {
                    return PieChartSectionData(
                      color: _getCategoryColor(entry.key),
                      value: entry.value,
                      title: '', // Keep title empty for clean look
                      radius: 50,
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Legend
            Wrap(
              spacing: 15,
              runSpacing: 10,
              children: categoryExpenses.keys.map((cat) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _getCategoryColor(cat),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(cat, style: const TextStyle(fontSize: 12)),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryCard(String category, double amount, double percentage, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    category,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                ],
              ),
              Text(
                "Rs ${amount.toStringAsFixed(2)}",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 10,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "${(percentage * 100).toStringAsFixed(1)}% of total spending",
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    final Map<String, Color> colors = {
      // --- EXPENSE CATEGORIES ---
      'Shopping': Colors.pink,
      'Food': Colors.orange,
      'Phone': Colors.blue,
      'Entertainment': Colors.purpleAccent,
      'Education': Colors.indigo,
      'Beauty': Colors.tealAccent[700]!,
      'Sports': Colors.cyan,
      'Social': Colors.lightBlue,
      'Transportation': const Color(0xFF7B4FA0),
      'Clothing': Colors.amberAccent,
      'Car': Colors.blueAccent,
      'Alcohol': Colors.brown[400]!,
      'Cigarettes': Colors.grey[700]!,
      'Electronics': Colors.deepOrange,
      'Travel': Colors.amber[800]!,
      'Health': Colors.redAccent,
      'Pets': Colors.brown,
      'Repairs': Colors.orangeAccent,
      'Housing': Colors.lime[800]!,
      'Home': Colors.teal,
      'Gifts': Colors.amber,
      'Donations': Colors.pinkAccent,
      'Lottery': Colors.deepPurpleAccent,
      'Snacks': Colors.deepOrangeAccent,
      'Kids': Colors.lightGreen,
      'Vegetables': Colors.green[700]!,
      'Fruits': Colors.lightGreenAccent[400]!,
      'Other': Colors.blueGrey,

      // --- INCOME CATEGORIES ---
      'Salary': Colors.green[600]!,        // Strong "Growth" Green
      'Investments': Colors.teal[600]!,     // "Safe" Financial Teal
      'Part-Time': Colors.lightGreen[600]!, // Fresh Green
      'Bonus': const Color(0xFFFFD700),     // "Gold" for extra rewards
      // Note: 'Other' is already handled in the Expense section
    };

    return colors[category] ?? Colors.grey;
  }
}