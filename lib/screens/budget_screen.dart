import 'package:flutter/material.dart';
import '../services/api_services.dart';

class BudgetScreen extends StatefulWidget {
  @override
  _BudgetScreenState createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final ApiService api = ApiService();
  List<dynamic> budgets = [];
  List<dynamic> expenses = [];
  List<dynamic> categories = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _fetchData() async {
    // Fetch all necessary data in parallel
    final b = await api.getBudgets();
    final c = await api.getCategories();
    final e = await api.getExpenses();

    if (mounted) {
      setState(() {
        budgets = b;
        categories = c;
        expenses = e;
        isLoading = false;
      });
    }
  }

  // Calculate spent amount for a specific category
  double _getSpentForCategory(int categoryId) {
    double total = 0;
    for (var expense in expenses) {
      if (expense['category'] == categoryId) {
        total += double.tryParse(expense['amount'].toString()) ?? 0;
      }
    }
    return total;
  }

  // UPDATED: Use a BottomSheet instead of Dialog for a modern feel
  void _showSetBudgetSheet({int? categoryId, String? currentLimit}) {
    bool isEditing = categoryId != null;
    TextEditingController limitController =
        TextEditingController(text: currentLimit);
    int? selectedCategory = categoryId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows sheet to resize with keyboard
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(builder: (context, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              top: 24,
              left: 24,
              right: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? "Edit Budget Limit" : "New Category Budget",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 20),

                // Category Dropdown
                Text("Category",
                    style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: selectedCategory,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  hint: Text("Select Category"),
                  items: categories.map<DropdownMenuItem<int>>((cat) {
                    return DropdownMenuItem<int>(
                      value: cat['id'],
                      child: Text(cat['name']),
                    );
                  }).toList(),
                  // Disable change if editing to prevent conflicts
                  onChanged: isEditing
                      ? null
                      : (val) => setSheetState(() => selectedCategory = val),
                ),
                SizedBox(height: 16),

                // Amount Input
                Text("Monthly Limit",
                    style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                SizedBox(height: 8),
                TextField(
                  controller: limitController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    prefixText: "\$ ",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                SizedBox(height: 24),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      if (selectedCategory != null &&
                          limitController.text.isNotEmpty) {
                        // Close sheet immediately
                        Navigator.pop(context);
                        // Show loading or optimistic update could happen here
                        await api.setBudget(
                            selectedCategory!, limitController.text);
                        // Refresh data
                        _fetchData();
                      }
                    },
                    child: Text("Save Limit",
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Spending Limits",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.black))
          : budgets.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  padding: EdgeInsets.all(20),
                  itemCount: budgets.length,
                  separatorBuilder: (context, index) => SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildBudgetCard(budgets[index]);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSetBudgetSheet(),
        backgroundColor: Colors.black,
        icon: Icon(Icons.add, color: Colors.white),
        label: Text("Add Limit", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  // --- Helper: Empty State ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.savings_outlined, size: 40, color: Colors.grey[400]),
          ),
          SizedBox(height: 16),
          Text("No budgets set yet",
              style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey[800],
                  fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text("Set limits to track your spending habits.",
              style: TextStyle(color: Colors.grey[500])),
        ],
      ),
    );
  }

  // --- Helper: Budget Card ---
  Widget _buildBudgetCard(dynamic budget) {
    final categoryId = budget['category'];
    // Find category name safely
    final categoryName = categories.firstWhere((c) => c['id'] == categoryId,
        orElse: () => {'name': 'Unknown'})['name'];

    final double limit =
        double.tryParse(budget['monthly_limit'].toString()) ?? 0;
    final double spent = _getSpentForCategory(categoryId);

    // Logic
    final double progress = (limit > 0) ? (spent / limit).clamp(0.0, 1.0) : 1.0;
    final bool isOverBudget = spent > limit;

    // Color logic
    Color statusColor = Colors.green;
    if (progress > 0.85) statusColor = Colors.orange;
    if (isOverBudget) statusColor = Colors.red;

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Row 1: Icon, Name, Edit
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isOverBudget
                      ? Icons.warning_rounded
                      : Icons.category_outlined,
                  color: statusColor,
                  size: 20,
                ),
              ),
              SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(categoryName,
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 4),
                    Text(
                      isOverBudget
                          ? "Over Budget"
                          : "${((1 - progress) * 100).toStringAsFixed(0)}% remaining",
                      style: TextStyle(
                          color: isOverBudget ? Colors.red : Colors.grey[500],
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.edit, color: Colors.grey[400], size: 20),
                onPressed: () => _showSetBudgetSheet(
                  categoryId: categoryId,
                  currentLimit: budget['monthly_limit'].toString(),
                ),
              ),
            ],
          ),

          SizedBox(height: 20),

          // Row 2: Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[100],
              color: statusColor,
              minHeight: 12,
            ),
          ),

          SizedBox(height: 12),

          // Row 3: Numbers
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("\$${spent.toStringAsFixed(0)}",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text("of \$${limit.toStringAsFixed(0)} limit",
                  style: TextStyle(color: Colors.grey[500], fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }
}
