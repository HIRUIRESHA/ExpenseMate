import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddTransactionPage extends StatefulWidget {
  final QueryDocumentSnapshot? transactionToEdit;

  const AddTransactionPage({super.key, this.transactionToEdit});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  String _type = 'expense';
  String _userCurrency = "Rs."; // Default currency variable

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Color primaryPurple = const Color(0xFF7B4FA0);
  final Color secondaryPurple = const Color(0xFF8E5CB5);
  final Color backgroundColor = const Color(0xFFFFFBF5);

  @override
  void initState() {
    super.initState();
    _fetchUserCurrency(); // Fetch current currency preference on load

    if (widget.transactionToEdit != null) {
      final data = widget.transactionToEdit!.data() as Map<String, dynamic>;
      _type = data['type'] ?? 'expense';
      _amountController.text = data['amount'].toString();
      _noteController.text = data['note'] ?? '';
      _selectedDate = (data['date'] as Timestamp).toDate();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showDetailsSheet(data['category']);
      });
    }
  }

  /// Fetches the currency saved in the 'users' collection for the current user
  Future<void> _fetchUserCurrency() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await _firestore.collection('users').doc(user.uid).get();
        if (doc.exists && doc.data() != null) {
          setState(() {
            _userCurrency = doc.data()!['currency'] ?? "Rs.";
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching currency: $e");
    }
  }

  List<Map<String, dynamic>> expenseCategories = [
    {'name': 'Shopping', 'icon': Icons.shopping_cart},
    {'name': 'Food', 'icon': Icons.restaurant},
    {'name': 'Phone', 'icon': Icons.smartphone},
    {'name': 'Entertainment', 'icon': Icons.mic},
    {'name': 'Education', 'icon': Icons.book},
    {'name': 'Beauty', 'icon': Icons.face},
    {'name': 'Sports', 'icon': Icons.pool},
    {'name': 'Social', 'icon': Icons.people},
    {'name': 'Transportation', 'icon': Icons.directions_bus},
    {'name': 'Clothing', 'icon': Icons.checkroom},
    {'name': 'Car', 'icon': Icons.directions_car},
    {'name': 'Alcohol', 'icon': Icons.local_bar},
    {'name': 'Cigarettes', 'icon': Icons.smoking_rooms},
    {'name': 'Electronics', 'icon': Icons.devices},
    {'name': 'Travel', 'icon': Icons.flight},
    {'name': 'Health', 'icon': Icons.add_moderator},
    {'name': 'Pets', 'icon': Icons.pets},
    {'name': 'Repairs', 'icon': Icons.build},
    {'name': 'Housing', 'icon': Icons.format_paint},
    {'name': 'Home', 'icon': Icons.home},
    {'name': 'Gifts', 'icon': Icons.card_giftcard},
    {'name': 'Donations', 'icon': Icons.favorite_border},
    {'name': 'Lottery', 'icon': Icons.casino},
    {'name': 'Snacks', 'icon': Icons.bakery_dining},
    {'name': 'Kids', 'icon': Icons.child_care},
    {'name': 'Vegetables', 'icon': Icons.agriculture},
    {'name': 'Fruits', 'icon': Icons.apple},
    {'name': 'Other', 'icon': Icons.add_circle_outline},
  ];

  List<Map<String, dynamic>> incomeCategories = [
    {'name': 'Salary', 'icon': Icons.account_balance_wallet},
    {'name': 'Investments', 'icon': Icons.trending_up},
    {'name': 'Part-Time', 'icon': Icons.work_outline},
    {'name': 'Bonus', 'icon': Icons.savings},
    {'name': 'Other', 'icon': Icons.add_circle_outline},
  ];

  void _showDetailsSheet(String categoryName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.transactionToEdit != null ? "Edit $categoryName" : "Details for $categoryName",
                    style: TextStyle(
                      color: primaryPurple,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    autofocus: widget.transactionToEdit == null,
                    style: const TextStyle(color: Color(0xFF2D2D2D)),
                    decoration: InputDecoration(
                      labelText: "Amount",
                      labelStyle: TextStyle(color: Colors.grey[600]),
                      // --- UPDATED: Uses dynamic currency ---
                      prefixText: "$_userCurrency ",
                      prefixStyle: TextStyle(
                        color: primaryPurple,
                        fontWeight: FontWeight.bold,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: primaryPurple),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  TextField(
                    controller: _noteController,
                    style: const TextStyle(color: Color(0xFF2D2D2D)),
                    decoration: InputDecoration(
                      labelText: "Note",
                      labelStyle: TextStyle(color: Colors.grey[600]),
                      prefixIcon: Icon(Icons.notes, color: primaryPurple),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: primaryPurple),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  InkWell(
                    onTap: () async {
                      DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: ColorScheme.light(
                                primary: primaryPurple,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setModalState(() => _selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 15, horizontal: 15),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today,
                              color: primaryPurple, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            DateFormat('yyyy-MM-dd').format(_selectedDate),
                            style: const TextStyle(color: Color(0xFF2D2D2D)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primaryPurple, secondaryPurple],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: () async {
                          if (_amountController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Enter amount")),
                            );
                            return;
                          }

                          try {
                            final user = FirebaseAuth.instance.currentUser;
                            if (user == null) return;

                            final transactionData = {
                              'type': _type,
                              'category': categoryName,
                              'amount': double.parse(_amountController.text.trim()),
                              'note': _noteController.text.trim(),
                              'date': Timestamp.fromDate(_selectedDate),
                              'userId': user.uid,
                            };

                            if (widget.transactionToEdit != null) {
                              await _firestore
                                  .collection('transactions')
                                  .doc(widget.transactionToEdit!.id)
                                  .update(transactionData);
                            } else {
                              transactionData['createdAt'] = FieldValue.serverTimestamp();
                              await _firestore.collection('transactions').add(transactionData);
                            }

                            _amountController.clear();
                            _noteController.clear();
                            _selectedDate = DateTime.now();

                            Navigator.pop(context);
                            if (widget.transactionToEdit != null) {
                              Navigator.pop(context);
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(widget.transactionToEdit != null ? "Updated Successfully" : "Transaction Saved")),
                            );
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Error: $e")),
                            );
                          }
                        },
                        child: Text(
                          widget.transactionToEdit != null ? "UPDATE TRANSACTION" : "SAVE TRANSACTION",
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentCategories = _type == 'expense' ? expenseCategories : incomeCategories;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primaryPurple, secondaryPurple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text(widget.transactionToEdit != null ? 'Edit Transaction' : 'Add Transaction',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(4),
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
            child: Row(
              children: [
                _buildToggleButton('Expense', 'expense'),
                _buildToggleButton('Income', 'income'),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 20,
                crossAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemCount: currentCategories.length,
              itemBuilder: (context, index) {
                final category = currentCategories[index];
                return GestureDetector(
                  onTap: () => _showDetailsSheet(category['name']),
                  child: _buildCategoryItem(category['name'], category['icon']),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, String value) {
    bool isSelected = _type == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (widget.transactionToEdit == null) {
            setState(() => _type = value);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(colors: [primaryPurple, secondaryPurple])
                : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600]!.withOpacity(widget.transactionToEdit != null ? 0.4 : 1.0),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryItem(String label, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(color: Colors.grey[100]!),
          ),
          child: Icon(icon, color: primaryPurple, size: 26),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF2D2D2D),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}