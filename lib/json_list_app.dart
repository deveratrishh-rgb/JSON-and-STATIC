import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const JsonListApp());
}

// Root widget of the app.
// StatelessWidget is used here because the app config never changes.
class JsonListApp extends StatelessWidget {
  const JsonListApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: JsonMessageScreen(),
    );
  }
}

// A model class that represents a single message.
// This gives us a structured way to work with JSON data
// instead of using raw maps throughout the code.
class Message {
  final String sender;
  final String preview;
  final String time;
  final String avatar;
  final bool unread;

  // Constructor that requires all fields
  const Message({
    required this.sender,
    required this.preview,
    required this.time,
    required this.avatar,
    required this.unread,
  });

  // Factory constructor that creates a Message from a JSON map.
  // This is called once for each item when we parse the JSON file.
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      sender:  json['sender']  as String,
      preview: json['preview'] as String,
      time:    json['time']    as String,
      avatar:  json['avatar']  as String,
      unread:  json['unread']  as bool,
    );
  }
}

// The main screen widget.
// StatefulWidget is needed because we load data asynchronously
// and the UI needs to rebuild once the data is ready.
class JsonMessageScreen extends StatefulWidget {
  const JsonMessageScreen({super.key});

  @override
  State<JsonMessageScreen> createState() => _JsonMessageScreenState();
}

class _JsonMessageScreenState extends State<JsonMessageScreen> {
  // Holds the list of messages once they are loaded from JSON.
  // Starts as empty and gets filled after the asset is read.
  List<Message> _messages = [];

  // Tracks whether the data is still loading.
  // Used to show a loading spinner while waiting.
  bool _isLoading = true;

  // Tracks what the user types in the search bar.
  String _searchQuery = '';

  // initState runs once when the widget is first created.
  // We use it to trigger the JSON loading process.
  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  // Reads the JSON file from the assets folder,
  // parses it into a list of Message objects,
  // and updates the state so the UI rebuilds.
  Future<void> _loadMessages() async {
    // rootBundle gives us access to files declared in pubspec.yaml assets
    final String jsonString =
        await rootBundle.loadString('assets/messages.json');

    // jsonDecode converts the raw JSON string into a Dart List
    final List<dynamic> jsonData = jsonDecode(jsonString);

    // Map each JSON item to a Message object using the factory constructor
    final List<Message> loaded =
        jsonData.map((item) => Message.fromJson(item)).toList();

    // Update the state to trigger a UI rebuild with the loaded data
    setState(() {
      _messages = loaded;
      _isLoading = false;
    });
  }

  // Called when the user taps a message tile.
  // Shows a SnackBar at the bottom with the sender name.
  void _onMessageTapped(String sender) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opened message from $sender'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF3A3A3C),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Filter the messages list based on the current search query.
    // If the query is empty, all messages are shown.
    final filtered = _messages.where((m) {
      final query = _searchQuery.toLowerCase();
      return m.sender.toLowerCase().contains(query) ||
          m.preview.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF000000),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Top bar: Edit button on the left, compose icon on the right
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {},
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        color: Color(0xFF0A84FF),
                        fontSize: 17,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {},
                    child: const Icon(
                      Icons.edit_square,
                      color: Color(0xFF0A84FF),
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),

            // Large bold title matching iPhone Messages style
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Messages',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            // Search bar that filters messages as the user types
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  onChanged: (value) =>
                      setState(() => _searchQuery = value),
                  style:
                      const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    hintStyle: TextStyle(color: Color(0xFF8E8E93)),
                    prefixIcon: Icon(
                      Icons.search,
                      color: Color(0xFF8E8E93),
                      size: 20,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ),

            // Main content area: show spinner while loading,
            // then show the list once data is ready.
            Expanded(
              child: _isLoading
                  // Show a loading spinner while the JSON is being read
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF0A84FF),
                      ),
                    )
                  // Show the filtered list of messages
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final message = filtered[index];

                        // Build a tile for each message using
                        // the reusable widget below
                        return _MessageTile(
                          sender: message.sender,
                          preview: message.preview,
                          time: message.time,
                          avatarLetter: message.avatar,
                          isUnread: message.unread,
                          onTap: () => _onMessageTapped(message.sender),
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
// Styled to match the iPhone Messages dark mode list item.
class _MessageTile extends StatelessWidget {
  final String sender;
  final String preview;
  final String time;
  final String avatarLetter;
  final bool isUnread;
  final VoidCallback onTap;

  const _MessageTile({
    required this.sender,
    required this.preview,
    required this.time,
    required this.avatarLetter,
    required this.isUnread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // InkWell adds the tap ripple effect on the row
        InkWell(
          onTap: onTap,
          splashColor: const Color(0xFF2C2C2E),
          highlightColor: const Color(0xFF2C2C2E),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // Blue unread dot shown only for unread messages
                SizedBox(
                  width: 10,
                  child: isUnread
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

                // Circular avatar showing the sender's initial letter
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF48484A),
                  child: Text(
                    avatarLetter,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Right side: sender name, timestamp, and preview text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row with sender name and time
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            sender,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              // Unread messages use bold text
                              fontWeight: isUnread
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                time,
                                style: const TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(width: 4),
                              // Chevron arrow on the right like native iOS
                              const Icon(
                                Icons.chevron_right,
                                color: Color(0xFF48484A),
                                size: 18,
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 2),

                      // Preview text limited to 2 lines with ellipsis
                      Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isUnread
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

        // Thin divider line between each message row
        const Divider(
          height: 1,
          indent: 72,
          color: Color(0xFF2C2C2E),
        ),
      ],
    );
  }
}