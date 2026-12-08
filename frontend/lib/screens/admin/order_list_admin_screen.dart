import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';

class OrderListAdminScreen extends StatefulWidget {
  const OrderListAdminScreen({super.key});

  @override
  State<OrderListAdminScreen> createState() => _OrderListAdminScreenState();
}

class _OrderListAdminScreenState extends State<OrderListAdminScreen> {
  List<OrderModel> orders = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final result = await OrderService.getAllOrders(token);

    if (!mounted) return;

    setState(() {
      isLoading = false;
      if (result.success) {
        orders = List<OrderModel>.from(result.data);
      } else {
        errorMessage = result.message;
      }
    });
  }

  // FUNGSI YANG DIUBAH UNTUK MEMUNCULKAN ALERT DIALOG
  Future<void> changeStatus(int orderId, String newStatus) async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final result = await OrderService.updateOrderStatus(token, orderId, newStatus);

    if (!mounted) return;

    Navigator.pop(context); // Tutup loading

    // Memaksa muncul AlertDialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(result.success ? 'Berhasil' : 'Gagal Update'),
        content: Text(result.message), 
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (result.success) loadOrders(); // Refresh data jika berhasil
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'diproses':
        return Colors.blue;
      case 'siap':
        return Colors.purple; 
      case 'selesai':
        return Colors.green;
      case 'dibatalkan':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _showStatusDialog(OrderModel order) {
    List<Widget> options = [];

    if (order.status == 'pending') {
      options = [
        _buildStatusOption(context, 'Proses Pesanan', 'diproses', order.id),
        _buildStatusOption(context, 'Batalkan Pesanan', 'dibatalkan', order.id, isRed: true),
      ];
    } else if (order.status == 'diproses') {
      options = [
        _buildStatusOption(context, 'Pesanan Siap', 'siap', order.id),
        _buildStatusOption(context, 'Batalkan Pesanan', 'dibatalkan', order.id, isRed: true),
      ];
    } else if (order.status == 'siap') {
      options = [
        _buildStatusOption(context, 'Pesanan Selesai', 'selesai', order.id),
      ];
    } else {
      options = [
        const Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('Tidak ada aksi untuk status ini.', textAlign: TextAlign.center),
        )
      ];
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Ubah Status #${order.id}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: options,
          ),
        );
      },
    );
  }

  Widget _buildStatusOption(BuildContext context, String label, String status, int orderId, {bool isRed = false}) {
    return ListTile(
      title: Text(label, style: TextStyle(color: isRed ? Colors.red : Colors.black)),
      onTap: () {
        Navigator.pop(context); // Tutup dialog pilihan status
        changeStatus(orderId, status); // Panggil fungsi ubah status
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: const Text('Kelola Pesanan', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: loadOrders,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading && orders.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Colors.deepOrange));
    }

    if (errorMessage != null && orders.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(
            child: Column(
              children: [
                const Icon(Icons.error_outline, size: 50, color: Colors.red),
                const SizedBox(height: 12),
                Text(errorMessage!),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: loadOrders, child: const Text('Coba Lagi')),
              ],
            ),
          ),
        ],
      );
    }

    if (orders.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          Center(
            child: Column(
              children: [
                Icon(Icons.receipt_long, size: 80, color: Colors.grey),
                SizedBox(height: 16),
                Text('Belum ada pesanan masuk', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Pesanan #${order.id}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(order.status).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        order.status.toUpperCase(),
                        style: TextStyle(
                          color: _getStatusColor(order.status),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                
                Row(
                  children: [
                    const Icon(Icons.table_restaurant, size: 18, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text('Meja ${order.tableNumber}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Spacer(),
                    const Icon(Icons.access_time, size: 18, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(order.dateText, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  ],
                ),

                const SizedBox(height: 12),

                const Text('Pesanan:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Text('${item.quantity}x', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item.name)),
                        Text('Rp ${item.subtotal.toStringAsFixed(0)}'),
                      ],
                    ),
                  );
                }),

                if (order.notes != null && order.notes!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Catatan: ${order.notes}',
                      style: TextStyle(color: Colors.orange.shade900, fontSize: 13, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],

                const Divider(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Harga', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text(
                          'Rp ${order.totalPrice.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange),
                        ),
                      ],
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _showStatusDialog(order),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Ubah Status'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}