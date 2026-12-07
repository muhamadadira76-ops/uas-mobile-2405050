import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const KatalogApp());

class Product {
  Product({
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    required this.emoji,
  });
  String name, category, description, emoji;
  int price;
  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'price': price,
    'description': description,
    'emoji': emoji,
  };
  factory Product.fromJson(Map<String, dynamic> json) => Product(
    name: json['name'] ?? '',
    category: json['category'] ?? '',
    price: json['price'] ?? 0,
    description: json['description'] ?? '',
    emoji: json['emoji'] ?? '🛍️',
  );
}

class KatalogApp extends StatefulWidget {
  const KatalogApp({super.key});
  @override
  State<KatalogApp> createState() => _KatalogAppState();
}

class _KatalogAppState extends State<KatalogApp> {
  final navigatorKey = GlobalKey<NavigatorState>();
  final homeKey = GlobalKey<_HomePageState>();
  final List<Product> products = [];
  bool loggedIn = false;
  String userName = 'Rokan';
  int tab = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('products');
    if (raw != null) {
      products.addAll(
        (jsonDecode(raw) as List).map((e) => Product.fromJson(e)),
      );
    }
    if (raw == null) {
      products.addAll([
        Product(
          name: 'Kopi Susu Aren',
          category: 'Minuman',
          price: 18000,
          description: 'Kopi pilihan dengan susu segar dan manis alami gula aren. Dibuat fresh setiap hari.',
          emoji: '☕',
        ),
        Product(
          name: 'Keripik Pisang',
          category: 'Camilan',
          price: 15000,
          description: 'Keripik pisang renyah dengan rasa manis gurih, cocok untuk teman santai.',
          emoji: '🍌',
        ),
        Product(
          name: 'Roti Bakar Cokelat',
          category: 'Makanan',
          price: 22000,
          description:
              'Roti lembut panggang dengan cokelat premium dan taburan keju.',
          emoji: '🍞',
        ),
        Product(
          name: 'Es Teh Melati',
          category: 'Minuman',
          price: 8000,
          description: 'Teh melati harum yang menyegarkan, disajikan dingin.',
          emoji: '🧋',
        ),
      ]);
      await _save();
    }
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
      'products',
      jsonEncode(products.map((e) => e.toJson()).toList()),
    );
  }

  void _edit([Product? item, bool fromDetail = false]) async {
    final result = await navigatorKey.currentState!.push<Product>(
      MaterialPageRoute(builder: (_) => ProductForm(product: item)),
    );
    if (result == null) return;
    setState(() {
      if (item == null) {
        products.insert(0, result);
      } else {
        final i = products.indexOf(item);
        products[i] = result;
      }
    });
    homeKey.currentState?.resetFilters();
    await _save();
    if (fromDetail) {
      navigatorKey.currentState!.pop();
      _detail(result);
    }
    ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
      SnackBar(
        content: Text(
          item == null
              ? 'Produk berhasil ditambahkan'
              : 'Produk berhasil diperbarui',
        ),
      ),
    );
  }

  void _delete(Product p) {
    setState(() => products.remove(p));
    _save();
    ScaffoldMessenger.of(navigatorKey.currentContext!)
        .showSnackBar(const SnackBar(content: Text('Produk berhasil dihapus')));
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    title: 'Rasa Lokal',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff1f684b),
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xfff7f8f4),
      useMaterial3: true,
      fontFamily: 'Roboto',
    ),
    home: loggedIn
        ? _main()
        : LoginPage(
            onLogin: (name) => setState(() {
              userName = name;
              loggedIn = true;
            }),
          ),
  );
  Widget _main() => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: tab,
        children: [
          HomePage(
            key: homeKey,
            products: products,
            onAdd: () => _edit(),
            onOpen: _detail,
            onDelete: _confirmDelete,
            onEdit: _edit,
          ),
          ProfilePage(
            name: userName,
            count: products.length,
            onLogout: () => setState(() {
              loggedIn = false;
              tab = 0;
            }),
          ),
        ],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (v) => setState(() => tab = v),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.storefront_outlined),
          selectedIcon: Icon(Icons.storefront),
          label: 'Beranda',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profil',
        ),
      ],
    ),
  );
  void _detail(Product p) => navigatorKey.currentState!.push(
    MaterialPageRoute(
      builder: (_) => DetailPage(
        product: p,
        onEdit: () => _edit(p, true),
        onDelete: () => _confirmDelete(p, fromDetail: true),
      ),
    ),
  );
  Future<void> _confirmDelete(Product p, {bool fromDetail = false}) async {
    final yes = await showDialog<bool>(
      context: navigatorKey.currentContext!,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('${p.name} akan dihapus dari katalog.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes == true) {
      if (fromDetail) navigatorKey.currentState!.pop();
      _delete(p);
    }
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onLogin});
  final ValueChanged<String> onLogin;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final pass = TextEditingController();
  bool obscure = true;
  bool registering = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!form.currentState!.validate() || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    final prefs = await SharedPreferences.getInstance();
    final typedEmail = email.text.trim().toLowerCase();
    String signedInName;

    if (registering) {
      await prefs.setString('account_name', name.text.trim());
      await prefs.setString('account_email', typedEmail);
      await prefs.setString('account_password', pass.text);
      signedInName = name.text.trim();
    } else {
      final savedEmail =
          prefs.getString('account_email') ?? 'demo@rasalokal.id';
      final savedPassword = prefs.getString('account_password') ?? '123456';
      final isDemoAccount =
          typedEmail == 'demo@rasalokal.id' && pass.text == '123456';
      if (!isDemoAccount &&
          (typedEmail != savedEmail || pass.text != savedPassword)) {
        setState(() {
          busy = false;
          error = 'Email atau kata sandi tidak cocok.';
        });
        return;
      }
      signedInName = isDemoAccount
          ? 'Rokan'
          : prefs.getString('account_name') ?? 'Pengguna';
    }

    if (!mounted) return;
    setState(() => busy = false);
    widget.onLogin(signedInName);
  }

  void _useDemoAccount() {
    setState(() {
      registering = false;
      error = null;
      email.text = 'demo@rasalokal.id';
      pass.text = '123456';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(26),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: _BrandMark()),
                const SizedBox(height: 36),
                Text(
                  registering ? 'Buat akun baru' : 'Selamat datang 👋',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  registering
                      ? 'Daftar agar bisa mengelola katalog produkmu.'
                      : 'Masuk untuk menjelajahi produk lokal favoritmu.',
                ),
                const SizedBox(height: 30),
                if (registering) ...[
                  _input(
                    name,
                    'Nama lengkap',
                    Icons.person_outline,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama lengkap wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),
                ],
                _input(
                  email,
                  'Email',
                  Icons.mail_outline,
                  type: TextInputType.emailAddress,
                  validator: (v) =>
                      v == null ||
                          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(v.trim())
                      ? 'Masukkan alamat email yang valid'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: pass,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Kata sandi',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscure
                          ? 'Tampilkan kata sandi'
                          : 'Sembunyikan kata sandi',
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => obscure = !obscure),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  validator: (v) =>
                      v == null || (registering && v.length < 6) || v.isEmpty
                      ? (registering
                            ? 'Kata sandi minimal 6 karakter'
                            : 'Kata sandi wajib diisi')
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (registering) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Gunakan kata sandi minimal 6 karakter.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: const TextStyle(color: Color(0xffa63f35)),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: busy ? null : _submit,
                    child: busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            registering ? 'Daftar' : 'Masuk',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() {
                            registering = !registering;
                            error = null;
                          }),
                    child: Text(
                      registering
                          ? 'Sudah punya akun? Masuk'
                          : 'Belum punya akun? Daftar sekarang',
                    ),
                  ),
                ),
                if (!registering) ...[
                  const Divider(height: 24),
                  Center(
                    child: TextButton.icon(
                      onPressed: _useDemoAccount,
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('Isi akun demo'),
                    ),
                  ),
                  const Center(
                    child: Text(
                      'Demo: demo@rasalokal.id / 123456',
                      style: TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _input(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? type,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    keyboardType: type,
    textInputAction: TextInputAction.next,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
    validator: validator,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.products,
    required this.onAdd,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });
  final List<Product> products;
  final VoidCallback onAdd;
  final ValueChanged<Product> onOpen;
  final ValueChanged<Product> onEdit, onDelete;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String category = 'Semua';
  String search = '';
  final searchController = TextEditingController();
  final cats = ['Semua', 'Makanan', 'Minuman', 'Camilan'];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void resetFilters() {
    setState(() {
      category = 'Semua';
      search = '';
      searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.products
        .where(
          (p) =>
              (category == 'Semua' || p.category == category) &&
              (p.name.toLowerCase().contains(search.toLowerCase()) ||
                  p.category.toLowerCase().contains(search.toLowerCase()) ||
                  p.description.toLowerCase().contains(search.toLowerCase())),
        )
        .toList();
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _BrandMark(size: 43),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RASA LOKAL',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          'Katalog UMKM pilihan',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                      ],
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: widget.onAdd,
                      icon: const Icon(
                        Icons.add_circle,
                        color: Color(0xff1f684b),
                        size: 32,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xff1f684b),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dari usaha lokal,\nuntuk rasa istimewa.',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 23,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Temukan favoritmu hari ini ✨',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Text('🥗 🥐 ☕', style: TextStyle(fontSize: 35)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: searchController,
                  onChanged: (v) => setState(() => search = v),
                  decoration: InputDecoration(
                    hintText: 'Cari produk...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () => setState(() {
                              search = '';
                              searchController.clear();
                            }),
                            icon: const Icon(Icons.close),
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Kategori',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: cats
                        .map(
                          (c) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(c),
                              selected: category == c,
                              onSelected: (_) => setState(() => category = c),
                              selectedColor: const Color(0xffdcebe1),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    const Text(
                      'Produk pilihan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${shown.length} produk',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          const SliverFillRemaining(
            child: Center(child: Text('Produk belum ditemukan')),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _ProductCard(
                  product: shown[i],
                  onTap: () => widget.onOpen(shown[i]),
                  onEdit: () => widget.onEdit(shown[i]),
                  onDelete: () => widget.onDelete(shown[i]),
                ),
                childCount: shown.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: .70,
              ),
            ),
          ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });
  final Product product;
  final VoidCallback onTap, onEdit, onDelete;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xffeef4ed),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      product.emoji,
                      style: const TextStyle(fontSize: 62),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_horiz),
                    onSelected: (v) => v == 'edit' ? onEdit() : onDelete(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Ubah')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          Text(
            product.category,
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),
          const SizedBox(height: 7),
          Text(
            'Rp ${_rupiah(product.price)}',
            style: const TextStyle(
              color: Color(0xff1f684b),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

class DetailPage extends StatelessWidget {
  const DetailPage({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });
  final Product product;
  final VoidCallback onEdit, onDelete;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail produk')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          height: 270,
          decoration: BoxDecoration(
            color: const Color(0xffe8f0e8),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Center(
            child: Text(product.emoji, style: const TextStyle(fontSize: 110)),
          ),
        ),
        const SizedBox(height: 22),
        Chip(
          label: Text(product.category),
          backgroundColor: const Color(0xffe1eee5),
        ),
        Text(
          product.name,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          'Rp ${_rupiah(product.price)}',
          style: const TextStyle(
            color: Color(0xff1f684b),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Tentang produk',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          style: const TextStyle(height: 1.6, color: Colors.black54),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ubah'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xffa63f35),
                ),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, this.product});
  final Product? product;
  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, price, description;
  late String category, emoji;
  final cats = ['Makanan', 'Minuman', 'Camilan'];
  final emojis = ['🍽️', '☕', '🍌', '🍰', '🥤', '🥐'];
  @override
  void initState() {
    super.initState();
    final p = widget.product;
    name = TextEditingController(text: p?.name);
    price = TextEditingController(text: p?.price.toString());
    description = TextEditingController(text: p?.description);
    category = p?.category ?? cats[0];
    emoji = p?.emoji ?? emojis[0];
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.product == null ? 'Tambah produk' : 'Ubah produk'),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: const Color(0xffe8f0e8),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 55)),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Pilih ikon produk'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: emojis
                .map(
                  (e) => ChoiceChip(
                    label: Text(e, style: const TextStyle(fontSize: 22)),
                    selected: emoji == e,
                    onSelected: (_) => setState(() => emoji = e),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Nama produk',
              prefixIcon: Icon(Icons.inventory_2_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Nama produk wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(
              labelText: 'Kategori',
              prefixIcon: Icon(Icons.category_outlined),
              border: OutlineInputBorder(),
            ),
            items: cats
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: (v) => setState(() => category = v!),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Harga (Rp)',
              hintText: 'Contoh: 18000 atau 18.000',
              helperText: 'Boleh gunakan titik pemisah ribuan',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final parsed = _parsePrice(v ?? '');
              return parsed == null || parsed <= 0
                  ? 'Masukkan harga lebih dari 0 (contoh: 18000 atau 18.000)'
                  : null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: description,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Deskripsi',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Deskripsi wajib diisi' : null,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  Product(
                    name: name.text.trim(),
                    category: category,
                    price: _parsePrice(price.text)!,
                    description: description.text.trim(),
                    emoji: emoji,
                  ),
                );
              },
              child: const Text('Simpan produk'),
            ),
          ),
        ],
      ),
    ),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.name,
    required this.count,
    required this.onLogout,
  });
  final String name;
  final int count;
  final VoidCallback onLogout;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const SizedBox(height: 12),
      const Text(
        'Profil',
        style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 24),
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xff1f684b),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: Colors.white,
              child: Text(
                name.isEmpty ? 'R' : name[0].toUpperCase(),
                style: const TextStyle(
                  fontSize: 34,
                  color: Color(0xff1f684b),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              'Pengelola Katalog',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Produk terdaftar',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      const Text(
        'Tentang aplikasi',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
      const SizedBox(height: 10),
      const Card(
        child: ListTile(
          leading: Icon(Icons.storefront, color: Color(0xff1f684b)),
          title: Text('Rasa Lokal'),
          subtitle: Text('Katalog produk UMKM versi 1.0.0'),
        ),
      ),
      const Card(
        child: ListTile(
          leading: Icon(Icons.storage_outlined, color: Color(0xff1f684b)),
          title: Text('Penyimpanan lokal'),
          subtitle: Text('Data produk tersimpan di perangkat'),
        ),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: onLogout,
        icon: const Icon(Icons.logout),
        label: const Text('Keluar'),
      ),
    ],
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 75});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xffe1eee5),
      borderRadius: BorderRadius.circular(size * .3),
    ),
    child: Icon(Icons.eco, color: const Color(0xff1f684b), size: size * .56),
  );
}

int? _parsePrice(String value) {
  var normalized = value.trim().toLowerCase();
  if (normalized.startsWith('rp')) normalized = normalized.substring(2).trim();
  normalized = normalized.replaceAll(RegExp(r'[\s.,]'), '');
  if (!RegExp(r'^\d+$').hasMatch(normalized)) return null;
  return int.tryParse(normalized);
}

String _rupiah(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
