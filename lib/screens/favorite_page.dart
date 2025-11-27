import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/restaurant_model.dart';
import 'detail_page.dart';

class FavoritePage extends StatelessWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Ambil username yang sedang login
    final sessionBox = Hive.box('session');
    final String username = sessionBox.get('username', defaultValue: 'Guest');

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Favorit Saya", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.orange,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Restaurant>('favorites').listenable(),
        builder: (context, Box<Restaurant> box, _) {
          
          // --- FILTER DATA PER USER ---
          // Ambil semua Key yang ada di Box
          final allKeys = box.keys.toList();
          
          // Filter Key yang hanya milik User ini (Dimulai dengan "username_")
          final userKeys = allKeys.where((key) => key.toString().startsWith('${username}_')).toList();

          if (userKeys.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_border, size: 80, color: Colors.orange.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  const Text("Belum ada favorit", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: userKeys.length,
            itemBuilder: (context, index) {
              // Ambil key spesifik
              final key = userKeys[index];
              // Ambil data berdasarkan key
              final Restaurant? resto = box.get(key);
              
              if (resto == null) return const SizedBox.shrink();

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
                      // Gambar Full Width
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                        child: Stack(
                          children: [
                            Image.network(
                              "https://restaurant-api.dicoding.dev/images/medium/${resto.pictureId}",
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx, err, _) => Container(
                                height: 180, color: Colors.grey[300], 
                                child: const Icon(Icons.broken_image, color: Colors.grey)
                              ),
                            ),
                            // Rating Badge
                            Positioned(
                              top: 12, left: 12,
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
                                    Text(resto.rating.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                            // Tombol Hapus (Sampah)
                            Positioned(
                              top: 8, right: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.white,
                                radius: 20,
                                child: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text("Hapus Favorit?"),
                                        content: Text("Ingin menghapus ${resto.name} dari daftar favorit?"),
                                        actions: [
                                          TextButton(onPressed: ()=> Navigator.pop(ctx), child: const Text("Batal")),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                            onPressed: () {
                                              // PENTING: Hapus menggunakan KEY yang benar
                                              box.delete(key);
                                              Navigator.pop(ctx);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text("Berhasil dihapus"), duration: Duration(seconds: 1))
                                              );
                                            },
                                            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
                                          )
                                        ],
                                      )
                                    );
                                  },
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                      
                      // Info Restoran
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resto.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(resto.city, style: const TextStyle(color: Colors.grey, fontSize: 14)),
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
      ),
    );
  }
}