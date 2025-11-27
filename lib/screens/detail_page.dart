import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/api_service.dart';
import '../models/restaurant_model.dart';

class DetailPage extends StatefulWidget {
  final String restaurantId;
  const DetailPage({super.key, required this.restaurantId});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final ApiService _apiService = ApiService();
  late Box<Restaurant> _favBox;
  late Future<RestaurantDetail> _detailFuture;
  
  late String _username;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _favBox = Hive.box<Restaurant>('favorites');
    
    // Ambil username untuk key spesifik
    var sessionBox = Hive.box('session');
    _username = sessionBox.get('username', defaultValue: 'Guest');

    // Cek favorit
    _isFavorite = _favBox.containsKey(_getUserSpecificKey());
    
    _fetchDetail(); 
  }

  String _getUserSpecificKey() {
    return '${_username}_${widget.restaurantId}';
  }

  void _fetchDetail() {
    setState(() {
      _detailFuture = _apiService.getDetail(widget.restaurantId);
    });
  }

  void _toggleFavorite(RestaurantDetail detail) {
    final String userKey = _getUserSpecificKey();

    setState(() {
      if (_isFavorite) {
        _favBox.delete(userKey);
        _isFavorite = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Dihapus dari Favorit"), backgroundColor: Colors.red),
        );
      } else {
        final restoToSave = Restaurant(
          id: detail.id,
          name: detail.name,
          description: detail.description,
          pictureId: detail.pictureId,
          city: detail.city,
          rating: detail.rating,
        );
        _favBox.put(userKey, restoToSave);
        _isFavorite = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ditambahkan ke Favorit"), backgroundColor: Colors.green),
        );
      }
    });
  }

  // --- LOGIC REVIEW ---
  void _addReview(String reviewText) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      List<CustomerReview> updatedReviews = await _apiService.postReview(
        widget.restaurantId, 
        _username, 
        reviewText
      );

      if (!mounted) return;
      Navigator.pop(context); 

      setState(() {
        _detailFuture = _detailFuture.then((currentDetail) {
          return RestaurantDetail(
            id: currentDetail.id,
            name: currentDetail.name,
            description: currentDetail.description,
            city: currentDetail.city,
            address: currentDetail.address,
            pictureId: currentDetail.pictureId,
            rating: currentDetail.rating,
            categories: currentDetail.categories,
            menus: currentDetail.menus,
            customerReviews: updatedReviews, 
          );
        });
      });
      Navigator.pop(context); 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Review berhasil dikirim!"), backgroundColor: Colors.green),
      );

    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal: $e"), backgroundColor: Colors.red),
      );
    }
  }

  void _showReviewDialog() {
    final TextEditingController reviewController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Tulis Ulasan"),
          content: TextField(
            controller: reviewController,
            decoration: const InputDecoration(
              hintText: "Berikan ulasanmu...",
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: () {
                if (reviewController.text.isNotEmpty) {
                  _addReview(reviewController.text);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text("Kirim", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Detail Restoran", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.orange,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          FutureBuilder<RestaurantDetail>(
            future: _detailFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              return IconButton(
                icon: Icon(
                  _isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: _isFavorite ? Colors.red : Colors.white,
                ),
                onPressed: () => _toggleFavorite(snapshot.data!),
              );
            },
          )
        ],
      ),
      body: FutureBuilder<RestaurantDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: TextButton(onPressed: _fetchDetail, child: const Text("Muat Ulang")));
          } else if (!snapshot.hasData) {
            return const Center(child: Text("Data Kosong"));
          }

          var detail = snapshot.data!;
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                _buildMainCard(detail),
                const SizedBox(height: 16),
                _buildMenuCard(detail),
                const SizedBox(height: 16),
                _buildReviewCard(detail),
                const SizedBox(height: 60),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showReviewDialog,
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.rate_review, color: Colors.white),
        label: const Text("Ulas", style: TextStyle(color: Colors.white)),
      ),
    );
  }

  // --- 1. MAIN CARD (Info Utama) ---
  Widget _buildMainCard(RestaurantDetail detail) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.network(
              "https://restaurant-api.dicoding.dev/images/medium/${detail.pictureId}",
              width: double.infinity,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (ctx, err, _) => Container(height: 220, color: Colors.grey[300]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(detail.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, height: 1.1)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        const Icon(Icons.star, size: 16, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(detail.rating.toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                      ]),
                    )
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.location_city, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Text(detail.city, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 28),
                  child: Text(detail.address, style: const TextStyle(color: Colors.grey)),
                ),
                
                const SizedBox(height: 16),
                
                // UPDATE: Menambahkan Label "Kategori"
                const Text("Kategori", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: detail.categories.map((cat) => Chip(
                    label: Text(cat.name, style: const TextStyle(fontSize: 12, color: Colors.white)),
                    backgroundColor: Colors.orange[400],
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  )).toList(),
                ),

                const Divider(height: 30),
                const Text("Deskripsi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(detail.description, textAlign: TextAlign.justify, style: TextStyle(color: Colors.grey[800], height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 2. MENU CARD (Grid 2 Kolom) ---
  Widget _buildMenuCard(RestaurantDetail detail) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Menu Restoran", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(height: 24),
            _buildGridMenu("Makanan", detail.menus.foods, Icons.restaurant_menu),
            const SizedBox(height: 24),
            _buildGridMenu("Minuman", detail.menus.drinks, Icons.local_cafe),
          ],
        ),
      ),
    );
  }

  // UPDATE: Menggunakan GridView untuk 2 kolom (Hemat Tempat)
  Widget _buildGridMenu(String title, List<Category> items, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.orange),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
          ],
        ),
        const SizedBox(height: 12),
        // Grid 2 Kolom
        GridView.builder(
          shrinkWrap: true, // Agar tidak error di dalam SingleChildScrollView
          physics: const NeverScrollableScrollPhysics(), // Scroll ikut parent
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, // 2 Item per baris
            childAspectRatio: 3, // Perbandingan lebar:tinggi agar item tidak terlalu tinggi
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))]
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle),
                    child: Icon(icon, size: 14, color: Colors.orange),
                  ),
                  const SizedBox(width: 8),
                  // Menggunakan Expanded agar teks panjang tidak overflow
                  Expanded(
                    child: Text(
                      item.name, 
                      style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // --- 3. REVIEW CARD ---
  Widget _buildReviewCard(RestaurantDetail detail) {
    final reviews = detail.customerReviews.reversed.toList();
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Ulasan Pelanggan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text("${reviews.length} Ulasan", style: const TextStyle(color: Colors.grey)),
              ],
            ),
            const Divider(height: 24),
            if (reviews.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(16), child: Text("Belum ada ulasan")))
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reviews.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  var review = reviews[index];
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.orange[100],
                        child: Text(review.name.isNotEmpty ? review.name[0].toUpperCase() : '?',
                            style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(review.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(review.date, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(review.review, style: const TextStyle(color: Colors.black87, fontSize: 13)),
                          ],
                        ),
                      )
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}