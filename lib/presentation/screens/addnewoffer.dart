import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/data/repositories/offer_repo.dart';
import 'package:homehub/logic/cubit/offer_cubit.dart';
import 'package:homehub/presentation/widgets/addnewoffercard.dart';

class AddNewOfferPage extends StatelessWidget {
  const AddNewOfferPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => OfferCubit(OfferRepository()),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            "Add New Offer",
            style: TextStyle(color: Colors.black),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: const Column(
                  children: [SizedBox(height: 20), AddNewOffer()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
