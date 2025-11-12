import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../widgets/product_card.dart';
import '../widgets/ai_assistant_dialog.dart'; // nhớ import nếu chưa có

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<dynamic>> _productsFuture;
  Future<List<dynamic>>? _categoriesFuture;
  int _selectedCategory = 0; // 0 = Tất cả
  String? _selectedCategoryName; // ✅ tên danh mục được chọn

  @override
  void initState() {
    super.initState();
    _productsFuture = ApiService.getProducts();
    _categoriesFuture = fetchCategories();
  }

  Future<List<dynamic>> fetchCategories() async {
    final res = await http.get(
      Uri.parse('https://api.recloopmart.com/api/Category'),
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception('Không thể tải danh mục');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<dynamic>>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }

          final products = snapshot.data ?? [];

          // ✅ Lọc sản phẩm theo danh mục
          final filteredProducts = _selectedCategory == 0
              ? products
              : products.where((p) {
                  final catName = (p['categoryName'] ?? '')
                      .toString()
                      .toLowerCase();
                  final selectedCat = (_selectedCategoryName ?? '')
                      .toLowerCase();
                  return catName == selectedCat;
                }).toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 Banner khuyến mãi
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Giảm giá lớn!",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Mua sắm sản phẩm mới nhất với ưu đãi lên đến 30%.",
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {},
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                        child: const Text("Mua ngay"),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 🔹 Danh mục sản phẩm
                const Text(
                  "Danh mục sản phẩm",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),

                FutureBuilder<List<dynamic>>(
                  future: _categoriesFuture,
                  builder: (context, catSnapshot) {
                    if (catSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (catSnapshot.hasError) {
                      return Text('Lỗi tải danh mục: ${catSnapshot.error}');
                    }

                    final categories = catSnapshot.data ?? [];

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          CategoryChip(
                            label: "Tất cả",
                            count: products.length,
                            isSelected: _selectedCategory == 0,
                            onTap: () => setState(() {
                              _selectedCategory = 0;
                              _selectedCategoryName = null;
                            }),
                          ),
                          const SizedBox(width: 6),
                          ...List.generate(categories.length, (i) {
                            final cat = categories[i];
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: CategoryChip(
                                label: cat['name'] ?? 'Danh mục',
                                count: cat['productCount'] ?? 0,
                                isSelected: _selectedCategory == cat['id'],
                                onTap: () {
                                  setState(() {
                                    _selectedCategory = cat['id'];
                                    _selectedCategoryName = cat['name'];
                                  });
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),

                // 🔹 Sản phẩm mới
                const Text(
                  "Sản phẩm mới",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),

                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) =>
                      ProductCard(product: filteredProducts[index]),
                ),
              ],
            ),
          );
        },
      ),

      // 🔹 Bong bóng AI
      floatingActionButton: _buildAIAssistant(context),
    );
  }

  // ✅ Nút mở trợ lý AI
  Widget _buildAIAssistant(BuildContext context) {
    return FloatingActionButton(
      backgroundColor: Colors.blueAccent,
      child: const Icon(Icons.smart_toy, color: Colors.white),
      onPressed: () {
        showDialog(
          context: context,
          builder: (context) => const AIAssistantDialog(),
        );
      },
    );
  }
}

// ✅ Widget hiển thị chip danh mục
class CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Chip(
        label: Text('$label ($count)'),
        backgroundColor: isSelected ? Colors.blue : Colors.grey.shade200,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
    );
  }
}
