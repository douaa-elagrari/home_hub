import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/data/models/project.dart';
import 'package:homehub/data/repositories/project_repo.dart';
import 'package:homehub/logic/cubit/project_state.dart';

class ProjectCubit extends Cubit<ProjectState> {
  final ProjectRepository _repo;

  ProjectCubit({ProjectRepository? repo})
    : _repo = repo ?? ProjectRepository(),
      super(ProjectInitial());

  /// Add a project with multiple images
  Future<void> addProject({
    required String title,
    required String description,

    required String username,
    List<String>? imagePaths, // updated to support multiple images
  }) async {
    emit(ProjectLoading());

    try {
      final project = Project(
        title: title,
        description: description,

        username: username,
        imagePaths: imagePaths, // store list of paths
      );

      await _repo.addProject(project);

      // Optionally reload the projects for the user
      await loadProjectsForUser(username);
    } catch (e) {
      emit(ProjectError(e.toString()));
    }
  }

  /// Load projects for a specific user
  Future<void> loadProjectsForUser(String username) async {
    emit(ProjectLoading());

    try {
      final projects = await _repo.getProjectsForUser(username);
      emit(ProjectLoaded(projects));
    } catch (e) {
      emit(ProjectError(e.toString()));
    }
  }
}
