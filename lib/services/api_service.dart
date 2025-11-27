import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/restaurant_model.dart';

class ApiService {
  static const String _baseUrl = 'https://restaurant-api.dicoding.dev';

  // Ambil List Restoran
  Future<List<Restaurant>> getList() async {
    final response = await http.get(Uri.parse('$_baseUrl/list'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return (data['restaurants'] as List).map((e) => Restaurant.fromJson(e)).toList();
    } else {
      throw Exception('Gagal memuat data');
    }
  }

  // Ambil Detail Restoran
  Future<RestaurantDetail> getDetail(String id) async {
    // Kita panggil endpoint detail
    final response = await http.get(Uri.parse('$_baseUrl/detail/$id'));
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return RestaurantDetail.fromJson(data['restaurant']);
    } else {
      throw Exception('Gagal memuat detail');
    }
  }

  // Cari Restoran
  Future<List<Restaurant>> search(String query) async {
    final response = await http.get(Uri.parse('$_baseUrl/search?q=$query'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return (data['restaurants'] as List).map((e) => Restaurant.fromJson(e)).toList();
    } else {
      throw Exception('Gagal mencari data');
    }
  }

  // KIRIM REVIEW (PENTING)
  // Fungsi ini mengirim review DAN mengembalikan list review terbaru dari server
  Future<List<CustomerReview>> postReview(String id, String name, String review) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/review'),
      headers: {
        'Content-Type': 'application/json', // Wajib ada agar server menyimpan
        'X-Auth-Token': '12345', // Opsional untuk API Dicoding, tapi good practice
      },
      body: json.encode({
        'id': id,
        'name': name,
        'review': review,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = json.decode(response.body);
      // Server Dicoding mengembalikan properti 'customerReviews' berisi list terbaru
      return (data['customerReviews'] as List)
          .map((e) => CustomerReview.fromJson(e))
          .toList();
    } else {
      throw Exception('Gagal mengirim review. Error: ${response.statusCode}');
    }
  }
}