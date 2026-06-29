// lib/logic/cubit/documentation_state.dart
import 'package:homehub/data/models/documentation.dart';

abstract class DocumentationState {}

class DocumentationInitial extends DocumentationState {}

class DocumentationLoading extends DocumentationState {}

class DocumentationLoaded extends DocumentationState {
  final List<Documentation> documents;

  DocumentationLoaded(this.documents);
}

class DocumentationError extends DocumentationState {
  final String message;

  DocumentationError(this.message);
}

class DocumentationAdded extends DocumentationState {
  final Documentation document;

  DocumentationAdded(this.document);
}
