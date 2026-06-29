import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/logic/cubit/project_cubit.dart';
import 'package:homehub/presentation/widgets/addnewproject.dart';

class AddNewProjectPage extends StatelessWidget {
  final ProjectCubit projectsCubit; // <-- add this

  const AddNewProjectPage({
    super.key,
    required this.projectsCubit,
  }); // <-- require it

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Add New Project",
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Provide the cubit to the AddNewProject widget
                  BlocProvider.value(
                    value: projectsCubit,
                    child: const AddNewProject(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
