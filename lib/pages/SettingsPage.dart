import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? user = FirebaseAuth.instance.currentUser;

  // Default currency
  String _selectedCurrency = "Rs.";
  bool _isLoading = true;

  final List<Map<String, String>> currencies = [
    {"name": "Sri Lankan Rupee", "symbol": "Rs."},
    {"name": "US Dollar", "symbol": "\$"},
    {"name": "Euro", "symbol": "€"},
    {"name": "Indian Rupee", "symbol": "₹"},
    {"name": "British Pound", "symbol": "£"},
  ];

  final Color primaryPurple = const Color(0xFF7B4FA0);
  final Color secondaryPurple = const Color(0xFF8E5CB5);
  final Color backgroundColor = const Color(0xFFFFFBF5);

  @override
  void initState() {
    super.initState();
    _loadUserCurrency();
  }

  // Load the saved currency from Firestore
  Future<void> _loadUserCurrency() async {
    if (user == null) return;
    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(user!.uid).get();
      if (userDoc.exists && userDoc.data() != null) {
        setState(() {
          _selectedCurrency = (userDoc.data() as Map<String, dynamic>)['currency'] ?? "Rs.";
        });
      }
    } catch (e) {
      debugPrint("Error loading currency: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Save the selected currency to Firestore
  Future<void> _updateCurrency(String symbol) async {
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      await _firestore.collection('users').doc(user!.uid).set({
        'currency': symbol,
      }, SetOptions(merge: true));

      setState(() => _selectedCurrency = symbol);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Currency updated to $symbol")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update currency")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Settings',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryPurple))
          : Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Currency Preference",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D2D2D)),
            ),
            const SizedBox(height: 10),
            const Text(
              "Choose the currency symbol to display throughout the app.",
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView.builder(
                itemCount: currencies.length,
                itemBuilder: (context, index) {
                  final item = currencies[index];
                  bool isSelected = _selectedCurrency == item['symbol'];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: isSelected ? primaryPurple : Colors.grey[200]!,
                        width: 2,
                      ),
                    ),
                    child: ListTile(
                      onTap: () => _updateCurrency(item['symbol']!),
                      leading: CircleAvatar(
                        backgroundColor: isSelected ? primaryPurple : Colors.grey[100],
                        child: Text(
                          item['symbol']!,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        item['name']!,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle, color: primaryPurple)
                          : null,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}