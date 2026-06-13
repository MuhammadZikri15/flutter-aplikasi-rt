class Transaksi {
  String id;
  int total;
  DateTime waktu;
  String metode;
  String kasir;
  String pelanggan; // 🔥 HARUS ADA
  List items;

  Transaksi({
    required this.id,
    required this.total,
    required this.waktu,
    required this.metode,
    required this.kasir,
    required this.pelanggan, // 🔥
    required this.items,
  });
}
