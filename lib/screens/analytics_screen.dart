import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart'; // Add intl to pubspec.yaml if not present
import '../services/api_services.dart';

class AnalyticsScreen extends StatefulWidget {
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final ApiService api = ApiService();

  Map<String, dynamic>? analyticsData;
  List<dynamic> allExpenses = []; // Store raw expenses here
  bool isLoading = true;
  int touchedIndex = -1; // For chart animation

  // Modern Color Palette
  final List<Color> _colors = [
    Color(0xFF4C4CFF), // Blue
    Color(0xFFFF4C4C), // Red
    Color(0xFF4CFF4C), // Green
    Color(0xFFFFB24C), // Orange
    Color(0xFF9933FF), // Purple
    Color(0xFF00BFA5), // Teal
    Color(0xFFFF33A8), // Pink
  ];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  void _fetchData() async {
    // 1. Fetch Analytics (Totals)
    final analytics = await api.getMonthlyAnalytics();
    // 2. Fetch All Expenses (For the drill-down detail view)
    final expenses = await api.getExpenses();

    if (mounted) {
      setState(() {
        analyticsData = analytics;
        allExpenses = expenses;
        isLoading = false;
      });
    }
  }

  String _formatDate(String dateString) {
    try {
      final DateTime date = DateTime.parse(dateString);
      return DateFormat.yMMMd()
          .format(date); // Requires: import 'package:intl/intl.dart';
    } catch (e) {
      return dateString; // Return original if parsing fails
    }
  }

