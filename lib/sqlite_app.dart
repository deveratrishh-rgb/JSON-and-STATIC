import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const SqliteApp());
}

// Root widget of the app.
class SqliteApp extends StatelessWidget {
  const SqliteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SqliteMessageScreen(),
    );
  }
}

// Model class representing a single message.
// Used both for JSON parsing and for SQLite rows.
class Message {
  final int? id; // nullable because SQLite auto-generates this on insert
  final String sender;
  final String preview;
  final String time;
  final String avatar;
  final bool unread;

  const Message({
    this.id,
    required this.sender,
    required this.preview,
    required this.time,
    required this.avatar,
    required this.unread,
  });

  // Converts a Message object into a Map so it can be inserted into SQLite.
  // SQLite doesn't support bool directly, so unread is stored as 0 or 1.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender': sender,
      'preview': preview,
      'time': time,
      'avatar': avatar,
      'unread': unread ? 1 : 0,
    };
  }

  // Creates a Message object from a SQLite row (Map).
  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: map['id'] as int,
      sender: map['sender'] as String,
      preview: map['preview'] as String,
      time: map['time'] as String,
      avatar: map['avatar'] as String,
      unread: (map['unread'] as int) == 1,
    );
  }

  // Creates a Message object from a JSON map (used when importing messages.json).
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      sender: json['sender'] as String,
      preview: json['preview'] as String,
      time: json['time'] as String,
      avatar: json['avatar'] as String,
      unread: json['unread'] as bool,
    );
  }
}

