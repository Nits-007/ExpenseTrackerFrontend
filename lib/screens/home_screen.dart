import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:carousel_slider/carousel_slider.dart';
import '../services/api_services.dart';
import 'analytics_screen.dart';
import 'ai_screen.dart';
import 'budget_screen.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService api = ApiService();
  List<dynamic> expenses = [];
  List<dynamic> categories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _fetchData() async {
    setState(() => isLoading = true); // Show loading when refreshing
    final fetchedExpenses = await api.getExpenses();
    final fetchedCategories = await api.getCategories();
    if (mounted) {
      setState(() {
        expenses = fetchedExpenses;
        categories = fetchedCategories;
        isLoading = false;
      });
    }
  }

  void _confirmDelete(int expenseId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Delete Expense?"),
        content: Text("Are you sure you want to remove this entry?"),
        actions: [
          TextButton(
            child: Text("Cancel"),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child: Text("Delete", style: TextStyle(color: Colors.red)),
            onPressed: () async {
              Navigator.of(ctx).pop(); // Close dialog

              setState(() => isLoading = true); // Show loading
              try {
                await api.deleteExpense(expenseId); // Call API
                _fetchData(); // Refresh list
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Expense deleted")),
                );
              } catch (e) {
                setState(() => isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Failed to delete")),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ... [Keep _calculateTotal, _getCategoryIcon, _buildImageFeatureCard, etc. exactly the same] ...
  double _calculateTotal() {
    double total = 0;
    for (var e in expenses) {
      total += double.tryParse(e['amount'].toString()) ?? 0;
    }
    return total;
  }

  IconData _getCategoryIcon(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'food':
        return Icons.fastfood;
      case 'travel':
        return Icons.flight;
      case 'shopping':
        return Icons.shopping_bag;
      case 'bills':
        return Icons.receipt;
      case 'entertainment':
        return Icons.movie;
      case 'healthcare':
        return Icons.medical_services;
      case 'miscellaneous':
        return Icons.miscellaneous_services;
      default:
        return Icons.category;
    }
  }

  Widget _buildImageFeatureCard(
      String title, String imageUrl, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          image:
              DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover),
          boxShadow: [
            BoxShadow(
                color: Colors.black26, blurRadius: 4, offset: Offset(0, 4))
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              colors: [
                Colors.black.withOpacity(0.1),
                Colors.black.withOpacity(0.7)
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          alignment: Alignment.bottomCenter,
          padding: EdgeInsets.all(12),
          child: Text(
            title,
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
                shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
          ),
        ),
      ),
    );
  }

  // --- NEW: Handle Actions ---
  void _handleMenuAction(String value) async {
    if (value == 'logout') {
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => LoginScreen()), (route) => false);
    } else if (value == 'reset') {
      _showResetConfirmation();
    }
  }

  void _showResetConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Reset All Data?"),
        content: Text(
            "This will permanently delete all your expenses and budgets. This action cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              setState(() => isLoading = true); // Show spinner
              await api.wipeAllData(); // Calls the new API method
              _fetchData(); // Refresh (should be empty now)
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("All data wiped successfully.")));
            },
            child:
                Text("Delete Everything", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // [Same Feature Widgets List]
    final List<Widget> featureWidgets = [
      _buildImageFeatureCard(
        "Analytics",
        "https://images.unsplash.com/photo-1551288049-bebda4e38f71?auto=format&fit=crop&w=500&q=80",
        () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => AnalyticsScreen())),
      ),
      _buildImageFeatureCard(
        "Budgets",
        "https://images.unsplash.com/photo-1579621970563-ebec7560ff3e?auto=format&fit=crop&w=500&q=80",
        () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => BudgetScreen())),
      ),
      _buildImageFeatureCard(
        "AI Advisor",
        "https://images.unsplash.com/photo-1677442136019-21780ecad995?auto=format&fit=crop&w=500&q=80",
        () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => AIScreen())),
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Dashboard",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          // --- NEW: Popup Menu instead of just Logout ---
          PopupMenuButton<String>(
            icon: Icon(Icons.settings, color: Colors.black),
            onSelected: _handleMenuAction,
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem(
                  value: 'reset',
                  child: Row(children: [
                    Icon(Icons.delete_forever, color: Colors.red),
                    SizedBox(width: 8),
                    Text("Reset Data", style: TextStyle(color: Colors.red))
                  ]),
                ),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(children: [
                    Icon(Icons.logout, color: Colors.black),
                    SizedBox(width: 8),
                    Text("Logout")
                  ]),
                ),
              ];
            },
          )
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Carousel
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15.0),
                  child: CarouselSlider(
                    options: CarouselOptions(
                      height: 140.0,
                      enlargeCenterPage: true,
                      autoPlay: true,
                      autoPlayInterval: Duration(seconds: 2),
                      aspectRatio: 16 / 9,
                      enableInfiniteScroll: true,
                      viewportFraction: 0.5,
                    ),
                    items: featureWidgets,
                  ),
                ),

                // 2. Balance Card
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black87, Colors.grey[800]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black26,
                          blurRadius: 10,
                          offset: Offset(0, 5))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total Spent This Month",
                          style:
                              TextStyle(color: Colors.white70, fontSize: 14)),
                      SizedBox(height: 5),
                      Text(
                        NumberFormat.currency(symbol: "\$")
                            .format(_calculateTotal()),
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16.0, vertical: 12),
                  child: Text("Recent Expenses",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),

                // 3. List
                Expanded(
                  child: expenses.isEmpty
                      ? Center(child: Text("No expenses yet"))
                      : ListView.builder(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          itemCount: expenses.length,
                          itemBuilder: (context, index) {
                            final expense = expenses[index];
                            final date = DateTime.parse(expense['created_at']);
                            final description = expense['description'] ?? '';
                            return Card(
                              elevation: 0,
                              color: Colors.grey[50],
                              margin: EdgeInsets.only(bottom: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                leading: Container(
                                  padding: EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border:
                                          Border.all(color: Colors.grey[200]!)),
                                  child: Icon(
                                      _getCategoryIcon(
                                          expense['category_name'] ?? ''),
                                      color: Colors.black87),
                                ),
                                title: Text(
                                    expense['category_name'] ?? 'Uncategorized',
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (description.isNotEmpty)
                                      Text(description,
                                          style: TextStyle(
                                              color: Colors.black87,
                                              fontSize: 13)),
                                    Text(
                                        DateFormat('MMM d, h:mm a')
                                            .format(date),
                                        style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                                // --- UPDATED TRAILING SECTION ---
                                trailing: Row(
                                  mainAxisSize: MainAxisSize
                                      .min, // Important to keep Row compact
                                  children: [
                                    Text(
                                      "-\$${expense['amount']}",
                                      style: TextStyle(
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16),
                                    ),
                                    SizedBox(
                                        width:
                                            8), // Space between amount and button
                                    IconButton(
                                      icon: Icon(Icons.delete_outline,
                                          color: Colors.grey, size: 20),
                                      onPressed: () {
                                        // Ensure your expense object has an 'id' field
                                        if (expense['id'] != null) {
                                          _confirmDelete(expense['id']);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.black,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: _showAddExpenseDialog, // Keep your existing logic
      ),
    );
  }

  // --- Keep your existing _showAddExpenseDialog method here ---
  void _showAddExpenseDialog() {
    TextEditingController amountController = TextEditingController();
    TextEditingController descController = TextEditingController();
    int? selectedCategory;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Add New Expense",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              SizedBox(height: 15),
              TextField(
                controller: amountController,
                decoration: InputDecoration(
                  labelText: "Amount",
                  prefixText: "\$ ",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
              ),
              SizedBox(height: 15),
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  labelText: "Description (e.g. Lunch with Mom)",
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              SizedBox(height: 15),
              DropdownButtonFormField<int>(
                decoration: InputDecoration(
                  labelText: "Category",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                value: selectedCategory,
                items: categories.map<DropdownMenuItem<int>>((cat) {
                  return DropdownMenuItem<int>(
                    value: cat['id'],
                    child: Text(cat['name']),
                  );
                }).toList(),
                onChanged: (val) => selectedCategory = val,
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.black),
                  onPressed: () async {
                    if (amountController.text.isNotEmpty &&
                        selectedCategory != null) {
                      await api.addExpense(amountController.text,
                          selectedCategory!, descController.text);
                      Navigator.pop(context);
                      _fetchData();
                    }
                  },
                  child: Text("Add Expense",
                      style: TextStyle(color: Colors.white)),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }
}
