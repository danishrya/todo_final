import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:camera/camera.dart';
import 'package:flutter_todo_firebase/screen/camera.dart';

class HomeScreen extends StatefulWidget {
  final CameraDescription camera;
  const HomeScreen({super.key, required this.camera});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final user = FirebaseAuth.instance.currentUser;
  final TextEditingController todoController = TextEditingController();
  final TextEditingController editController = TextEditingController();
  String message = '';
  String search = '';

  Future<void> addTodo() async {
    if (todoController.text.trim().isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('todo').add({
        'title': todoController.text.trim(),
        'time': FieldValue.serverTimestamp(),
        'check': false,
      });

      setState(() {
        message = 'Berhasil menambahkan data ${todoController.text}';
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      todoController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> editTodo(String id) async {
    if (editController.text.trim().isEmpty) return;

    try {
      await FirebaseFirestore.instance.collection('todo').doc(id).update({
        'title': editController.text.trim(),
      });
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Todo berhasil diubah')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TODO App'),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt),
            tooltip: 'Buka Kamera',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CameraScreen(camera: widget.camera),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            tooltip: 'Logout',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('Logout'),
                    content: const Text('Anda yakin ingin keluar?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                      TextButton(
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          if (context.mounted) Navigator.pop(context);
                        },
                        child: const Text('Ya'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),

      body: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                hintText: 'Cari todo...',
                labelText: 'Search',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  search = value.toLowerCase();
                });
              },
            ),
            const SizedBox(height: 20),
            Text(
              'Selamat Datang ${user?.displayName ?? user?.email ?? "User"} 👋',
              style: const TextStyle(
                fontSize: 18,
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('todo')
                    .orderBy('time', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('Belum ada todo'));
                  }

                  final data = snapshot.data!.docs;
                  final filteredData = data.where((doc) {
                    final keyword = doc['title'].toString().toLowerCase();
                    return keyword.contains(search);
                  }).toList();

                  if (filteredData.isEmpty) {
                    return Center(child: Text('Todo "$search" tidak ditemukan'));
                  }

                  return ListView.builder(
                    itemCount: filteredData.length,
                    itemBuilder: (context, index) {
                      final todo = filteredData[index];
                      return Card(
                        child: ListTile(
                          leading: Checkbox(
                            value: todo['check'],
                            onChanged: (value) async {
                              await FirebaseFirestore.instance
                                  .collection('todo')
                                  .doc(todo.id)
                                  .update({'check': value});
                            },
                          ),
                          title: Text(
                            todo['title'],
                            style: TextStyle(
                              decoration: todo['check']
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () {
                                  editController.text = todo['title'];
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return AlertDialog(
                                        title: const Text('Edit Todo'),
                                        content: TextField(
                                          controller: editController,
                                          decoration: const InputDecoration(
                                            labelText: 'Edit judul',
                                            border: OutlineInputBorder(),
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Batal'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () {
                                              editTodo(todo.id);
                                            },
                                            child: const Text('Simpan'),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                              IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return AlertDialog(
                                        title: const Text('Hapus Todo'),
                                        content: const Text(
                                            'Anda yakin ingin menghapus todo ini?'),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context),
                                            child: const Text('Batal'),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              await FirebaseFirestore.instance
                                                  .collection('todo')
                                                  .doc(todo.id)
                                                  .delete();
                                              if (context.mounted) {
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(const SnackBar(
                                                        content: Text(
                                                            'Berhasil menghapus todo')));
                                              }
                                            },
                                            child: const Text('Hapus'),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(10),
        child: TextField(
          controller: todoController,
          decoration: InputDecoration(
            hintText: 'Tambah todo baru...',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.send),
              onPressed: addTodo,
            ),
          ),
          onSubmitted: (_) => addTodo(),
        ),
      ),
    );
  }
}
