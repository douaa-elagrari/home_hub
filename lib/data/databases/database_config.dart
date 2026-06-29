class DatabaseConfig {
  static const String databaseName = "app.db";
  static const int databaseVersion = 5; // Latest version

  // ------------------- Users Table -------------------
  static const String createUsersTable = '''
    CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT,
      email TEXT UNIQUE,
      password TEXT,
      type TEXT,
      cname TEXT,
      phone TEXT,
      vat TEXT,
      location TEXT,
      description TEXT,
      fname TEXT,
      bd TEXT,
      addr TEXT,
      profession TEXT,
      city TEXT
    )
  ''';

  // ------------------- Products Table -------------------
  static const String createProductsTable = '''
    CREATE TABLE products(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT,
      price REAL
    )
  ''';

  // ------------------- Services Table -------------------
  static const String createServicesTable = '''
    CREATE TABLE services(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      description TEXT,
      username TEXT NOT NULL,
      FOREIGN KEY (username) REFERENCES users(name)
    )
  ''';

  // ------------------- Projects Table -------------------
  static const String createProjectsTable = '''
    CREATE TABLE projects(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      description TEXT,
      username TEXT NOT NULL,
      imagePaths TEXT, -- JSON encoded list of image paths
      FOREIGN KEY (username) REFERENCES users(name)
    )
  ''';

  // ------------------- Agency Table -------------------
  static const String createAgencyTable = '''
    CREATE TABLE agency(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT,
      description TEXT,
      location TEXT,
      phone TEXT,
      image TEXT
    )
  ''';

  // ------------------- Freelancer Table -------------------
  static const String createFreelancerTable = '''
    CREATE TABLE freelancer(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER,
      title TEXT,
      name TEXT,
      location TEXT,
      phone TEXT,
      image TEXT,
      price TEXT,
      profession TEXT,
      rating REAL DEFAULT 0.0,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    )
  ''';
  // ------------------- Offers Table -------------------
  static const String createOffersTable = '''
  CREATE TABLE offers(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    reduction REAL NOT NULL,
    image TEXT,          -- optional image path
    username TEXT NOT NULL,
    expiryDate TEXT NOT NULL,    
    FOREIGN KEY (username) REFERENCES users(name)
  )
''';
  // ------------------- Documentation Table -------------------
  static const String createDocumentationTable = '''
  CREATE TABLE documentation(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    username TEXT NOT NULL,
    image TEXT,               -- optional image path
    googleDriveLink TEXT NOT NULL,
    FOREIGN KEY (username) REFERENCES users(name) ON DELETE CASCADE
  )
''';
}
