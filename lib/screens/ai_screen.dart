import 'package:flutter/material.dart';
import '../services/api_services.dart';
import 'dart:async';

class AIScreen extends StatefulWidget {
  @override
  _AIScreenState createState() => _AIScreenState();
}

class _AIScreenState extends State<AIScreen> {
  final ApiService api = ApiService();
  String _status = ""; // Empty initially
  String _insight = "";
  bool _isLoading = false;

  void _generateInsight() async {
    setState(() {
      _isLoading = true;
      _insight = ""; // Clear previous results
      _status = "Initializing AI...";
    });

    // 1. Trigger Task
    String? taskId = await api.triggerAI();
    if (taskId == null) {
      setState(() {
        _isLoading = false;
        _status = "Failed to start AI task.";
      });
      return;
    }

    // 2. Poll for results
    Timer.periodic(Duration(seconds: 2), (timer) async {
      // Update status randomly to keep user engaged while waiting
      if (_isLoading) {
        // Optional: Simple logic to vary loading text
        if (timer.tick % 3 == 0)
          setState(() => _status = "Analyzing expenses...");
        else if (timer.tick % 3 == 1)
          setState(() => _status = "Detecting patterns...");
        else
          setState(() => _status = "Formulating advice...");
      }

      final result = await api.fetchAIResult(taskId);

      if (result['status'] == 'ready') {
        timer.cancel();
        if (mounted) {
          setState(() {
            _isLoading = false;
            _status = "Analysis Complete";
            _insight = result['insight'];
          });
        }
      } else if (result['status'] == 'processing') {
        // Keep waiting
      } else {
        timer.cancel();
        if (mounted) {
          setState(() {
            _isLoading = false;
            _status = "Error fetching result.";
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          "AI Financial Advisor",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- Header Section ---
            Center(
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_awesome,
                    size: 48, color: Colors.blueAccent),
              ),
            ),
            SizedBox(height: 16),
            Text(
              "Your Personal Finance Analyst",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Text(
              "Get a monthly summary, spending habits analysis, and budget recommendations powered by AI.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            SizedBox(height: 30),

            // --- Action Button ---
            SizedBox(
              height: 55,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _generateInsight,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 5,
                ),
                icon: _isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Icon(Icons.analytics_outlined),
                label: Text(
                  _isLoading ? "Processing..." : "Generate Monthly Insight",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            SizedBox(height: 20),

            // --- Status / Loading Indicator ---
            if (_isLoading) ...[
              Center(
                child: Column(
                  children: [
                    SizedBox(height: 20),
                    Text(
                      _status,
                      style: TextStyle(
                          color: Colors.blueGrey, fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
              ),
            ],

            // --- Result Card ---
            if (_insight.isNotEmpty) ...[
              SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[200]!),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: Colors.amber[700]),
                        SizedBox(width: 8),
                        Text(
                          "AI Insights",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 30),
                    Text(
                      _insight,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.6, // Better line spacing for reading
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),
              Center(
                child: Text(
                  "AI generated content can be inaccurate. Please review carefully.",
                  style: TextStyle(color: Colors.grey[400], fontSize: 10),
                ),
              )
            ],
          ],
        ),
      ),
    );
  }
}
