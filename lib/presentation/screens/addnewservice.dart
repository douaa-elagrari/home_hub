import 'package:flutter/material.dart';
import '../widgets/addnewservicecard.dart';
import '../widgets/agencyidentification.dart';

class AddNewServicePage extends StatelessWidget {
  const AddNewServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Add New Service",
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
                children: const [SizedBox(height: 20), AddNewService()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
