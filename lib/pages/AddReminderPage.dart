import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class AddReminderPage extends StatefulWidget {
  const AddReminderPage({super.key});

  @override
  State<AddReminderPage> createState() => _AddReminderPageState();
}

class _AddReminderPageState extends State<AddReminderPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? user = FirebaseAuth.instance.currentUser;

  /// Pick Date
  Future<void> _pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  /// Pick Time
  Future<void> _pickTime() async {
    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  /// Save Reminder
  Future<void> _saveReminder() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Title is required")),
      );
      return;
    }

    if (user == null) return;

    final DateTime reminderDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    try {
      await _firestore.collection('reminders').add({
        'userId': user!.uid,
        'title': _titleController.text.trim(),
        'note': _noteController.text.trim(),
        'dateTime': reminderDateTime,
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Clear inputs
      _titleController.clear();
      _noteController.clear();
      setState(() {
        _selectedDate = DateTime.now();
        _selectedTime = TimeOfDay.now();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Reminder saved")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save reminder: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Reminder"),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                /// Title
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: "Title",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                /// Note
                TextField(
                  controller: _noteController,
                  decoration: const InputDecoration(
                    labelText: "Note",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                /// Date Picker
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: Text(DateFormat('yyyy-MM-dd').format(_selectedDate)),
                  onTap: _pickDate,
                ),

                /// Time Picker
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text(_selectedTime.format(context)),
                  onTap: _pickTime,
                ),

                const SizedBox(height: 16),

                /// Save Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _saveReminder,
                    child: const Text(
                      "SAVE REMINDER",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(thickness: 1),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              "Upcoming Reminders",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),

          /// Reminder List Section
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('reminders')
                  .where('userId', isEqualTo: user?.uid)
                  .orderBy('dateTime', descending: false)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data!.docs;

                // Filter out expired reminders
                final now = DateTime.now();
                final upcomingDocs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final DateTime dt = (data['dateTime'] as Timestamp).toDate();
                  return dt.isAfter(now);
                }).toList();

                if (upcomingDocs.isEmpty) {
                  return const Center(child: Text("No upcoming reminders"));
                }

                return ListView.builder(
                  itemCount: upcomingDocs.length,
                  itemBuilder: (context, index) {
                    final data = upcomingDocs[index].data() as Map<String, dynamic>;
                    final DateTime dt = (data['dateTime'] as Timestamp).toDate();

                    return ListTile(
                      leading: const Icon(Icons.notifications_active, color: Colors.blue),
                      title: Text(data['title'] ?? ""),
                      subtitle: Text("${DateFormat('yyyy-MM-dd – kk:mm').format(dt)}\n${data['note'] ?? ""}"),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () => _firestore.collection('reminders').doc(upcomingDocs[index].id).delete(),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
