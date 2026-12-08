
import 'package:flutter/material.dart';
import '../../models/menu.dart';
import '../../providers/auth_provider.dart';
import '../../services/menu_service.dart';
import 'menu_form_screen.dart';
import 'package:provider/provider.dart';

class MenuListAdminScreen extends StatefulWidget {
  const MenuListAdminScreen({super.key});

  @override
  State<MenuListAdminScreen> createState() => _MenuListAdminScreenState();
}

class _MenuListAdminScreenState extends State<MenuListAdminScreen> {
  List<MenuModel> menus = [];
  bool isLoading = true;
  String search = '';
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadMenus();
  }

  Future<void> loadMenus() async {
    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final result = await MenuService.getMenus(token);

    if (!mounted) return;

    setState(() {
      isLoading = false;

      if (result.success) {
        menus = List<MenuModel>.from(result.data);
      } else {
        errorMessage = result.message;
      }
    });
  }

  List<MenuModel> get filteredMenus {
    return menus.where((menu) {
      return menu.name.toLowerCase().contains(search.toLowerCase());
    }).toList();
  }

  Future<void> openForm({MenuModel? menu}) async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MenuFormScreen(menu: menu),
      ),
    );

    if (changed == true) {
      loadMenus();
    }
  }

  Future<void> deleteMenu(MenuModel menu) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Menu'),
        content: Text('Yakin ingin menghapus ${menu.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final token = context.read<AuthProvider>().token;
    if (token == null) return;

    final result = await MenuService.deleteMenu(
      token,
      menu.id,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );

    if (result.success) {
      loadMenus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F3),
      appBar: AppBar(
        title: const Text(
          'Kelola Menu',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.deepOrange,
        foregroundColor: Colors.white,
        onPressed: () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Menu'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) {
                setState(() => search = value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama menu...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Colors.deepOrange,
                    ),
                  )
                : errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(errorMessage!),
                            TextButton(
                              onPressed: loadMenus,
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    : filteredMenus.isEmpty
                        ? const Center(
                            child: Text('Menu belum tersedia'),
                          )
                        : RefreshIndicator(
                            onRefresh: loadMenus,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16, 0, 16, 90,
                              ),
                              itemCount: filteredMenus.length,
                              itemBuilder: (context, index) {
                                final menu = filteredMenus[index];

                                return Card(
                                  color: Colors.white,
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: menu.image != null &&
                                                  menu.image!.isNotEmpty
                                              ? Image.network(
                                                  menu.image!,
                                                  width: 75,
                                                  height: 75,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (_, __, ___) =>
                                                          _imagePlaceholder(),
                                                )
                                              : _imagePlaceholder(),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                menu.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                menu.priceText,
                                                style: const TextStyle(
                                                  color: Colors.deepOrange,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                menu.isAvailable
                                                    ? 'Tersedia'
                                                    : 'Tidak tersedia',
                                                style: TextStyle(
                                                  color: menu.isAvailable
                                                      ? Colors.green
                                                      : Colors.red,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              openForm(menu: menu);
                                            } else if (value == 'delete') {
                                              deleteMenu(menu);
                                            }
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Text('Edit'),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Text('Hapus'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 75,
      height: 75,
      color: Colors.orange.shade50,
      child: const Icon(
        Icons.restaurant,
        color: Colors.deepOrange,
        size: 35,
      ),
    );
  }
}
