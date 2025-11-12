import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AIAssistantDialog extends StatefulWidget {
  const AIAssistantDialog({super.key});

  @override
  State<AIAssistantDialog> createState() => _AIAssistantDialogState();
}

class _AIAssistantDialogState extends State<AIAssistantDialog> {
  // ====== Chat state ======
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, String>> messages = [];
  bool isLoading = false;

  // ====== Compare state ======
  String mode = "menu"; // menu | chat | compare
  List<dynamic> categories = [];
  List<dynamic> products = [];
  int? selectedCategoryId;
  int? id1, id2;
  Map<String, dynamic>? compareResult;

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  // ====== Fetch Categories ======
  Future<void> fetchCategories() async {
    try {
      final res = await http.get(
        Uri.parse("https://api.recloopmart.com/api/Category"),
      );
      if (res.statusCode == 200) {
        setState(() => categories = jsonDecode(res.body));
      }
    } catch (_) {}
  }

  // ====== Fetch Products By Category ======
  Future<void> fetchProducts(int categoryId) async {
    setState(() {
      products = [];
      id1 = id2 = null;
      compareResult = null;
    });
    try {
      final res = await http.get(
        Uri.parse(
          "https://api.recloopmart.com/api/Product/category/$categoryId",
        ),
      );
      if (res.statusCode == 200) {
        setState(() => products = jsonDecode(res.body));
      }
    } catch (_) {}
  }

  // ====== Compare Products ======
  Future<void> compareProducts() async {
    if (id1 == null || id2 == null) return;
    setState(() => isLoading = true);
    try {
      final res = await http.get(
        Uri.parse("https://api.recloopmart.com/api/Product/compare/$id1/$id2"),
      );
      if (res.statusCode == 200) {
        setState(() => compareResult = jsonDecode(res.body));
      }
    } catch (_) {
      compareResult = {"error": "Không thể kết nối máy chủ."};
    } finally {
      setState(() => isLoading = false);
    }
  }

  // ====== Send Chat Message ======
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    setState(() {
      messages.add({"role": "user", "text": text});
      isLoading = true;
    });
    _controller.clear();

