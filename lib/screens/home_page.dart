import 'dart:async'; 
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/api_service.dart';
import '../models/restaurant_model.dart';
import 'detail_page.dart';
import 'favorite_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  final String username;
  const HomePage({super.key, required this.username});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  
  late Future<List<Restaurant>> _restaurantList;
  String _selectedCategory = 'Semua';
  bool _isSortDescending = true; 
  Timer? _debounce;

  final List<String> _categories = ['Semua', 'Italia', 'Modern', 'Sunda', 'Jawa', 'Bali', 'Sop'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    setState(() {
      if (_searchController.text.isNotEmpty) {
        _restaurantList = _performHybridSearch(_searchController.text);
      } else if (_selectedCategory != 'Semua') {
        _restaurantList = _apiService.search(_selectedCategory);
      } else {
        _restaurantList = _apiService.getList();
      }
    });
  }

  Future<List<Restaurant>> _performHybridSearch(String query) async {
    try {
      final searchResult = await _apiService.search(query);
      final listResult = await _apiService.getList();
      final cityMatches = listResult.where((resto) => 
        resto.city.toLowerCase().contains(query.toLowerCase())
      ).toList();

      final combinedList = [...searchResult, ...cityMatches];
      final uniqueIds = <String>{};
      final uniqueList = <Restaurant>[];
      for (var resto in combinedList) {
        if (uniqueIds.add(resto.id)) {
          uniqueList.add(resto);
        }
      }
      return uniqueList;
    } catch (e) {
      throw Exception("Gagal melakukan pencarian");
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _loadData();
    });
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi"),
        content: const Text("Yakin ingin keluar?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              var sessionBox = Hive.box('session');
              sessionBox.clear();
              Navigator.pushAndRemoveUntil(
                context, 
                MaterialPageRoute(builder: (context) => const LoginPage()), 
                (route) => false
              );
            },
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildHeader(),
          _buildCategoryList(),
          Expanded(child: _buildRestaurantList()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      backgroundColor: Colors.orange,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Restaurant App", style: TextStyle(fontSize: 14, color: Colors.white70)),
          Text("Halo, ${widget.username}!", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
      actions: [
        IconButton(
          tooltip: "Favorit",
          icon: const Icon(Icons.favorite, color: Colors.white),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const FavoritePage())),
        ),
        IconButton(
          tooltip: "Logout",
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: _logout,
        )
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: "Cari nama, kota, atau kategori...",
              prefixIcon: const Icon(Icons.search, color: Colors.orange),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text("Urutkan Rating: ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              InkWell(
                onTap: () {
                  setState(() {
                    _isSortDescending = !_isSortDescending;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12)
                  ),
                  child: Row(
                    children: [
                      Text(
                        _isSortDescending ? "Tertinggi" : "Terendah",
                        style: const TextStyle(color: Colors.white),
                      ),
                      Icon(
                        _isSortDescending ? Icons.arrow_downward : Icons.arrow_upward,
                        color: Colors.white,
                        size: 16,
                      )
                    ],
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildCategoryList() {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(category),
              selected: isSelected,
              selectedColor: Colors.orange,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
              ),
              onSelected: (bool selected) {
                if (selected) {
                  setState(() {
                    _selectedCategory = category;
                    _searchController.clear();
                    _loadData();
                  });
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildRestaurantList() {
    return FutureBuilder<List<Restaurant>>(
      future: _restaurantList,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
                const SizedBox(height: 10),
                const Text("Data tidak ditemukan", style: TextStyle(color: Colors.grey)),
                TextButton(onPressed: _loadData, child: const Text("Coba Lagi"))
              ],
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text("Restoran tidak ditemukan 😔"));
        }

        List<Restaurant> list = snapshot.data!;
        if (_isSortDescending) {
          list.sort((a, b) => b.rating.compareTo(a.rating));
        } else {
          list.sort((a, b) => a.rating.compareTo(b.rating));
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: list.length,
          itemBuilder: (context, index) {
            var resto = list[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 3,
              shadowColor: Colors.orange.withOpacity(0.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => DetailPage(restaurantId: resto.id)));
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: Stack(
                        children: [
                          Image.network(
                            "https://restaurant-api.dicoding.dev/images/medium/${resto.pictureId}",
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, _) => Container(
                              height: 150, color: Colors.grey[300], 
                              child: const Icon(Icons.broken_image, color: Colors.grey)
                            ),
                          ),
                          Positioned(
                            top: 10, right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.star, color: Colors.amber, size: 16),
                                  const SizedBox(width: 4),
                                  Text(
                                    resto.rating.toString(),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          )
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            resto.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(resto.city, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    )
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