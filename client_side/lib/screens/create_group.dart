import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:namer_app/theme/app_colors.dart';
import 'package:namer_app/helpers/InputField.dart';
import 'package:namer_app/helpers/action_button.dart';
import 'package:namer_app/helpers/search_bar.dart';
import 'package:namer_app/helpers/filter_helper.dart';

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key});

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  // Hardcoded list matching your screenshot
  final List<Contact> _contacts = [
    Contact(name: 'Alberto', color: const Color(0xFFD32F2F)), // Red
    Contact(name: 'Arturo', color: const Color(0xFFF57C00)), // Orange
    Contact(name: 'Eyad', color: const Color(0xFF388E3C)), // Green
    Contact(name: 'Baara', color: const Color(0xFFFBC02D)), // Yellowish
    Contact(name: 'Luis', color: const Color(0xFFE91E63)), // Pink
    Contact(name: 'Maria', color: const Color(0xFF009688)), // Teal
  ];

  List<Contact> _foundContacts = [];

  @override
  void initState() {
    super.initState();
    // Initialize the display list with everyone
    _foundContacts = _contacts;
  }

  void runFilter(String enteredKeyword) {
    setState(() {
      _foundContacts =
          filterItems(_contacts, enteredKeyword, (contact) => contact.name);
    });
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _contacts.where((c) => c.isSelected).length;

    return Scaffold(
      backgroundColor: AppDarkBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 20, color: Colors.white),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home'); // Fallback
            }
          },
        ),
        title: const Text(
          'New Group',
          style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
            child: Column(
              children: [
                InputField(
                  hintText: 'Group Name',
                  icon: Icons.group_outlined,
                  controller: _groupNameController,
                ),
                const SizedBox(height: 10),
                CustomSearchBar(
                  controller: _searchController,
                  onChanged: (value) {
                    runFilter(value);
                  },
                ),
              ],
            ),
          ),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(left: 20, top: 15, bottom: 8),
            child: Text(
              'SELECT MEMBERS',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          //List of Members
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              itemCount: _foundContacts.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final contact = _foundContacts[index];
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      contact.isSelected = !contact.isSelected;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(16),
                      border: contact.isSelected
                          ? Border.all(color: AppPrimaryColor, width: 2)
                          : null,
                    ),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 45,
                          height: 45,
                          decoration: BoxDecoration(
                            color: contact.color,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            contact.name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Name
                        Text(
                          contact.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        // Checkmark
                        if (contact.isSelected)
                          Icon(Icons.check_circle, color: AppPrimaryColor),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 6. Create Group Button
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: ActionButton(
              text: 'Create Group ($selectedCount)',
              color: AppPrimaryColor,
              onPressed: () {
                print(
                    "Creating group: ${_groupNameController.text} with $selectedCount members");
                context.go('/home');
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

// Simple Data Model
class Contact {
  final String name;
  final Color color;
  bool isSelected;

  Contact({
    required this.name,
    required this.color,
    this.isSelected = false,
  });
}
