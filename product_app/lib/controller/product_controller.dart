// ignore_for_file: use_rethrow_when_possible, use_build_context_synchronously

import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class ProductController with ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Product> _products = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Product> filteredProducts = [];

  List<Product> get products => _products;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _products = await _apiService.getProducts();
      filteredProducts = _products;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void searchProducts(String query) {
    if (query.isEmpty) {
      filteredProducts = products;
    } else {
      filteredProducts = products
          .where(
            (p) => p.productName.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    }
    notifyListeners();
  }

  void sortByPrice({bool ascending = true}) {
    filteredProducts.sort(
      (a, b) =>
          ascending ? a.price.compareTo(b.price) : b.price.compareTo(a.price),
    );
    notifyListeners();
  }

  // -------- PDF Generation with Amount Column --------
  Future<Uint8List> generatePdfBytes(List<Product> products) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();

    // Format the date
    final now = DateTime.now().toLocal();
    final formattedDate = DateFormat('dd-MM-yyyy, hh:mm a').format(now);

    // CENTER FORMAT
    final centerFormat = PdfStringFormat(
      alignment: PdfTextAlignment.center,
      lineAlignment: PdfVerticalAlignment.middle,
    );

    // Draw the title (CENTER)
    page.graphics.drawString(
      'Products Report',
      PdfStandardFont(PdfFontFamily.helvetica, 24, style: PdfFontStyle.bold),
      bounds: const Rect.fromLTWH(0, 0, 500, 40),
      format: centerFormat,
    );

    // Draw the date (CENTER)
    page.graphics.drawString(
      'Date: $formattedDate',
      PdfStandardFont(PdfFontFamily.helvetica, 12),
      bounds: const Rect.fromLTWH(0, 50, 500, 20),
      format: centerFormat,
    );

    final PdfGrid grid = PdfGrid();

    grid.columns.add(count: 5);
    grid.headers.add(1);

    // Header
    final PdfGridRow header = grid.headers[0];
    header.style = PdfGridRowStyle(
      backgroundBrush: PdfSolidBrush(PdfColor(0, 102, 204)),
      textBrush: PdfBrushes.white,
      font: PdfStandardFont(
        PdfFontFamily.helvetica,
        12,
        style: PdfFontStyle.bold,
      ),
    );

    // Set ALL header text alignment to center
    for (int i = 0; i < header.cells.count; i++) {
      header.cells[i].stringFormat = PdfStringFormat(
        alignment: PdfTextAlignment.center,
        lineAlignment: PdfVerticalAlignment.middle,
      );
    }

    header.cells[0].value = 'PRODUCTID';
    header.cells[1].value = 'PRODUCTNAME';
    header.cells[2].value = 'PRICE';
    header.cells[3].value = 'STOCK';
    header.cells[4].value = 'AMOUNT';

    // Rows
    for (final product in products) {
      final PdfGridRow row = grid.rows.add();
      final currencyFormat = NumberFormat.currency(
        locale: 'en_US',
        symbol: '\$',
      );

      row.cells[0].value = product.productId?.toString() ?? '';
      row.cells[1].value = product.productName;
      row.cells[2].value = currencyFormat.format(product.price);
      row.cells[3].value = product.stock.toString();
      row.cells[4].value = currencyFormat.format(product.price * product.stock);

      // CENTER ALIGN ALL ROW CELLS
      for (int i = 0; i < row.cells.count; i++) {
        row.cells[i].stringFormat = PdfStringFormat(
          alignment: PdfTextAlignment.center,
          lineAlignment: PdfVerticalAlignment.middle,
        );
      }

      row.style = PdfGridRowStyle(
        font: PdfStandardFont(PdfFontFamily.helvetica, 14),
      );
    }

    // Draw grid
    grid.draw(page: page, bounds: const Rect.fromLTWH(0, 70, 500, 700));

    final List<int> bytes = await document.save();
    document.dispose();
    return Uint8List.fromList(bytes);
  }

  // -------- Preview PDF --------
  Future<void> previewPdf(BuildContext context, List<Product> products) async {
    final Uint8List pdfBytes = await generatePdfBytes(products);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('PDF Preview')),
          body: SfPdfViewer.memory(pdfBytes),
        ),
      ),
    );
  }

  // -------- Download / Share PDF --------
  Future<void> downloadPdf(List<Product> products) async {
    final Uint8List pdfBytes = await generatePdfBytes(products);
    await Printing.sharePdf(bytes: pdfBytes, filename: 'products.pdf');
  }

  // -------- Export CSV with Amount --------
  Future<void> exportCsv(List<Product> products) async {
    List<List<String>> csvData = [
      ['PRODUCTID', 'PRODUCTNAME', 'PRICE', 'STOCK'],
      ...products.map(
        (p) => [
          p.productId?.toString() ?? '',
          p.productName,
          p.price.toStringAsFixed(2),
          p.stock.toString(),
        ],
      ),
    ];

    String csv = const ListToCsvConverter().convert(csvData);
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/products.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles([XFile(file.path)], text: 'Products CSV');
  }

  // ######################################
  void sortByStock({bool ascending = true}) {
    filteredProducts.sort(
      (a, b) =>
          ascending ? a.stock.compareTo(b.stock) : b.stock.compareTo(a.stock),
    );
    notifyListeners();
  }

  Future<void> addProduct(Product product) async {
    try {
      await _apiService.createProduct(product);
      await fetchProducts();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      throw e;
    }
  }

  Future<void> updateProduct(Product product) async {
    try {
      await _apiService.updateProduct(product.productId!, product);
      await fetchProducts();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      throw e;
    }
  }

  Future<void> deleteProduct(int id) async {
    try {
      await _apiService.deleteProduct(id);
      _products.removeWhere((product) => product.productId == id);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      throw e;
    }
  }
}
