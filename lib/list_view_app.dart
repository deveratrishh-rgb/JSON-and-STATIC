import 'package:flutter/material.dart';

// Root widget of the app.
class ListViewApp extends StatelessWidget {
  const ListViewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MessageListScreen(),
    );
  }
}

// Static message data with realistic fake timestamps.
const List<Map<String, String>> _messages = [
  {
    'sender': 'Dr Jawad Ahmed',
    'preview': 'Please submit your Week 7 lab before Friday.',
    'time': '9:42 AM',
    'avatar': 'J',
    'unread': 'true',
  },
  {
    'sender': 'Tommy Shelby',
    'preview': 'Hey, did you finish the Flutter task yet?',
    'time': '8:55 AM',
    'avatar': 'K',
    'unread': 'true',
  },
  {
    'sender': 'Daemon Targaryen',
    'preview': 'I pushed the updated code to GitHub.',
    'time': '7:30 AM',
    'avatar': 'C',
    'unread': 'false',
  },
  {
    'sender': 'Harvey Spectre',
    'preview': 'Can we meet before class to go over the slides?',
    'time': 'Yesterday',
    'avatar': 'S',
    'unread': 'false',
  },
  {
    'sender': 'Sydney Met Admin',
    'preview': 'Your timetable for Trimester 2 is now available.',
    'time': 'Yesterday',
    'avatar': 'A',
    'unread': 'true',
  },
  {
    'sender': 'Flutter Docs Bot',
    'preview': 'New widget of the week: AnimatedList!',
    'time': 'Sun',
    'avatar': 'F',
    'unread': 'false',
  },
  {
    'sender': 'Moodle Notifications',
    'preview': 'A new assignment has been posted in ICT107.',
    'time': 'Sat',
    'avatar': 'M',
    'unread': 'true',
  },
  {
    'sender': 'GitHub',
    'preview': 'Your pull request was approved and merged.',
    'time': 'Fri',
    'avatar': 'G',
    'unread': 'false',
  },
  {
    'sender': 'ICT108 Group',
    'preview': 'Chander: Did everyone finish the ML model?',
    'time': 'Thu',
    'avatar': 'I',
    'unread': 'false',
  },
  {
    'sender': 'Apple',
    'preview': 'Your receipt from the App Store.',
    'time': 'Wed',
    'avatar': 'A',
    'unread': 'false',
  },
];

// Main screen styled to match iPhone Messages UI.
// StatefulWidget is used to manage the search query state.
class MessageListScreen extends StatefulWidget {
  const MessageListScreen({super.key});

  @override
  State<MessageListScreen> createState() => _MessageListScreenState();
}

class _MessageListScreenState extends State<MessageListScreen> {
  // Tracks what the user types in the search bar
  String _searchQuery = '';

  // Called when a message tile is tapped.
  // Displays a SnackBar with the sender name.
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
    // Filter messages based on the search query
    final filtered = _messages.where((m) {
      final query = _searchQuery.toLowerCase();
      return m['sender']!.toLowerCase().contains(query) ||
          m['preview']!.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      // Dark background matching iPhone Messages dark mode
      backgroundColor: const Color(0xFF000000),

      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Top bar: "Edit" on the left, "Messages" title, icons on the right
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Edit button top left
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
                  // Compose icon top right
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

            // Large "Messages" title below the top bar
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

            // Search bar styled like iPhone's native search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1E),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  // Update search query on every keystroke
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    hintStyle: TextStyle(color: Color(0xFF8E8E93)),
                    prefixIcon: Icon(Icons.search, color: Color(0xFF8E8E93), size: 20),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ),

            // Scrollable list of message tiles
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final message = filtered[index];
                  final isUnread = message['unread'] == 'true';

                  return _MessageTile(
                    sender: message['sender']!,
                    preview: message['preview']!,
                    time: message['time']!,
                    avatarLetter: message['avatar']!,
                    isUnread: isUnread,
                    onTap: () => _onMessageTapped(message['sender']!),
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
// Mirrors the layout of an iPhone Messages list item.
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
        // InkWell provides the tap ripple effect
        InkWell(
          onTap: onTap,
          splashColor: const Color(0xFF2C2C2E),
          highlightColor: const Color(0xFF2C2C2E),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [

                // Unread blue dot indicator on the left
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

                // Circular avatar with the sender's initial letter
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

                // Text content: sender, time, and preview
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Sender name and timestamp on the same row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            sender,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              // Bold if unread, normal if read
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
                              // Chevron arrow matching iPhone UI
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

                      // Message preview capped at 2 lines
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

        // Thin divider indented to align with the text, not the avatar
        const Divider(
          height: 1,
          indent: 72,
          color: Color(0xFF2C2C2E),
        ),
      ],
    );
  }
}