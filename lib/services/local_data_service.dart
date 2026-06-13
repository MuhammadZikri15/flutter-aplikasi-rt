import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalDataService {
  static const String produkKey = "produk_data";
  static const String kategoriKey = "kategori_data";
  static const String transaksiKey = "transaksi_data";

  // =========================
  // PRODUK
  // =========================

  static Future<void> saveProduk(List<Map<String, dynamic>> produk) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final List<Map<String, dynamic>> dataBersih =
        produk.map((item) {
          return Map<String, dynamic>.from(item);
        }).toList();

    await prefs.setString(produkKey, jsonEncode(dataBersih));
  }

  static Future<List<Map<String, dynamic>>> loadProduk() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(produkKey);

    if (data == null || data.trim().isEmpty) {
      return [];
    }

    try {
      final dynamic decoded = jsonDecode(data);

      if (decoded is! List) {
        return [];
      }

      return decoded
          .map<Map<String, dynamic>>((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }

            return <String, dynamic>{};
          })
          .where((item) {
            return item.isNotEmpty;
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearProduk() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(produkKey);
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value;

    if (value is double) return value.toInt();

    return int.tryParse(value.toString()) ?? 0;
  }

  static bool _isSameProduk({
    required Map<String, dynamic> produk,
    required dynamic idProduk,
  }) {
    final String target = idProduk.toString();

    final List<String> kemungkinanKey = [
      'id',
      'id_produk',
      'produk_id',
      'kode_produk',
      'kode',
    ];

    for (final key in kemungkinanKey) {
      if (produk.containsKey(key) && produk[key].toString() == target) {
        return true;
      }
    }

    return false;
  }

  static Future<void> kurangiStokProduk({
    required dynamic idProduk,
    required int jumlahBeli,
  }) async {
    if (jumlahBeli <= 0) {
      throw Exception('Jumlah beli harus lebih dari 0');
    }

    final List<Map<String, dynamic>> produk = await loadProduk();

    final int index = produk.indexWhere((item) {
      return _isSameProduk(produk: item, idProduk: idProduk);
    });

    if (index == -1) {
      throw Exception('Produk tidak ditemukan');
    }

    final int stokSekarang = _parseInt(produk[index]['stok']);

    if (stokSekarang < jumlahBeli) {
      final String namaProduk =
          produk[index]['nama_produk']?.toString() ??
          produk[index]['nama']?.toString() ??
          'Produk';

      throw Exception(
        'Stok $namaProduk tidak cukup. Stok tersedia: $stokSekarang',
      );
    }

    produk[index]['stok'] = stokSekarang - jumlahBeli;

    await saveProduk(produk);
  }

  static Future<void> tambahStokProduk({
    required dynamic idProduk,
    required int jumlahTambah,
  }) async {
    if (jumlahTambah <= 0) {
      throw Exception('Jumlah tambah stok harus lebih dari 0');
    }

    final List<Map<String, dynamic>> produk = await loadProduk();

    final int index = produk.indexWhere((item) {
      return _isSameProduk(produk: item, idProduk: idProduk);
    });

    if (index == -1) {
      throw Exception('Produk tidak ditemukan');
    }

    final int stokSekarang = _parseInt(produk[index]['stok']);

    produk[index]['stok'] = stokSekarang + jumlahTambah;

    await saveProduk(produk);
  }

  static Future<void> ubahStokProduk({
    required dynamic idProduk,
    required int stokBaru,
  }) async {
    if (stokBaru < 0) {
      throw Exception('Stok tidak boleh kurang dari 0');
    }

    final List<Map<String, dynamic>> produk = await loadProduk();

    final int index = produk.indexWhere((item) {
      return _isSameProduk(produk: item, idProduk: idProduk);
    });

    if (index == -1) {
      throw Exception('Produk tidak ditemukan');
    }

    produk[index]['stok'] = stokBaru;

    await saveProduk(produk);
  }

  static Future<int> getStokProduk({required dynamic idProduk}) async {
    final List<Map<String, dynamic>> produk = await loadProduk();

    final int index = produk.indexWhere((item) {
      return _isSameProduk(produk: item, idProduk: idProduk);
    });

    if (index == -1) {
      return 0;
    }

    return _parseInt(produk[index]['stok']);
  }

  // =========================
  // KATEGORI
  // =========================

  static Future<void> saveKategori(List<Map<String, dynamic>> kategori) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final List<Map<String, dynamic>> dataBersih =
        kategori.map((item) {
          return Map<String, dynamic>.from(item);
        }).toList();

    await prefs.setString(kategoriKey, jsonEncode(dataBersih));
  }

  static Future<List<Map<String, dynamic>>> loadKategori() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(kategoriKey);

    if (data == null || data.trim().isEmpty) {
      return [];
    }

    try {
      final dynamic decoded = jsonDecode(data);

      if (decoded is! List) {
        return [];
      }

      return decoded
          .map<Map<String, dynamic>>((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }

            return <String, dynamic>{};
          })
          .where((item) {
            return item.isNotEmpty;
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearKategori() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(kategoriKey);
  }

  // =========================
  // TRANSAKSI
  // =========================

  static Future<void> saveTransaksi(
    List<Map<String, dynamic>> transaksi,
  ) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final List<Map<String, dynamic>> dataBersih =
        transaksi.map((item) {
          return Map<String, dynamic>.from(item);
        }).toList();

    await prefs.setString(transaksiKey, jsonEncode(dataBersih));
  }

  static Future<List<Map<String, dynamic>>> loadTransaksi() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(transaksiKey);

    if (data == null || data.trim().isEmpty) {
      return [];
    }

    try {
      final dynamic decoded = jsonDecode(data);

      if (decoded is! List) {
        return [];
      }

      return decoded
          .map<Map<String, dynamic>>((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }

            return <String, dynamic>{};
          })
          .where((item) {
            return item.isNotEmpty;
          })
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> tambahTransaksi(
    Map<String, dynamic> transaksiBaru,
  ) async {
    final List<Map<String, dynamic>> transaksi = await loadTransaksi();

    transaksi.insert(0, Map<String, dynamic>.from(transaksiBaru));

    await saveTransaksi(transaksi);
  }

  static Future<void> clearTransaksi() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(transaksiKey);
  }

  // =========================
  // RESET SEMUA DATA
  // =========================

  static Future<void> clearAllData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.remove(produkKey);
    await prefs.remove(kategoriKey);
    await prefs.remove(transaksiKey);
  }
}
