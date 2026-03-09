import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:table_calendar/table_calendar.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const TaskApp());
}

// Global Theme Colors
const Color kPrimary = Color(0xFF700202);
const Color kSecondary = Color(0xFF3F598F);
const Color kTertiary = Color(0xFFFFFFFF);

class TaskApp extends StatelessWidget {
  const TaskApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          primary: kPrimary,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.black),
          bodyMedium: TextStyle(color: Colors.black),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: const TextStyle(color: kPrimary),
          hintStyle: const TextStyle(color: Colors.grey),
          floatingLabelStyle: const TextStyle(color: kPrimary),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.grey),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: kPrimary,
          foregroundColor: kTertiary,
          centerTitle: true,
          elevation: 0,
        ),
      ),
      home: const AuthCheck(),
    );
  }
}

class AuthCheck extends StatelessWidget {
  const AuthCheck({super.key});
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.hasData
            ? const MainNavigationScreen()
            : const LoginScreen();
      },
    );
  }
}

// --- LOGIN & SIGN UP SCREEN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _fullName = TextEditingController();
  bool _isSignUp = false;
  bool _obscureText = true;
  bool _isLoading = false;

  Future<void> _ensureUserExists(User user, {String? fullName}) async {
    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.email);
    final doc = await userDoc.get();
    if (!doc.exists) {
      String role = (user.email == 'markendavid.monteza@hcdc.edu.ph')
          ? 'admin'
          : 'staff';
      await userDoc.set({
        'email': user.email,
        'fullName': fullName ?? "No Name",
        'role': role,
        'registeredAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _handleAuth() async {
    final email = _email.text.trim();
    if (!email.endsWith('@hcdc.edu.ph')) {
      _showError("Use your @hcdc.edu.ph email.");
      return;
    }

    setState(() => _isLoading = true);
    try {
      UserCredential cred;
      if (_isSignUp) {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: _pass.text,
        );
      } else {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: _pass.text,
        );
      }
      if (cred.user != null) {
        await _ensureUserExists(cred.user!, fullName: _fullName.text.trim());
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: kPrimary));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [kPrimary, kSecondary],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: SizedBox(
              width: 350,
              child: Card(
                elevation: 8,
                margin: const EdgeInsets.all(24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.account_tree_rounded,
                        size: 60,
                        color: kPrimary,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "CSCAA LegacyFlow",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_isSignUp)
                        TextField(
                          controller: _fullName,
                          style: const TextStyle(color: Colors.black),
                          decoration: const InputDecoration(
                            labelText: "Full Name",
                            prefixIcon: Icon(Icons.person, color: kPrimary),
                          ),
                        ),
                      if (_isSignUp) const SizedBox(height: 12),
                      TextField(
                        controller: _email,
                        style: const TextStyle(color: Colors.black),
                        decoration: const InputDecoration(
                          labelText: "HCDC Email",
                          prefixIcon: Icon(Icons.email, color: kPrimary),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pass,
                        style: const TextStyle(color: Colors.black),
                        obscureText: _obscureText,
                        decoration: InputDecoration(
                          labelText: "Password",
                          prefixIcon: const Icon(Icons.lock, color: kPrimary),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureText
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                              color: kPrimary,
                            ),
                            onPressed: () =>
                                setState(() => _obscureText = !_obscureText),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _isLoading
                          ? const CircularProgressIndicator()
                          : SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: FilledButton(
                                onPressed: _handleAuth,
                                style: FilledButton.styleFrom(
                                  backgroundColor: kPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  _isSignUp ? "CREATE ACCOUNT" : "LOGIN",
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                      TextButton(
                        onPressed: () => setState(() => _isSignUp = !_isSignUp),
                        child: Text(
                          _isSignUp
                              ? "Already have an account? Login"
                              : "New Staff? Register here",
                          style: const TextStyle(color: kSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- MAIN NAVIGATION ---
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _index = 0;
  String userRole = 'staff';
  String userFullName = 'Loading...';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.email)
            .get()
            .timeout(const Duration(seconds: 3));
        if (doc.exists && mounted) {
          setState(() {
            userRole = doc.data()?['role'] ?? 'staff';
            userFullName = doc.data()?['fullName'] ?? user.email ?? 'User';
          });
        }
      } catch (e) {
        // On error, use defaults
        if (mounted) {
          setState(() {
            userRole = 'staff';
            userFullName = user.email ?? 'User';
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isAdmin = userRole == 'admin';
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "CSCAA TASKFLOW",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: BoxDecoration(
              color: kPrimary.withOpacity(0.08),
              border: Border(
                bottom: BorderSide(color: kPrimary.withOpacity(0.1)),
              ),
            ),
            child: Row(
              children: [
                Hero(
                  tag: 'profile',
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: kPrimary,
                    child: Text(
                      userFullName.isNotEmpty
                          ? userFullName[0].toUpperCase()
                          : "?",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userFullName.toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kPrimary,
                        fontSize: 16,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: kSecondary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        userRole.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                _TaskListView(isAdmin: isAdmin),
                _CalendarView(isAdmin: isAdmin),
                if (isAdmin) const _TeamsTabView(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: kPrimary.withOpacity(0.2),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.assignment_rounded),
            label: "Tasks",
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_rounded),
            label: "Calendar",
          ),
          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.group_rounded),
              label: "Teams",
            ),
        ],
      ),
      floatingActionButton: (isAdmin && _index == 0)
          ? FloatingActionButton.extended(
              onPressed: () => _showAddTaskModal(context),
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text("New Task"),
            )
          : null,
    );
  }

  void _showAddTaskModal(BuildContext context) {
    final titleC = TextEditingController();
    List<String> selectedEmails = [];
    List<String> selectedNames = [];
    String selectedPriority = 'Medium';
    DateTime taskDate = DateTime.now();
    TimeOfDay taskTime = TimeOfDay.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (c) => StatefulBuilder(
        builder: (context, setM) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(c).viewInsets.bottom,
            left: 24,
            right: 24,
            top: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "Create New Task",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kPrimary,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleC,
                style: const TextStyle(color: Colors.black),
                decoration: const InputDecoration(
                  labelText: "What needs to be done?",
                ),
              ),
              const SizedBox(height: 15),
              // Priority Picker
              DropdownButtonFormField<String>(
                value: selectedPriority,
                decoration: const InputDecoration(labelText: "Priority Level"),
                items: ['Low', 'Medium', 'High', 'Urgent'].map((p) {
                  return DropdownMenuItem(value: p, child: Text(p));
                }).toList(),
                onChanged: (v) => setM(() => selectedPriority = v!),
              ),
              const SizedBox(height: 15),
              // Multi-select Staff Assignment
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'staff')
                    .snapshots(),
                builder: (context, snap) {
                  if (!snap.hasData) return const LinearProgressIndicator();
                  final docs = snap.data!.docs;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Assign to Staff",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final result = await showDialog<Map<String, dynamic>>(
                            context: context,
                            builder: (dialogContext) => StatefulBuilder(
                              builder: (context, setDialogState) {
                                return AlertDialog(
                                  title: const Text("Select Staff Members"),
                                  content: SizedBox(
                                    width: double.maxFinite,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Select All option
                                        CheckboxListTile(
                                          title: const Text(
                                            "Select All",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          value:
                                              selectedEmails.length ==
                                              docs.length,
                                          onChanged: (bool? value) {
                                            setDialogState(() {
                                              if (value == true) {
                                                selectedEmails = docs
                                                    .map(
                                                      (d) =>
                                                          d['email'].toString(),
                                                    )
                                                    .cast<String>()
                                                    .toList();
                                                selectedNames = docs
                                                    .map(
                                                      (d) =>
                                                          d['fullName'] ??
                                                          d['email'],
                                                    )
                                                    .cast<String>()
                                                    .toList();
                                              } else {
                                                selectedEmails.clear();
                                                selectedNames.clear();
                                              }
                                            });
                                          },
                                        ),
                                        const Divider(),
                                        // Individual staff checkboxes
                                        ...docs.map((d) {
                                          final data =
                                              d.data() as Map<String, dynamic>;
                                          final email = data['email']
                                              .toString();
                                          final name =
                                              data['fullName'] ?? email;
                                          final isSelected = selectedEmails
                                              .contains(email);

                                          return CheckboxListTile(
                                            title: Text(name),
                                            subtitle: Text(email),
                                            value: isSelected,
                                            onChanged: (bool? value) {
                                              setDialogState(() {
                                                if (value == true) {
                                                  selectedEmails.add(email);
                                                  selectedNames.add(name);
                                                } else {
                                                  selectedEmails.remove(email);
                                                  selectedNames.remove(name);
                                                }
                                              });
                                            },
                                          );
                                        }),
                                      ],
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext),
                                      child: const Text("Cancel"),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext, {
                                            'emails': selectedEmails,
                                            'names': selectedNames,
                                          }),
                                      child: const Text("Done"),
                                    ),
                                  ],
                                );
                              },
                            ),
                          );

                          if (result != null) {
                            setM(() {
                              selectedEmails = List<String>.from(
                                result['emails'],
                              );
                              selectedNames = List<String>.from(
                                result['names'],
                              );
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedEmails.isEmpty
                                      ? "Select staff members..."
                                      : "${selectedEmails.length} staff selected",
                                  style: TextStyle(
                                    color: selectedEmails.isEmpty
                                        ? Colors.grey
                                        : Colors.black,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_drop_down,
                                color: kPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (selectedEmails.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: selectedNames
                                .map(
                                  (name) => Chip(
                                    label: Text(
                                      name,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    backgroundColor: kSecondary.withOpacity(
                                      0.1,
                                    ),
                                    deleteIcon: const Icon(
                                      Icons.close,
                                      size: 16,
                                    ),
                                    onDeleted: () {
                                      final index = selectedNames.indexOf(name);
                                      setM(() {
                                        selectedEmails.removeAt(index);
                                        selectedNames.removeAt(index);
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.calendar_today,
                        color: kPrimary,
                      ),
                      title: const Text("Date"),
                      subtitle: Text("${taskDate.toLocal()}".split(' ')[0]),
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: taskDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (d != null) setM(() => taskDate = d);
                      },
                    ),
                  ),
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.access_time, color: kPrimary),
                      title: const Text("Time"),
                      subtitle: Text(taskTime.format(context)),
                      onTap: () async {
                        final t = await showTimePicker(
                          context: context,
                          initialTime: taskTime,
                        );
                        if (t != null) setM(() => taskTime = t);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () async {
                    if (titleC.text.isEmpty || selectedEmails.isEmpty) return;

                    // Create a task for each selected staff member
                    for (int i = 0; i < selectedEmails.length; i++) {
                      await FirebaseFirestore.instance.collection('tasks').add({
                        'title': titleC.text,
                        'assignedTo': selectedEmails[i],
                        'staffName': selectedNames[i],
                        'isDone': false,
                        'priority': selectedPriority,
                        'completionNote': '',
                        'date': Timestamp.fromDate(
                          DateTime(
                            taskDate.year,
                            taskDate.month,
                            taskDate.day,
                            taskTime.hour,
                            taskTime.minute,
                          ),
                        ),
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                    }
                    Navigator.pop(c);
                  },
                  child: const Text("CONFIRM & DEPLOY"),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}

// --- SUB-VIEWS ---

class _TaskListView extends StatelessWidget {
  final bool isAdmin;
  const _TaskListView({required this.isAdmin});

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Urgent':
        return Colors.red;
      case 'High':
        return Colors.orange;
      case 'Low':
        return Colors.green;
      default:
        return kSecondary;
    }
  }

  void _showCompletionDialog(BuildContext context, DocumentReference docRef) {
    final noteC = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissing while loading
      builder: (c) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Proof of Completion"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: noteC,
                decoration: const InputDecoration(
                  hintText: "Enter a brief note about the work done...",
                ),
                maxLines: 3,
                enabled: !isLoading, // Disable input while loading
              ),
              if (isLoading) ...[
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text("Marking as completed..."),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isLoading ? null : () => Navigator.pop(c),
              child: const Text("Cancel"),
            ),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      setDialogState(() => isLoading = true);
                      try {
                        await docRef.update({
                          'isDone': true,
                          'completionNote': noteC.text,
                          'completedAt': FieldValue.serverTimestamp(),
                        });
                        if (context.mounted) {
                          Navigator.pop(c);
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Error: ${e.toString()}"),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              child: const Text("Submit"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email;
    Query query = FirebaseFirestore.instance
        .collection('tasks')
        .orderBy('date', descending: false);
    if (!isAdmin) query = query.where('assignedTo', isEqualTo: email);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.data!.docs.isEmpty) {
          return const Center(child: Text("No tasks found."));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snap.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snap.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final bool isDone = data['isDone'] ?? false;
            final DateTime date = (data['date'] as Timestamp).toDate();
            final String priority = data['priority'] ?? 'Medium';

            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: _getPriorityColor(priority),
                      width: 6,
                    ),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Text(
                    data['title'],
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      color: isDone ? Colors.grey : Colors.black87,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.person_outline,
                            size: 14,
                            color: kSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            data['staffName'] ?? data['assignedTo'],
                            style: const TextStyle(fontSize: 12),
                          ),
                          const Spacer(),
                          Text(
                            priority,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _getPriorityColor(priority),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(Icons.event, size: 14, color: kPrimary),
                          const SizedBox(width: 4),
                          Text(
                            "${date.day}/${date.month}/${date.year} at ${TimeOfDay.fromDateTime(date).format(context)}",
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      if (isDone &&
                          data['completionNote'] != null &&
                          data['completionNote'].isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            "Note: ${data['completionNote']}",
                            style: const TextStyle(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ),
                    ],
                  ),
                  trailing: Checkbox(
                    value: isDone,
                    shape: const CircleBorder(),
                    onChanged: (v) {
                      if (v == true) {
                        _showCompletionDialog(context, doc.reference);
                      } else {
                        doc.reference.update({
                          'isDone': false,
                          'completionNote': '',
                        });
                      }
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _CalendarView extends StatefulWidget {
  final bool isAdmin;
  const _CalendarView({required this.isAdmin});
  @override
  State<_CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<_CalendarView> {
  DateTime _focused = DateTime.now();
  DateTime? _selected;
  Map<DateTime, List<dynamic>> _events = {};

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email;
    Query query = FirebaseFirestore.instance.collection('tasks');
    if (!widget.isAdmin) query = query.where('assignedTo', isEqualTo: email);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.hasData) {
          _events = {};
          for (var doc in snap.data!.docs) {
            DateTime date = (doc['date'] as Timestamp).toDate();
            DateTime dayOnly = DateTime(date.year, date.month, date.day);
            if (_events[dayOnly] == null) _events[dayOnly] = [];
            _events[dayOnly]!.add(doc.data());
          }
        }
        return Column(
          children: [
            TableCalendar(
              firstDay: DateTime(2020),
              lastDay: DateTime(2030),
              focusedDay: _focused,
              calendarStyle: const CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: kSecondary,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: kPrimary,
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: kPrimary,
                  shape: BoxShape.circle,
                ),
              ),
              selectedDayPredicate: (day) => isSameDay(_selected, day),
              eventLoader: (day) =>
                  _events[DateTime(day.year, day.month, day.day)] ?? [],
              onDaySelected: (sel, foc) => setState(() {
                _selected = sel;
                _focused = foc;
              }),
            ),
            const Divider(),
            Expanded(
              child: _selected == null
                  ? const Center(child: Text("Select a date to view tasks"))
                  : (_events[DateTime(
                              _selected!.year,
                              _selected!.month,
                              _selected!.day,
                            )]
                            ?.isEmpty ??
                        true)
                  ? const Center(child: Text("No tasks for this day"))
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children:
                          _events[DateTime(
                                _selected!.year,
                                _selected!.month,
                                _selected!.day,
                              )]!
                              .map(
                                (t) => Card(
                                  child: ListTile(
                                    leading: const Icon(
                                      Icons.task_alt,
                                      color: kPrimary,
                                    ),
                                    title: Text(t['title']),
                                    subtitle: Text(
                                      "Assigned to: ${t['staffName']}",
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _TeamsTabView extends StatelessWidget {
  const _TeamsTabView();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: snap.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = snap.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final String role = data['role'] ?? 'staff';

            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: role == 'admin' ? kPrimary : kSecondary,
                  child: const Icon(Icons.person, color: Colors.white),
                ),
                title: Text(
                  data['fullName'] ?? 'User',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(data['email']),
                trailing: PopupMenuButton<String>(
                  onSelected: (val) => doc.reference.update({'role': val}),
                  itemBuilder: (c) => [
                    const PopupMenuItem(
                      value: 'admin',
                      child: Text("Promote to Admin"),
                    ),
                    const PopupMenuItem(
                      value: 'staff',
                      child: Text("Set as Staff"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