    try {
      final res = await http.post(
        Uri.parse("https://api.recloopmart.com/api/Ai/ask"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(text),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final reply =
            data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"] ??
            "Không có phản hồi.";
        setState(() => messages.add({"role": "bot", "text": reply}));
      } else {
        messages.add({"role": "bot", "text": "Lỗi server: ${res.statusCode}"});
      }
    } catch (e) {
      messages.add({"role": "bot", "text": "⚠️ Không kết nối được API."});
    } finally {
      setState(() => isLoading = false);
      Future.delayed(const Duration(milliseconds: 300), () {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    }
  }

  // ====== BUILD ======
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 360,
        height: 480,
        padding: const EdgeInsets.all(16),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    switch (mode) {
      case "chat":
        return _buildChatUI();
      case "compare":
        return _buildCompareUI();
      default:
        return _buildMenuUI();
    }
  }

  // ====== MENU ======
  Widget _buildMenuUI() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.smart_toy_rounded, size: 48, color: Colors.blueAccent),
        const SizedBox(height: 10),
        const Text(
          "Trợ lý AI - Recloop Mart",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blueAccent,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          "Tôi có thể giúp bạn so sánh hoặc phân tích sản phẩm bằng AI.",
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 14),
        ),
        const SizedBox(height: 24),
        _menuButton(
          "🔍 So Sánh Sản Phẩm",
          [Color(0xFF9C27B0), Color(0xFF673AB7)],
          () {
            setState(() => mode = "compare");
          },
        ),
        const SizedBox(height: 12),
        _menuButton("🧠 Phân Tích Sản Phẩm", [
          Color(0xFFFF5722),
          Color(0xFFFF7043),
        ], () {}),
        const SizedBox(height: 12),
        _menuButton(
          "💬 Chat Với AI",
          [Color(0xFF2196F3), Color(0xFF42A5F5)],
          () {
            setState(() => mode = "chat");
          },
        ),
      ],
    );
  }

  Widget _menuButton(String text, List<Color> gradient, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(colors: gradient),
          boxShadow: [
            BoxShadow(
              color: gradient.last.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  // ====== CHAT UI ======
  Widget _buildChatUI() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "💬 Chat Với AI",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() => mode = "menu"),
            ),
          ],
        ),
        const Divider(),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              final isUser = msg["role"] == "user";
              return Align(
                alignment: isUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isUser
                        ? Colors.blueAccent.withOpacity(0.9)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    msg["text"] ?? "",
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.all(8),
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: "Nhập câu hỏi...",
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.send, color: Colors.blueAccent),
              onPressed: () => sendMessage(_controller.text),
            ),
          ],
        ),
      ],
    );
  }

  // ====== COMPARE UI ======
  Widget _buildCompareUI() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() => mode = "menu"),
            ),
            const Text(
              "⚖️ So Sánh Sản Phẩm",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<int>(
          decoration: const InputDecoration(
            labelText: "Chọn danh mục sản phẩm",
            border: OutlineInputBorder(),
          ),
          value: selectedCategoryId,
          items: categories
              .map<DropdownMenuItem<int>>(
                (cat) => DropdownMenuItem<int>(
                  value: cat['id'] is int
                      ? cat['id']
                      : int.tryParse(cat['id'].toString()),
                  child: Text(cat['name'].toString()),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) {
              setState(() => selectedCategoryId = v);
              fetchProducts(v);
            }
          },
        ),
        const SizedBox(height: 8),
        Expanded(
          child: products.isEmpty
              ? const Center(child: Text("Chưa có sản phẩm"))
              : ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final p = products[i];
                    final selected = p['id'] == id1 || p['id'] == id2;
                    return ListTile(
                      leading:
                          (p['imageUrls'] != null && p['imageUrls'].isNotEmpty)
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.network(
                                p['imageUrls'][0],
                                width: 45,
                                height: 45,
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.image_not_supported),
                      title: Text(p['title']),
                      subtitle: Text("${p['price']} ₫"),
                      trailing: Checkbox(
                        value: selected,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              if (id1 == null) {
                                id1 = p['id'];
                              } else if (id2 == null && p['id'] != id1) {
                                id2 = p['id'];
                              }
                            } else {
                              if (p['id'] == id1) id1 = null;
                              if (p['id'] == id2) id2 = null;
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
        ),
        ElevatedButton(
          onPressed: (id1 != null && id2 != null) ? compareProducts : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            minimumSize: const Size(double.infinity, 45),
          ),
          child: const Text("⚖️ So sánh ngay"),
        ),
        if (compareResult != null)
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade300,
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(
                      child: Text(
                        "📊 Kết quả so sánh AI",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (compareResult!['product1'] != null &&
                        compareResult!['product2'] != null)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildProductColumn(compareResult!['product1']),
                          const Icon(
                            Icons.compare_arrows,
                            color: Colors.blueAccent,
                            size: 30,
                          ),
                          _buildProductColumn(compareResult!['product2']),
                        ],
                      ),
                    const SizedBox(height: 10),
                    if (compareResult!['candidates'] != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          compareResult!["candidates"][0]["content"]["parts"][0]["text"]
                              .toString(),
                          style: const TextStyle(fontSize: 14),
                        ),
                      )
                    else
                      Text(
                        jsonEncode(compareResult),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ====== Product Display ======
  Widget _buildProductColumn(Map<String, dynamic> product) {
    final img =
        (product['imageUrls'] != null &&
            product['imageUrls'] is List &&
            product['imageUrls'].isNotEmpty)
        ? product['imageUrls'][0]
        : null;

    return Column(
      children: [
        if (img != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(img, width: 80, height: 80, fit: BoxFit.cover),
          ),
        const SizedBox(height: 6),
        Text(
          product['title'] ?? 'Không rõ',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          "${product['price'] ?? 0} ₫",
          style: const TextStyle(color: Colors.blueAccent, fontSize: 13),
        ),
      ],
    );
  }
}
