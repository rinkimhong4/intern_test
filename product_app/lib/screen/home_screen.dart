// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:product_app/widgets/drop_down_widget.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import '../controller/product_controller.dart';
import '../widgets/product_list_item.dart';
import 'add_edit_product_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final RefreshController _refreshController = RefreshController();

  @override
  void initState() {
    super.initState();
    // Fetch products when the screen is initialized
    Future.microtask(
      () => Provider.of<ProductController>(
        context,
        listen: false,
      ).fetchProducts(),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, int productId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Are you sure?'),
        content: const Text('Do you want to delete this product?'),
        actions: <Widget>[
          TextButton(
            child: const Text('No'),
            onPressed: () {
              Navigator.of(ctx).pop();
            },
          ),
          TextButton(
            child: const Text('Yes'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await Provider.of<ProductController>(
                  context,
                  listen: false,
                ).deleteProduct(productId);
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to delete product: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _buildAppBar,
        body: _buildBody(),
        floatingActionButton: _buildAddProductButton,
      ),
    );
  }

  AppBar get _buildAppBar {
    return AppBar(
      backgroundColor: Colors.white,
      title: const Text('Products Manage'),
      centerTitle: true,
      actions: [
        DropDownWidget(
          onSelected: (action) async {
            final provider = Provider.of<ProductController>(
              context,
              listen: false,
            );

            if (action == MenuAction.previewPdf) {
              await provider.previewPdf(context, provider.filteredProducts);
            } else if (action == MenuAction.printPdf) {
              await provider.downloadPdf(provider.filteredProducts);
            } else if (action == MenuAction.exportCsv) {
              await provider.exportCsv(provider.filteredProducts);
            }
          },
        ),
      ],
    );
  }

  Widget _buildBody() {
    return Consumer<ProductController>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.errorMessage != null) {
          return Center(child: Text('Error: ${provider.errorMessage}'));
        }

        return Column(
          children: [
            _buildSearchBar(provider),
            Expanded(
              child: SmartRefresher(
                controller: _refreshController,
                enablePullDown: true,
                header: const WaterDropHeader(),
                onRefresh: () async {
                  await provider.fetchProducts();
                  _refreshController.refreshCompleted();
                },
                child: provider.filteredProducts.isEmpty
                    ? const Center(child: Text('No products found.'))
                    : ListView.builder(
                        itemCount: provider.filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = provider.filteredProducts[index];
                          return ProductListItem(
                            product: product,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      AddEditProductScreen(product: product),
                                ),
                              );
                            },
                            onDelete: () => _showDeleteConfirmationDialog(
                              context,
                              product.productId!,
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar(ProductController provider) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        spacing: 10,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by name...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue),
              ),
            ),
            onChanged: provider.searchProducts,
          ),
          _buildFilter(provider),
        ],
      ),
    );
  }

  Widget _buildFilter(ProductController provider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'All Products',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          PopupMenuButton<String>(
            color: Colors.white,
            icon: Row(
              spacing: 10,
              children: [
                Icon(Icons.filter_list, color: Colors.black),
                Text(
                  'Filter',
                  style: TextStyle(fontSize: 14, color: Colors.black),
                ),
              ],
            ),

            onSelected: (value) {
              if (value == 'price_asc') {
                provider.sortByPrice(ascending: true);
              } else if (value == 'price_desc') {
                provider.sortByPrice(ascending: false);
              } else if (value == 'stock_asc') {
                provider.sortByStock(ascending: true);
              } else if (value == 'stock_desc') {
                provider.sortByStock(ascending: false);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'price_asc', child: Text('Price: Low')),
              PopupMenuItem(value: 'price_desc', child: Text('Price: High')),
              PopupMenuItem(value: 'stock_asc', child: Text('Stock: Low')),
              PopupMenuItem(value: 'stock_desc', child: Text('Stock: High')),
            ],
          ),
        ],
      ),
    );
  }

  FloatingActionButton get _buildAddProductButton {
    return FloatingActionButton(
      backgroundColor: Colors.blue,
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddEditProductScreen()),
        );
      },
      child: const Icon(Icons.add, color: Colors.white, size: 24),
    );
  }
}
