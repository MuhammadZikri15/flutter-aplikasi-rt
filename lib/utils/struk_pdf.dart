import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';

// ================= GENERATE NOMOR TRANSAKSI =================
String generateNoTransaksi() {
  final now = DateTime.now();
  return "TRX${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}"
      "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";
}

// ================= GENERATE PDF =================
Future<pw.Document> generateStrukPDF({
  required List<Map<String, dynamic>> cart,
  required int total,
}) async {
  final pdf = pw.Document();
  final formatRupiah = NumberFormat("#,###", "id_ID");
  final noTransaksi = generateNoTransaksi();

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      build: (context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // ================= HEADER =================
            pw.Center(
              child: pw.Text(
                "TOKO SAYUR ZIKRI",
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

            pw.SizedBox(height: 4),

            pw.Center(
              child: pw.Text(
                "Jl. Contoh No.1",
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),

            pw.SizedBox(height: 6),
            pw.Divider(),

            // ================= INFO =================
            pw.Text(
              "No: $noTransaksi",
              style: const pw.TextStyle(fontSize: 10),
            ),

            pw.Text(
              DateFormat("dd/MM/yyyy HH:mm").format(DateTime.now()),
              style: const pw.TextStyle(fontSize: 10),
            ),

            pw.SizedBox(height: 8),

            // ================= LIST PRODUK =================
            ...cart.map((item) {
              return pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Nama produk
                    pw.Text(
                      item['nama'],
                      style: const pw.TextStyle(fontSize: 10),
                    ),

                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          "${item['qty']} x ${formatRupiah.format(item['harga'])}",
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                        pw.Text(
                          formatRupiah.format(item['qty'] * item['harga']),
                          style: const pw.TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),

            pw.Divider(),

            // ================= TOTAL =================
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  "TOTAL",
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  "Rp ${formatRupiah.format(total)}",
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),

            pw.SizedBox(height: 10),

            // ================= FOOTER =================
            pw.Center(
              child: pw.Text(
                "Terima Kasih 🙏",
                style: const pw.TextStyle(fontSize: 10),
              ),
            ),
          ],
        );
      },
    ),
  );

  return pdf;
}
