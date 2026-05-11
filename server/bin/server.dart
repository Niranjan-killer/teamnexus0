import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:sqlite3/sqlite3.dart';

void main(List<String> args) async {
  final port = int.parse(Platform.environment['PORT'] ?? '8081');

  // Initialize SQLite Database
  final db = sqlite3.open('hrms_db.db');
  
  // Create table and admin user if they don't exist
  db.execute('''
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password TEXT NOT NULL
    );
  ''');

  // Check if admin user exists, if not create one
  final checkAdmin = db.select('SELECT * FROM users WHERE email = ?', ['admin@nexus.com']);
  if (checkAdmin.isEmpty) {
    db.execute('INSERT INTO users (name, email, password) VALUES (?, ?, ?)', 
      ['Admin User', 'admin@nexus.com', 'password123']);
    print('Created default admin user: admin@nexus.com / password123');
  }

  final router = Router();

  // Login Endpoint
  router.post('/login', (Request request) async {
    try {
      final payload = await request.readAsString();
      final data = jsonDecode(payload);

      final email = data['email'];
      final password = data['password'];

      print('Login attempt for: $email');

      if (email == null || password == null) {
        return Response.badRequest(
          body: jsonEncode({'status': 'error', 'message': 'Missing email or password'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final results = db.select(
        'SELECT id, name, email, password FROM users WHERE email = ?',
        [email],
      );

      if (results.isEmpty) {
        return Response.forbidden(
          jsonEncode({'status': 'error', 'message': 'User not found'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final user = results.first;
      final storedPassword = user['password'] as String;

      if (password == storedPassword) {
        return Response.ok(
          jsonEncode({
            'status': 'success',
            'message': 'Login successful',
            'user': {
              'id': user['id'],
              'name': user['name'],
              'email': user['email'],
            }
          }),
          headers: {'content-type': 'application/json'},
        );
      } else {
        return Response.forbidden(
          jsonEncode({'status': 'error', 'message': 'Invalid password'}),
          headers: {'content-type': 'application/json'},
        );
      }
    } catch (e) {
      print('ERROR: $e');
      return Response.internalServerError(
        body: jsonEncode({'status': 'error', 'message': e.toString()}),
        headers: {'content-type': 'application/json'},
      );
    }
  });

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_corsMiddleware)
      .addHandler(router);

  final server = await serve(handler, InternetAddress.anyIPv4, port);
  print('--- SQLite Server listening on port ${server.port} ---');
}

Middleware _corsMiddleware = (Handler innerHandler) {
  return (Request request) async {
    if (request.method == 'OPTIONS') {
      return Response.ok('', headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
        'Access-Control-Allow-Headers': 'Origin, Content-Type, Accept, Authorization',
      });
    }
    final response = await innerHandler(request);
    return response.change(headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Origin, Content-Type, Accept, Authorization',
    });
  };
};
