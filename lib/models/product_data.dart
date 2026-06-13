import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ProductData {
  static List<Map<String, dynamic>> produk = [];

  // ===== DATA DEFAULT =====
  static final List<Map<String, dynamic>> defaultProduk = [
    {
      "nama": "Cabai Merah Keriting",
      "harga": 40000,
      "kategori": "Sayur",
      "gambar": null,
    },
    {"nama": "Pare", "harga": 6000, "kategori": "Sayur", "gambar": null},
    {
      "nama": "Tomat Merah",
      "harga": 25000,
      "kategori": "Sayur",
      "gambar": null,
    },
    {"nama": "Kentang", "harga": 20000, "kategori": "Sayur", "gambar": null},
    {"nama": "Apel", "harga": 15000, "kategori": "Buah", "gambar": null},
    {"nama": "Jeruk", "harga": 12000, "kategori": "Buah", "gambar": null},
    {"nama": "Teh Botol", "harga": 5000, "kategori": "Minuman", "gambar": null},
  ];

  // ===== LOAD =====
  static Future<void> loadProduk() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString("produk");

    if (data != null) {
      produk = List<Map<String, dynamic>>.from(jsonDecode(data));
    } else {
      // 🔥 COPY, bukan referensi
      produk = defaultProduk.map((e) => Map<String, dynamic>.from(e)).toList();

      await saveProduk();
    }
  }

  // ===== SAVE =====
  static Future<void> saveProduk() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("produk", jsonEncode(produk));
  }

  // ===== TAMBAH =====
  static Future<void> tambahProduk(Map<String, dynamic> data) async {
    produk.add(_normalize(data));
    await saveProduk();
  }

  // ===== EDIT =====
  static Future<void> editProduk(int index, Map<String, dynamic> data) async {
    if (index >= 0 && index < produk.length) {
      produk[index] = _normalize(data);
      await saveProduk();
    }
  }

  // ===== HAPUS =====
  static Future<void> hapusProduk(int index) async {
    if (index >= 0 && index < produk.length) {
      produk.removeAt(index);
      await saveProduk();
    }
  }

  // ===== NORMALIZE =====
  static Map<String, dynamic> _normalize(Map<String, dynamic> data) {
    return {
      "nama": data["nama"] ?? "",
      "harga":
          data["harga"] is int
              ? data["harga"]
              : int.tryParse(data["harga"].toString()) ?? 0,
      "kategori": data["kategori"] ?? "Lainnya",
      "gambar": data["gambar"], // base64
    };
  }
}
