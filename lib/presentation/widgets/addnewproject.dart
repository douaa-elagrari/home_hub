import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:homehub/presentation/widgets/multiImageloaderbox.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../logic/cubit/project_cubit.dart';
import '../../logic/cubit/project_state.dart';

class AddNewProject extends StatefulWidget {
  const AddNewProject({super.key});

  @override
  State<AddNewProject> createState() => _AddNewProjectState();
}

class _AddNewProjectState extends State<AddNewProject> {
  final TextEditingController titleC = TextEditingController();
  final TextEditingController descC = TextEditingController();

  String? username;
  bool _isAdding = false;
  List<File> _selectedImages = [];

  @override
  void initState() {
    super.initState();
    loadUser();
  }

  Future<void> loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      username = prefs.getString("logged_username");
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProjectCubit, ProjectState>(
      listener: (context, state) {
        if (state is ProjectError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: ${state.message}"),
              backgroundColor: Colors.red,
            ),
          );
          setState(() => _isAdding = false);
        } else if (state is ProjectLoaded) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Project added successfully!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      },
      child: Card(
        color: Colors.white,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    "Add New Project",
                    style: TextStyle(
                      color: Color(0xFF004E98),
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                const Text("Project Title"),
                TextField(controller: titleC),

                const SizedBox(height: 20),
                const Text("Description"),
                TextField(controller: descC, maxLines: 3),

                const SizedBox(height: 20),
                const Text("Images (optional)"),
                const SizedBox(height: 8),

                MultiImageLoaderBox(
                  onImagesSelected: (List<File> files) {
                    setState(() => _selectedImages = files);
                  },
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (username == null || _isAdding)
                        ? null
                        : () async {
                            if (titleC.text.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Please enter project title"),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                              return;
                            }

                            setState(() => _isAdding = true);

                            try {
                              await context.read<ProjectCubit>().addProject(
                                title: titleC.text.trim(),
                                description: descC.text.trim(),
                                username: username!,
                                imagePaths: _selectedImages
                                    .map((file) => file.path)
                                    .toList(),
                              );
                            } catch (e) {
                              setState(() => _isAdding = false);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004E98),
                    ),
                    child: _isAdding
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : const Text(
                            "Add Project",
                            style: TextStyle(color: Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    titleC.dispose();
    descC.dispose();
    super.dispose();
  }
}
