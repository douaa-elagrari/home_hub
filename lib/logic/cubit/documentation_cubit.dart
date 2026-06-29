// lib/logic/cubit/documentation_cubit.dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/data/repositories/documentation_repo.dart';
import 'documentation_state.dart';
import 'package:homehub/data/models/documentation.dart';

class DocumentationCubit extends Cubit<DocumentationState> {
  final DocumentationRepository repository;

  // Keep all loaded documents for searching
  List<Documentation> _allDocuments = [];

  DocumentationCubit(this.repository) : super(DocumentationInitial());

  // ---------------- LOAD DOCUMENTATIONS ----------------
  Future<void> loadDocumentation(String username) async {
    emit(DocumentationLoading());
    try {
      final docs = await repository.getDocumentationForUser(username);
      _allDocuments = docs; // store locally for search
      emit(DocumentationLoaded(docs));
    } catch (e) {
      emit(DocumentationError(e.toString()));
    }
  }

  // ---------------- ADD DOCUMENTATION ----------------
  Future<void> addDocumentation(Documentation doc) async {
    try {
      final id = await repository.addDocumentation(doc);
      final addedDoc = Documentation(
        id: id,
        title: doc.title,
        username: doc.username,
        image: doc.image,
        googleDriveLink: doc.googleDriveLink,
      );
      emit(DocumentationAdded(addedDoc));

      // Reload all documents for the user
      await loadDocumentation(doc.username);
    } catch (e) {
      emit(DocumentationError(e.toString()));
    }
  }

  // ---------------- SEARCH DOCUMENTATIONS ----------------
  void search(String query) {
    if (query.trim().isEmpty) {
      emit(DocumentationLoaded(_allDocuments));
      return;
    }

    final results = _allDocuments
        .where(
          (doc) =>
              doc.title.toLowerCase().contains(query.toLowerCase()) ||
              doc.username.toLowerCase().contains(query.toLowerCase()),
        )
        .toList();

    emit(DocumentationLoaded(results));
  }
}
