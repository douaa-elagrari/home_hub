import 'package:flutter/material.dart';
import 'package:homehub/presentation/widgets/adddocumentcard.dart';
// <-- import the form

class AddDocumentationPage extends StatelessWidget {
  const AddDocumentationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          "Add Documentation",
          style: TextStyle(color: Colors.black),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: const AddNewDocumentation(), // <-- use the new form here
            ),
          ),
        ),
      ),
    );
  }
}
