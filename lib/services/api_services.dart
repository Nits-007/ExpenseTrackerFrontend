import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // CHANGE THIS URL based on your device (10.0.2.2 for Android Emulator)
  // static const String baseUrl = 'http://localhost:8000/api';
  static const String baseUrl = 'http://localhost:80/api';  //nginx reverse proxy

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  Future<void> saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', access);
    await prefs.setString('refresh_token', refresh);
  }

  Future<Map<String, String>> getHeaders() async {
    String? token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // --- Auth ---
  Future<bool> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login/'),
      body: jsonEncode({'username': username, 'password': password}),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      await saveTokens(data['access'], data['refresh']);
      return true;
    }
    return false;
  }

  Future<bool> register(String username, String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register/'),
      body: jsonEncode(
          {'username': username, 'email': email, 'password': password}),
      headers: {'Content-Type': 'application/json'},
    );
    return response.statusCode == 201;
  }

  // --- Expenses ---
  Future<List<dynamic>> getExpenses() async {
    final response = await http.get(Uri.parse('$baseUrl/expenses/'),
        headers: await getHeaders());
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<bool> addExpense(
      String amount, int categoryId, String description) async {
    final response = await http.post(
      Uri.parse('$baseUrl/expenses/'),
      body: jsonEncode({
        'amount': amount,
        'category': categoryId,
        'description': description
      }),
      headers: await getHeaders(),
    );
    return response.statusCode == 201;
  }

  Future<bool> deleteExpense(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/expenses/$id/'),
        headers: await getHeaders());
    return response.statusCode == 204;
  }

  // --- Categories ---
  Future<List<dynamic>> getCategories() async {
    final response = await http.get(Uri.parse('$baseUrl/categories/'),
        headers: await getHeaders());
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  // --- Analytics ---
  Future<Map<String, dynamic>> getMonthlyAnalytics() async {
    final response = await http.get(Uri.parse('$baseUrl/analytics/monthly/'),
        headers: await getHeaders());
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {};
  }

  // --- AI ---
  Future<String?> triggerAI() async {
    final response = await http.post(Uri.parse('$baseUrl/ai/generate/'),
        headers: await getHeaders());
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['task_id'];
    }
    return null;
  }

  Future<Map<String, dynamic>> fetchAIResult(String taskId) async {
    // Note: Using the specific task_id endpoint you created
    final response = await http.get(Uri.parse('$baseUrl/ai/result/$taskId/'),
        headers: await getHeaders());
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {'status': 'error'};
  }

  // --- Budgets ---
  Future<List<dynamic>> getBudgets() async {
    final response = await http.get(Uri.parse('$baseUrl/budgets/'),
        headers: await getHeaders());
    if (response.statusCode == 200) return jsonDecode(response.body);
    return [];
  }

  Future<bool> setBudget(int categoryId, String limit) async {
    // We use POST to create.
    // NOTE: Since your backend uses ModelViewSet, usually POST creates a new one.
    // If you want to update an existing one, you might need to handle 'PUT' or logic on the backend.
    // For now, let's try creating one. If it fails due to unique constraint, we might need a specific update logic.
    final response = await http.post(
      Uri.parse('$baseUrl/budgets/'),
      body: jsonEncode({'category': categoryId, 'monthly_limit': limit}),
      headers: await getHeaders(),
    );
    return response.statusCode == 201;
  }

  Future<bool> deleteBudget(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/budgets/$id/'),
        headers: await getHeaders());
    return response.statusCode == 204;
  }

  // --- DANGER ZONE: Wipe Data ---
  Future<void> wipeAllData() async {
    // 1. Fetch all data
    final expenses = await getExpenses();
    final budgets = await getBudgets();

    // 2. Delete all Expenses concurrently
    await Future.wait(expenses.map((e) => deleteExpense(e['id'])));

    // 3. Delete all Budgets concurrently
    await Future.wait(budgets.map((b) => deleteBudget(b['id'])));
  }
}