// Handles all database operations.
// Using a single class keeps SQL logic separate from the UI code.
class DatabaseHelper {
  // Singleton pattern: only one instance of the database exists at a time.
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // Returns the existing database, or creates it if it doesn't exist yet.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('messages.db');
    return _database!;
  }

  // Opens (or creates) the SQLite database file on disk.
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final dbFilePath = p.join(dbPath, fileName);

    return await openDatabase(
      dbFilePath,
      version: 1,
      onCreate: _createDB,
    );
  }

  // Runs once when the database is first created.
  // Defines the table structure (CREATE operation for the schema itself).
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sender TEXT NOT NULL,
        preview TEXT NOT NULL,
        time TEXT NOT NULL,
        avatar TEXT NOT NULL,
        unread INTEGER NOT NULL
      )
    ''');
  }

  // CREATE: inserts a new message into the database.
  Future<int> insertMessage(Message message) async {
    final db = await instance.database;
    return await db.insert('messages', message.toMap());
  }

  // READ: retrieves all messages from the database, newest first.
  Future<List<Message>> getAllMessages() async {
    final db = await instance.database;
    final result = await db.query('messages', orderBy: 'id DESC');
    return result.map((map) => Message.fromMap(map)).toList();
  }

  // UPDATE: marks a message as read by setting unread = 0.
  Future<int> markAsRead(int id) async {
    final db = await instance.database;
    return await db.update(
      'messages',
      {'unread': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // DELETE: removes a message from the database by its id.
  Future<int> deleteMessage(int id) async {
    final db = await instance.database;
    return await db.delete(
      'messages',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Checks if the messages table is empty.
  // Used to decide whether we need to import from JSON on first launch.
  Future<bool> isEmpty() async {
    final db = await instance.database;
    final result = await db.query('messages', limit: 1);
    return result.isEmpty;
  }

  // Imports all messages from the JSON asset file into SQLite.
  // This only needs to run once, when the database is empty.
  Future<void> importFromJson() async {
    final String jsonString =
        await rootBundle.loadString('assets/messages.json');
    final List<dynamic> jsonData = jsonDecode(jsonString);

    final db = await instance.database;

    // Use a batch so all inserts happen together, which is much faster
    // than inserting one row at a time.
    final batch = db.batch();
    for (final item in jsonData) {
      final message = Message.fromJson(item);
      batch.insert('messages', message.toMap());
    }
    await batch.commit(noResult: true);
  }
}

// Main screen widget.
// StatefulWidget is required because the message list changes over time
// as the user marks items read or deletes them.
class SqliteMessageScreen extends StatefulWidget {
  const SqliteMessageScreen({super.key});

  @override
  State<SqliteMessageScreen> createState() => _SqliteMessageScreenState();
}

class _SqliteMessageScreenState extends State<SqliteMessageScreen> {
  // Holds the current list of messages loaded from SQLite.
  List<Message> _messages = [];

  // Tracks whether data is still loading.
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _setupDatabase();
  }

  // Checks if the database is empty. If so, imports from JSON first.
  // Then loads all messages into the UI.
  Future<void> _setupDatabase() async {
    final db = DatabaseHelper.instance;

    final empty = await db.isEmpty();
    if (empty) {
      // First launch: populate SQLite from the JSON file
      await db.importFromJson();
    }

    await _refreshMessages();
  }

  // Re-reads all messages from SQLite and updates the UI.
  // Called after every insert, update, or delete.
  Future<void> _refreshMessages() async {
    final messages = await DatabaseHelper.instance.getAllMessages();
    setState(() {
      _messages = messages;
      _isLoading = false;
    });
  }

  // Called when a message tile is tapped.
  // Marks the message as read (UPDATE) and shows a SnackBar.
  Future<void> _onMessageTapped(Message message) async {
    if (message.unread) {
      await DatabaseHelper.instance.markAsRead(message.id!);
      await _refreshMessages();
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opened message from ${message.sender}'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF3A3A3C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // Called when a message is swiped to delete.
  Future<void> _deleteMessage(Message message) async {
    await DatabaseHelper.instance.deleteMessage(message.id!);
    await _refreshMessages();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted message from ${message.sender}'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF3A3A3C),
      ),
    );
  }

  // Adds a new demo message to the database (CREATE operation triggered by UI).
  Future<void> _addNewMessage() async {
    final newMessage = Message(
      sender: 'New Contact',
      preview: 'This is a newly added message via CRUD insert.',
      time: 'Now',
      avatar: 'N',
      unread: true,
    );

    await DatabaseHelper.instance.insertMessage(newMessage);
    await _refreshMessages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Top bar: title and add button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Edit',
                    style: TextStyle(color: Color(0xFF0A84FF), fontSize: 17),
                  ),
                  // Tapping this inserts a new row into SQLite
                  GestureDetector(
                    onTap: _addNewMessage,
                    child: const Icon(
                      Icons.add_circle_outline,
                      color: Color(0xFF0A84FF),
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Messages (SQLite)',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Main content: spinner while loading, list once ready
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF0A84FF),
                      ),
                    )
                  : _messages.isEmpty
                      ? const Center(
                          child: Text(
                            'No messages',
                            style: TextStyle(color: Colors.white38),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];

                            // Dismissible allows swipe-to-delete,
                            // which triggers the DELETE operation.
                            return Dismissible(
                              key: Key(message.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              onDismissed: (_) => _deleteMessage(message),
                              child: _MessageTile(
                                message: message,
                                onTap: () => _onMessageTapped(message),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable widget for a single message row.
class _MessageTile extends StatelessWidget {
  final Message message;
  final VoidCallback onTap;

  const _MessageTile({
    required this.message,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          splashColor: const Color(0xFF2C2C2E),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // Unread indicator dot
                SizedBox(
                  width: 10,
                  child: message.unread
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0A84FF),
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),

                const SizedBox(width: 6),

                // Avatar circle
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF48484A),
                  child: Text(
                    message.avatar,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Text content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            message.sender,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: message.unread
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          Text(
                            message.time,
                            style: const TextStyle(
                              color: Color(0xFF8E8E93),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: message.unread
                              ? const Color(0xFFEBEBF5)
                              : const Color(0xFF8E8E93),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1, indent: 72, color: Color(0xFF2C2C2E)),
      ],
    );
  }
}
