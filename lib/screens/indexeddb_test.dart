import 'package:flutter/material.dart';
import 'package:sentensense/services/database_service.dart';

class IndexedDBTestPage extends StatelessWidget {
  const IndexedDBTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('IndexedDB Debug')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: () async {
          final dbService = DatabaseService();
          await dbService.init();
          return dbService.db.query('users');
        }(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('DB Error: ${snapshot.error}'));
          }

          return FutureBuilder<List<Map<String, Object?>>>(
            future: Future.value(snapshot.data),
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snap.hasError) {
                return Center(child: Text('Query Error: ${snap.error}'));
              }

              if (!snap.hasData || snap.data!.isEmpty) {
                return const Center(child: Text('No users found'));
              }

              final rows = snap.data!;
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final u = rows[i];
                  return ListTile(
                    title: Text(u['username'].toString()),
                    subtitle: Text(u['email'].toString()),
                    trailing: Text(u['id'].toString()),
                    onTap: () {
                      // 点击显示更多用户信息
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('User Details'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ID: ${u['id']}'),
                              Text('Username: ${u['username']}'),
                              Text('Email: ${u['email']}'),
                              Text('Nickname: ${u['nickname'] ?? 'Not set'}'),
                              Text('Avatar Color: ${u['avatar_color']}'),
                              Text(
                                  'Created At: ${DateTime.fromMillisecondsSinceEpoch(u['created_at'] as int)}'),
                              Text(
                                  'Updated At: ${DateTime.fromMillisecondsSinceEpoch(u['updated_at'] as int)}'),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
