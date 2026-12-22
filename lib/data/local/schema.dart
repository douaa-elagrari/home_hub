/// Single source of truth for the database structure.
///
/// The same [TableSpec]s generate the local SQLite DDL and drive the sync
/// engine (only tables listed here can ever be pushed or pulled, which acts
/// as a whitelist against table-name injection). `supabase/schema.sql`
/// mirrors these definitions on the server.
class TableSpec {
  const TableSpec(this.name, this.columns, {this.extra = const [], this.indexes = const []});

  final String name;

  /// Business columns (name -> SQLite type). Common sync columns are added
  /// automatically, see [syncColumns].
  final Map<String, String> columns;

  /// Extra table constraints (UNIQUE ...).
  final List<String> extra;
  final List<String> indexes;

  /// Columns sent to / received from the server.
  List<String> get remoteColumns => ['id', 'owner_id', ...columns.keys, 'created_at', 'updated_at', 'deleted'];

  String get createSql {
    final cols = <String>[
      'id TEXT PRIMARY KEY NOT NULL',
      'owner_id TEXT NOT NULL',
      ...columns.entries.map((e) => '${e.key} ${e.value}'),
      'created_at TEXT NOT NULL',
      'updated_at TEXT NOT NULL',
      'deleted INTEGER NOT NULL DEFAULT 0',
      'dirty INTEGER NOT NULL DEFAULT 1',
      ...extra,
    ];
    return 'CREATE TABLE IF NOT EXISTS $name (${cols.join(', ')})';
  }

  List<String> get indexSql => [
        'CREATE INDEX IF NOT EXISTS idx_${name}_owner ON $name(owner_id)',
        'CREATE INDEX IF NOT EXISTS idx_${name}_dirty ON $name(dirty)',
        ...indexes,
      ];
}

class Schema {
  const Schema._();

  static const version = 1;

  static const profiles = TableSpec('profiles', {
    'auth_uid': 'TEXT',
    'role': "TEXT NOT NULL DEFAULT 'client'",
    'username': 'TEXT NOT NULL',
    'email': 'TEXT NOT NULL',
    'full_name': "TEXT DEFAULT ''",
    'phone': "TEXT DEFAULT ''",
    'city': "TEXT DEFAULT ''",
    'address': "TEXT DEFAULT ''",
    'profession': "TEXT DEFAULT ''",
    'company_name': "TEXT DEFAULT ''",
    'vat_number': "TEXT DEFAULT ''",
    'description': "TEXT DEFAULT ''",
    'avatar': 'TEXT',
    'hourly_rate': 'REAL DEFAULT 0',
  }, indexes: [
    'CREATE UNIQUE INDEX IF NOT EXISTS uq_profiles_email ON profiles(email)',
    'CREATE UNIQUE INDEX IF NOT EXISTS uq_profiles_username ON profiles(username)',
    'CREATE INDEX IF NOT EXISTS idx_profiles_role ON profiles(role)',
  ]);

  static const services = TableSpec('services', {
    'title': 'TEXT NOT NULL',
    'description': "TEXT DEFAULT ''",
    'category': "TEXT DEFAULT ''",
    'price': 'REAL DEFAULT 0',
  });

  static const products = TableSpec('products', {
    'name': 'TEXT NOT NULL',
    'description': "TEXT DEFAULT ''",
    'category': "TEXT DEFAULT ''",
    'price': 'REAL DEFAULT 0',
    'image': 'TEXT',
    'stock': 'INTEGER DEFAULT 0',
  });

  static const projects = TableSpec('projects', {
    'title': 'TEXT NOT NULL',
    'description': "TEXT DEFAULT ''",
    'location': "TEXT DEFAULT ''",
    'surface': "TEXT DEFAULT ''",
    'images': "TEXT DEFAULT '[]'",
  });

  static const offers = TableSpec('offers', {
    'title': 'TEXT NOT NULL',
    'description': "TEXT DEFAULT ''",
    'discount': 'REAL NOT NULL',
    'image': 'TEXT',
    'expires_at': 'TEXT NOT NULL',
  });

  static const documents = TableSpec('documents', {
    'title': 'TEXT NOT NULL',
    'description': "TEXT DEFAULT ''",
    'link': 'TEXT NOT NULL',
    'image': 'TEXT',
  });

  static const reviews = TableSpec('reviews', {
    'provider_id': 'TEXT NOT NULL',
    'rating': 'REAL NOT NULL CHECK(rating >= 1 AND rating <= 5)',
    'comment': "TEXT DEFAULT ''",
  }, extra: [
    'UNIQUE(owner_id, provider_id)'
  ], indexes: [
    'CREATE INDEX IF NOT EXISTS idx_reviews_provider ON reviews(provider_id)',
  ]);

  static const favorites = TableSpec('favorites', {
    'item_type': 'TEXT NOT NULL',
    'item_id': 'TEXT NOT NULL',
  }, extra: [
    'UNIQUE(owner_id, item_type, item_id)'
  ]);

  static const orders = TableSpec('orders', {
    'provider_id': 'TEXT NOT NULL',
    'kind': 'TEXT NOT NULL',
    'item_id': 'TEXT NOT NULL',
    'item_title': 'TEXT NOT NULL',
    'quantity': 'INTEGER DEFAULT 1',
    'total': 'REAL DEFAULT 0',
    'note': "TEXT DEFAULT ''",
    'address': "TEXT DEFAULT ''",
    'phone': "TEXT DEFAULT ''",
    'scheduled_for': 'TEXT',
    'status': "TEXT NOT NULL DEFAULT 'pending'",
  }, indexes: [
    'CREATE INDEX IF NOT EXISTS idx_orders_provider ON orders(provider_id)',
  ]);

  static const notifications = TableSpec('notifications', {
    'recipient_id': 'TEXT NOT NULL',
    'title': 'TEXT NOT NULL',
    'body': "TEXT DEFAULT ''",
    'is_read': 'INTEGER DEFAULT 0',
  }, indexes: [
    'CREATE INDEX IF NOT EXISTS idx_notifications_recipient ON notifications(recipient_id)',
  ]);

  /// Synced tables, in dependency order (parents first).
  static const synced = <TableSpec>[
    profiles,
    services,
    products,
    projects,
    offers,
    documents,
    reviews,
    favorites,
    orders,
    notifications,
  ];

  static TableSpec? byName(String name) {
    for (final t in synced) {
      if (t.name == name) return t;
    }
    return null;
  }

  /// Local-only tables (never leave the device).
  static const localOnly = <String>[
    // bcrypt hashes for offline sign-in. Never synced.
    '''CREATE TABLE IF NOT EXISTS credentials (
         user_id TEXT PRIMARY KEY NOT NULL,
         password_hash TEXT NOT NULL,
         updated_at TEXT NOT NULL
       )''',
    // Last successful pull timestamp per table.
    '''CREATE TABLE IF NOT EXISTS sync_meta (
         table_name TEXT PRIMARY KEY NOT NULL,
         last_pulled_at TEXT
       )''',
  ];
}
