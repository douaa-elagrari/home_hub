import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/documentation.dart';
import '../../data/repositories/documentation_repo.dart';
import '../../logic/cubit/documentation_cubit.dart';
import '../../logic/cubit/documentation_state.dart';
import 'addnewdocumentation.dart';
import '../../utils/utils.dart'; // Assuming HomeHeader is in utils.dart

class DocumentationScreen extends StatefulWidget {
  const DocumentationScreen({super.key});

  @override
  State<DocumentationScreen> createState() => _DocumentationScreenState();
}

class _DocumentationScreenState extends State<DocumentationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String? _username;
  late final DocumentationCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = DocumentationCubit(DocumentationRepository());
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    final prefs = await SharedPreferences.getInstance();
    final username = prefs.getString('logged_username');
    if (username != null) {
      setState(() => _username = username);
      _cubit.loadDocumentation(username);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            BlocBuilder<DocumentationCubit, DocumentationState>(
              builder: (context, state) {
                return HomeHeader(
                  searchController: _searchController,
                  onSearch: (query) => _cubit.search(query),
                );
              },
            ),
            Expanded(
              child: BlocBuilder<DocumentationCubit, DocumentationState>(
                builder: (context, state) {
                  if (state is DocumentationLoading) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (state is DocumentationError) {
                    return Center(child: Text(state.message));
                  } else if (state is DocumentationLoaded) {
                    final items = state.documents;
                    return Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: items.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 0.8,
                            ),
                        itemBuilder: (context, index) {
                          final doc = items[index];
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 6,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 63,
                                  height: 63,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    image:
                                        doc.image != null &&
                                            doc.image!.isNotEmpty
                                        ? DecorationImage(
                                            image: FileImage(File(doc.image!)),
                                            fit: BoxFit.cover,
                                          )
                                        : const DecorationImage(
                                            image: AssetImage(
                                              'assets/images/default_documentation.png',
                                            ),
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  doc.title,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  doc.username,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  } else {
                    return const SizedBox.shrink();
                  }
                },
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _username == null
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AddDocumentationPage(),
                    ),
                  ).then((_) {
                    if (_username != null) _cubit.loadDocumentation(_username!);
                  });
                },
          backgroundColor: const Color(0xFF004E98),
          foregroundColor: Colors.white,
          child: const Icon(Icons.add, size: 28),
        ),
      ),
    );
  }
}
