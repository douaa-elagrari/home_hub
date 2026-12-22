import '../../core/utils/ids.dart';
import '../local/app_database.dart';
import '../local/schema.dart';
import '../models/models.dart';
import 'owned_repository.dart';

const _pros = {UserRole.freelancer, UserRole.company};

class ServiceRepository extends OwnedRepository<ServiceItem> {
  ServiceRepository(AppDatabase db) : super(db, Schema.services.name, ServiceItem.fromMap, writers: _pros);

  Future<List<ServiceItem>> find(String q) => search(q, ['title', 'description', 'category']);
}

class ProductRepository extends OwnedRepository<Product> {
  ProductRepository(AppDatabase db) : super(db, Schema.products.name, Product.fromMap, writers: const {UserRole.company});

  Future<List<Product>> find(String q) => search(q, ['name', 'description', 'category']);
}

class ProjectRepository extends OwnedRepository<Project> {
  ProjectRepository(AppDatabase db) : super(db, Schema.projects.name, Project.fromMap, writers: _pros);
}

class DocumentRepository extends OwnedRepository<DocumentItem> {
  DocumentRepository(AppDatabase db) : super(db, Schema.documents.name, DocumentItem.fromMap, writers: _pros);

  Future<List<DocumentItem>> find(String ownerId, String q) =>
      search(q, ['title', 'description'], where: 'owner_id = ?', args: [ownerId]);
}

class OfferRepository extends OwnedRepository<Offer> {
  OfferRepository(AppDatabase db)
      : super(db, Schema.offers.name, Offer.fromMap, defaultOrder: 'expires_at ASC', writers: _pros);

  /// Offers that have not expired yet.
  Future<List<Offer>> active({String? ownerId}) => list(
        where: ownerId == null ? 'expires_at > ?' : 'expires_at > ? AND owner_id = ?',
        args: [nowIso(), ?ownerId],
      );
}
