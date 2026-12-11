
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BookGhorApp());
}

class BookGhorApp extends StatelessWidget {
  const BookGhorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OnlineBookGhorMorelganj',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> orders = [];
  bool loading = true;
  String whatsapp = '8801995936061';

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final p = await SharedPreferences.getInstance();
    books = (p.getStringList('books') ?? []).map((e) {
      final a = e.split('|');
      return {'name': a[0], 'price': a[1]};
    }).toList();

    orders = (p.getStringList('orders') ?? []).map((e) {
      final a = e.split('|');
      return {'name': a[0], 'phone': a[1], 'book': a[2]};
    }).toList();

    whatsapp = p.getString('whatsapp') ?? whatsapp;

    if (books.isEmpty) {
      books = [
        {'name': 'SSC টেস্ট পেপার', 'price': '350'},
        {'name': 'HSC সহায়ক বই', 'price': '450'},
        {'name': 'গল্প ও উপন্যাস', 'price': '250'},
      ];
    }

    setState(() => loading = false);
  }

  Future<void> saveBooks() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('books',
      books.map((b) => '${b['name']}|${b['price']}').toList());
  }

  Future<void> saveOrders() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('orders',
      orders.map((o) => '${o['name']}|${o['phone']}|${o['book']}').toList());
  }

  Future<void> orderBook(Map<String, dynamic> book) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('বই অর্ডার করুন'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              Text('বই: ${book['name']}'),
              Text('দাম: ${book['price']} টাকা'),
              TextField(controller: name,
                decoration: const InputDecoration(labelText: 'আপনার নাম')),
              TextField(controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'মোবাইল নম্বর')),
              TextField(controller: address,
                decoration: const InputDecoration(labelText: 'ঠিকানা')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.isEmpty ||
                  phone.text.isEmpty || address.text.isEmpty) return;

              orders.add({
                'name': name.text,
                'phone': phone.text,
                'book': book['name'],
              });
              await saveOrders();

              final message = Uri.encodeComponent(
                'নতুন অর্ডার\nবই: ${book['name']}\n'
                'ক্রেতা: ${name.text}\nমোবাইল: ${phone.text}\n'
                'ঠিকানা: ${address.text}\nদাম: ${book['price']} টাকা');

              final uri = Uri.parse('https://wa.me/$whatsapp?text=$message');
              await launchUrl(uri, mode: LaunchMode.externalApplication);

              if (mounted) Navigator.pop(dialogContext);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('অর্ডার সংরক্ষণ হয়েছে')),
                );
              }
            },
            child: const Text('অর্ডার নিশ্চিত'),
          ),
        ],
      ),
    );
  }

  Future<void> adminLogin() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('adminPassword');
    final password = TextEditingController();
    final confirm = TextEditingController();

    final firstTime = saved == null;

    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(firstTime ? 'অ্যাডমিন পাসওয়ার্ড তৈরি করুন' : 'Admin Login'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'পাসওয়ার্ড'),
            ),
            if (firstTime)
              TextField(
                controller: confirm,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'পুনরায় পাসওয়ার্ড'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () async {
              if (firstTime) {
                if (password.text.length < 6 ||
                    password.text != confirm.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('পাসওয়ার্ড মিলছে না বা ৬ অক্ষরের কম')),
                  );
                  return;
                }
                await p.setString('adminPassword', password.text);
              } else if (password.text != saved) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ভুল পাসওয়ার্ড')),
                );
                return;
              }

              if (mounted) Navigator.pop(d);
              if (mounted) {
                Navigator.push(context, MaterialPageRoute(
                  builder: (_) => AdminPage(
                    books: books,
                    orders: orders,
                    onSave: saveBooks,
                    onUpdate: () => setState(() {}),
                    onWhatsApp: (v) async {
                      whatsapp = v;
                      await p.setString('whatsapp', v);
                    },
                  ),
                ));
              }
            },
            child: Text(firstTime ? 'পাসওয়ার্ড তৈরি' : 'লগইন'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('অনলাইন বইঘর মোড়েলগঞ্জ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings),
            onPressed: adminLogin,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  color: Colors.blue.shade100,
                  child: const Column(
                    children: [
                      Text('OnlineBookGhorMorelganj',
                        style: TextStyle(fontSize: 21,
                          fontWeight: FontWeight.bold)),
                      Text('সকল ধরনের বই পাওয়া যায়'),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: books.length,
                    itemBuilder: (context, i) {
                      final b = books[i];
                      return Card(
                        margin: const EdgeInsets.all(10),
                        child: ListTile(
                          leading: const Icon(Icons.menu_book,
                            size: 38, color: Colors.blue),
                          title: Text(b['name']),
                          subtitle: Text('${b['price']} টাকা'),
                          trailing: FilledButton(
                            onPressed: () => orderBook(b),
                            child: const Text('অর্ডার'),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class AdminPage extends StatefulWidget {
  final List<Map<String, dynamic>> books;
  final List<Map<String, dynamic>> orders;
  final Future<void> Function() onSave;
  final VoidCallback onUpdate;
  final Future<void> Function(String) onWhatsApp;

  const AdminPage({
    super.key,
    required this.books,
    required this.orders,
    required this.onSave,
    required this.onUpdate,
    required this.onWhatsApp,
  });

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final name = TextEditingController();
  final price = TextEditingController();
  final number = TextEditingController(text: '8801995936061');

  Future<void> addBook() async {
    if (name.text.isEmpty || price.text.isEmpty) return;
    widget.books.add({'name': name.text, 'price': price.text});
    await widget.onSave();
    widget.onUpdate();
    name.clear();
    price.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Dashboard')),
      body: ListView(
        padding: const EdgeInsets.all(15),
        children: [
          Text('মোট বই: ${widget.books.length}',
            style: const TextStyle(fontSize: 20)),
          Text('মোট অর্ডার: ${widget.orders.length}',
            style: const TextStyle(fontSize: 20)),
          const Divider(),
          const Text('নতুন বই যোগ করুন',
            style: TextStyle(fontWeight: FontWeight.bold)),
          TextField(controller: name,
            decoration: const InputDecoration(labelText: 'বইয়ের নাম')),
          TextField(controller: price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'বইয়ের দাম')),
          const SizedBox(height: 10),
          FilledButton(onPressed: addBook,
            child: const Text('বই যোগ করুন')),
          const Divider(),
          const Text('বইয়ের তালিকা'),
          ...widget.books.asMap().entries.map((entry) {
            final i = entry.key;
            final b = entry.value;
            return ListTile(
              title: Text(b['name']),
              subtitle: Text('${b['price']} টাকা'),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  widget.books.removeAt(i);
                  await widget.onSave();
                  setState(() {});
                  widget.onUpdate();
                },
              ),
            );
          }),
          const Divider(),
          const Text('ক্রেতার অর্ডার'),
          ...widget.orders.map((o) => ListTile(
            title: Text(o['book']),
            subtitle: Text('${o['name']} - ${o['phone']}'),
          )),
          const Divider(),
          const Text('WhatsApp নম্বর'),
          TextField(controller: number,
            keyboardType: TextInputType.phone),
          FilledButton(
            onPressed: () async {
              await widget.onWhatsApp(number.text);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('নম্বর সংরক্ষিত হয়েছে')),
                );
              }
            },
            child: const Text('নম্বর সংরক্ষণ'),
          ),
        ],
      ),
    );
  }
}