  // --- LOGIC: Show Details on Tap ---
  void _showCategoryDetails(String categoryName) {
    //

    final relevantExpenses = allExpenses.where((expense) {
      // 1. Extract the category name safely from the expense object
      String expenseCategoryName = '';

      // Check all possible ways your API might send the name
      if (expense['category'] is String) {
        // Case A: "category": "Healthcare"
        expenseCategoryName = expense['category'];
      } else if (expense['category'] is Map) {
        // Case B: "category": { "id": 5, "name": "Healthcare" }
        expenseCategoryName = expense['category']['name'] ?? '';
      } else if (expense['category_name'] != null) {
        // Case C: "category_name": "Healthcare"
        expenseCategoryName = expense['category_name'];
      } else if (expense['category__name'] != null) {
        // Case D: "category__name": "Healthcare" (Common in Django values())
        expenseCategoryName = expense['category__name'];
      }

      // 2. Normalize strings for comparison
      // We trim() to remove accidental spaces (e.g. "Food " vs "Food")
      // We toLowerCase() to ensure "Healthcare" matches "healthcare"
      final String cleanExpenseCat = expenseCategoryName.trim().toLowerCase();
      final String cleanSelectedCat = categoryName.trim().toLowerCase();

      // OPTIONAL DEBUGGING: Uncomment the line below if the list is still empty
      // print("Comparing Expense: '$cleanExpenseCat' vs Selected: '$cleanSelectedCat'");

      return cleanExpenseCat == cleanSelectedCat;
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(categoryName,
                            style: TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("${relevantExpenses.length} Transactions",
                            style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                    IconButton(
                        icon: Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(context))
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: Colors.grey[200]),

              // List
              Expanded(
                child: relevantExpenses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.filter_list_off,
                                size: 40, color: Colors.grey),
                            SizedBox(height: 10),
                            Text("No expenses found for $categoryName",
                                style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.all(16),
                        itemCount: relevantExpenses.length,
                        itemBuilder: (context, index) {
                          final expense = relevantExpenses[index];

                          final String description =
                              expense['description'] ?? "No Description";
                          final String rawDate = expense['created_at'] ??
                              DateTime.now().toString();
                          final String amount = expense['amount'].toString();

                          return Card(
                            margin: EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            color: Colors.grey[50],
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              leading: Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border:
                                        Border.all(color: Colors.grey[200]!)),
                                child: Icon(Icons.receipt_long_rounded,
                                    size: 20, color: Colors.black),
                              ),
                              title: Text(description,
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today,
                                        size: 12, color: Colors.grey),
                                    SizedBox(width: 4),
                                    Text(_formatDate(rawDate),
                                        style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey[600])),
                                  ],
                                ),
                              ),
                              trailing: Text(
                                "-\$$amount",
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.redAccent),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double totalSpent = 0;
    if (analyticsData != null) {
      totalSpent =
          double.tryParse(analyticsData!['total_spent'].toString()) ?? 0;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Spending Analytics",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.black))
          : analyticsData == null ||
                  (analyticsData!['category_breakdown'] as List).isEmpty
              ? Center(child: Text("No spending data found."))
              : SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // [Image of Donut Chart]
                      // 1. Chart Section
                      Container(
                        height: 280,
                        child: Stack(
                          children: [
                            PieChart(
                              PieChartData(
                                pieTouchData: PieTouchData(
                                  touchCallback:
                                      (FlTouchEvent event, pieTouchResponse) {
                                    setState(() {
                                      if (!event.isInterestedForInteractions ||
                                          pieTouchResponse == null ||
                                          pieTouchResponse.touchedSection ==
                                              null) {
                                        touchedIndex = -1;
                                        return;
                                      }
                                      touchedIndex = pieTouchResponse
                                          .touchedSection!.touchedSectionIndex;
                                    });
                                  },
                                ),
                                borderData: FlBorderData(show: false),
                                sectionsSpace: 0,
                                centerSpaceRadius: 70, // Makes it a Donut
                                sections: _getSections(),
                              ),
                            ),
                            // Center Text (Total)
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("Total",
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 14)),
                                  Text(
                                    "\$${totalSpent.toStringAsFixed(0)}",
                                    style: TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 40),
                      Text("Category Breakdown",
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 15),

                      // 2. List Section
                      ListView.separated(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        itemCount:
                            (analyticsData!['category_breakdown'] as List)
                                .length,
                        separatorBuilder: (c, i) => SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = (analyticsData!['category_breakdown']
                              as List)[index];
                          final categoryName =
                              item['category__name'] ?? 'Other';
                          final double value =
                              double.tryParse(item['total'].toString()) ?? 0;
                          final double percentage =
                              totalSpent == 0 ? 0 : (value / totalSpent);
                          final color = _colors[index % _colors.length];

                          return GestureDetector(
                            onTap: () {
                              // Open Details
                              _showCategoryDetails(categoryName);
                            },
                            child: Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey[200]!),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.02),
                                      blurRadius: 10,
                                      offset: Offset(0, 4))
                                ],
                              ),
                              child: Row(
                                children: [
                                  // Color Dot
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                        color: color, shape: BoxShape.circle),
                                  ),
                                  SizedBox(width: 16),
                                  // Text Info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(categoryName,
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16)),
                                        SizedBox(height: 4),
                                        // Simple Linear Progress
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: percentage,
                                            backgroundColor: Colors.grey[100],
                                            color: color,
                                            minHeight: 6,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 20),
                                  // Amount
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text("\$${value.toStringAsFixed(0)}",
                                          style: TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 16)),
                                      Text(
                                          "${(percentage * 100).toStringAsFixed(1)}%",
                                          style: TextStyle(
                                              color: Colors.grey[500],
                                              fontSize: 12)),
                                    ],
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }

  List<PieChartSectionData> _getSections() {
    final List breakdown = analyticsData!['category_breakdown'] ?? [];
    double total =
        double.tryParse(analyticsData!['total_spent'].toString()) ?? 1;

    return List.generate(breakdown.length, (i) {
      final isTouched = i == touchedIndex;
      final item = breakdown[i];
      final value = double.tryParse(item['total'].toString()) ?? 0;
      final color = _colors[i % _colors.length];

      final radius = isTouched ? 60.0 : 50.0; // Pop out animation

      return PieChartSectionData(
        color: color,
        value: value,
        title:
            '', // Hide title on chart to make it clean (using legend instead)
        radius: radius,
        badgeWidget:
            isTouched ? _buildBadge(item['category__name'], value) : null,
        badgePositionPercentageOffset: .98,
      );
    });
  }

  // Optional: Little bubble that appears when you touch the chart
  Widget _buildBadge(String category, double amount) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 200),
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      child: Text(
        "$category\n\$${amount.toStringAsFixed(0)}",
        textAlign: TextAlign.center,
        style: TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
