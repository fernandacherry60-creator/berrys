import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/database.dart';
import '../data/models.dart';

/// Autenticacion local (offline-first) con registro por codigo de ingreso.
///
/// Seguridad:
/// - Contrasenas NUNCA en claro: PBKDF2-HMAC-SHA256, sal aleatoria por
///   usuario, 30,000 iteraciones.
/// - Nadie puede crear cuenta sin un codigo de ingreso vigente generado por
///   el administrador. El codigo es de un solo uso y define el rol.
/// - La sesion guarda solo el id del usuario, jamas credenciales.
/// - Primer arranque: admin inicial con contrasena temporal de cambio
///   obligatorio.
class AuthService extends ChangeNotifier {
  static const _kSessionKey = 'session_user_id';
  static const _iteraciones = 30000;
  static const _passwordInicialAdmin = 'cambiar123';

  AppUser? _usuario;
  AppUser? get usuario => _usuario;
  bool get autenticado => _usuario != null;
  bool requiereCambioPassword = false;

  Future<void> init() async {
    await _asegurarAdminInicial();
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_kSessionKey);
    if (id != null) {
      final d = await AppDatabase.instance.db;
      final rows = await d.query('users',
          where: 'id = ? AND active = 1', whereArgs: [id], limit: 1);
      if (rows.isNotEmpty) {
        _usuario = AppUser.fromMap(rows.first);
        // Si el admin restablecio la contrasena mientras la sesion seguia
        // abierta, al reabrir la app se exige definir una nueva.
        requiereCambioPassword =
            ((rows.first['must_change_password'] as int?) ?? 0) == 1;
      }
    }
    notifyListeners();
  }

  Future<void> _asegurarAdminInicial() async {
    final d = await AppDatabase.instance.db;
    final r = await d.rawQuery('SELECT COUNT(*) c FROM users');
    if (((r.first['c'] as int?) ?? 0) == 0) {
      final salt = _nuevaSal();
      await d.insert('users', {
        'email': 'admin@calidad.app',
        'display_name': 'Administrador',
        'puesto': 'Administrador',
        'password_hash': _hash(_passwordInicialAdmin, salt),
        'salt': salt,
        'role': 'admin',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  bool _emailValido(String e) =>
      RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(e);

  Future<String?> login(String email, String password) async {
    final normalizedEmail = email.trim().toLowerCase();

    // Sin red se conserva el acceso local. Con red, Supabase Auth es la
    // fuente principal y el perfil remoto determina el rol.
    try {
      final connectivity = await Connectivity().checkConnectivity();
      final offline = connectivity.every((r) => r == ConnectivityResult.none);
      if (offline) return _loginLocal(normalizedEmail, password);
    } catch (_) {
      // Si no es posible consultar conectividad, intentamos Auth remoto.
    }

    AuthResponse response;
    try {
      response = await Supabase.instance.client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
    } on AuthException {
      return 'Correo o contrasena incorrectos';
    } catch (_) {
      // Fallo de red/servicio: permite trabajar con una cuenta local ya
      // validada previamente, sin convertir un rechazo de credenciales en
      // un acceso alternativo.
      return _loginLocal(normalizedEmail, password);
    }

    final remoteUser = response.user;
    if (remoteUser == null) {
      return 'No fue posible validar la cuenta en Supabase';
    }

    Map<String, dynamic>? profile;
    try {
      profile = await Supabase.instance.client
          .from('cb_profiles')
          .select('email, display_name, puesto, role, active')
          .eq('user_id', remoteUser.id)
          .maybeSingle();
    } catch (_) {
      await Supabase.instance.client.auth.signOut();
      return 'No se pudo consultar tu perfil. Verifica los permisos de Supabase e intenta nuevamente.';
    }

    if (profile == null || profile['active'] != true) {
      await Supabase.instance.client.auth.signOut();
      return 'Tu cuenta no tiene un perfil activo en QUALYX. Contacta al administrador.';
    }

    final role = profile['role'] == 'admin' ? 'admin' : 'usuario';
    final salt = _nuevaSal();
    final d = await AppDatabase.instance.db;
    final existing = await d.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    final values = <String, Object?>{
      'email': normalizedEmail,
      'display_name': (profile['display_name'] as String?) ?? normalizedEmail,
      'puesto': (profile['puesto'] as String?) ?? '',
      'password_hash': _hash(password, salt),
      'salt': salt,
      'role': role,
      'active': 1,
      'must_change_password': 0,
      'created_at': existing.isNotEmpty
          ? existing.first['created_at']
          : DateTime.now().toIso8601String(),
    };

    final localId = existing.isEmpty
        ? await d.insert('users', values)
        : existing.first['id'] as int;
    if (existing.isNotEmpty) {
      await d.update('users', values, where: 'id = ?', whereArgs: [localId]);
    }

    final rows = await d.query(
      'users',
      where: 'id = ? AND active = 1',
      whereArgs: [localId],
      limit: 1,
    );
    if (rows.isEmpty) {
      await Supabase.instance.client.auth.signOut();
      return 'No fue posible preparar el acceso local';
    }

    _usuario = AppUser.fromMap(rows.first);
    requiereCambioPassword =
        ((rows.first['must_change_password'] as int?) ?? 0) == 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSessionKey, _usuario!.id);
    notifyListeners();
    return null;
  }

  /// Acceso offline: solo acepta credenciales guardadas y verificadas
  /// previamente en este dispositivo.
  Future<String?> _loginLocal(String email, String password) async {
    final d = await AppDatabase.instance.db;
    final rows = await d.query(
      'users',
      where: 'email = ? AND active = 1',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 'No hay una cuenta guardada en este dispositivo. Conéctate a internet para ingresar por primera vez.';
    }

    final row = rows.first;
    final hash = _hash(password, row['salt'] as String);
    if (hash != row['password_hash']) {
      return 'Correo o contrasena incorrectos';
    }

    _usuario = AppUser.fromMap(row);
    final marcado = ((row['must_change_password'] as int?) ?? 0) == 1;
    requiereCambioPassword = marcado ||
        (_usuario!.esAdmin &&
            _hash(_passwordInicialAdmin, row['salt'] as String) == hash);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSessionKey, _usuario!.id);
    notifyListeners();
    return null;
  }

  /// Registro con codigo de ingreso (un solo uso, define el acceso).
  /// El puesto lo elige la persona y es informativo.
  Future<String?> registrar({
    required String nombre,
    required String email,
    required String password,
    required String codigo,
    required String puesto,
  }) async {
    final e = email.trim().toLowerCase();
    if (nombre.trim().length < 3) return 'Escribe tu nombre completo';
    if (!_emailValido(e)) return 'El correo no es valido';
    if (password.length < 8) {
      return 'La contrasena debe tener al menos 8 caracteres';
    }
    final d = await AppDatabase.instance.db;
    final existe =
        await d.query('users', where: 'email = ?', whereArgs: [e], limit: 1);
    if (existe.isNotEmpty) return 'Ya existe una cuenta con ese correo';

    final codigoRows = await d.query('invite_codes',
        where: 'code = ? AND used_by IS NULL',
        whereArgs: [codigo.trim().toUpperCase()],
        limit: 1);
    if (codigoRows.isEmpty) {
      return 'Codigo de ingreso invalido o ya utilizado';
    }
    final invite = codigoRows.first;

    if (puesto.trim().isEmpty) return 'Selecciona tu puesto';
    final salt = _nuevaSal();
    final userId = await d.insert('users', {
      'email': e,
      'display_name': nombre.trim(),
      'puesto': puesto.trim(),
      'password_hash': _hash(password, salt),
      'salt': salt,
      'role': invite['role'],
      'created_at': DateTime.now().toIso8601String(),
    });
    await d.update(
      'invite_codes',
      {'used_by': userId, 'used_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [invite['id']],
    );

    // Inicia sesion directo tras registrarse.
    _usuario = AppUser(
      id: userId,
      email: e,
      displayName: nombre.trim(),
      puesto: puesto.trim(),
      role: invite['role'] as String,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSessionKey, userId);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      // Cerrar la sesión local no depende de la conexión.
    }
    _usuario = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionKey);
    notifyListeners();
  }

  Future<String?> cambiarPassword(String actual, String nueva) async {
    if (_usuario == null) return 'Sin sesion';
    if (nueva.length < 8) {
      return 'La nueva contrasena debe tener al menos 8 caracteres';
    }
    final d = await AppDatabase.instance.db;
    final rows = await d
        .query('users', where: 'id = ?', whereArgs: [_usuario!.id], limit: 1);
    final row = rows.first;
    if (_hash(actual, row['salt'] as String) != row['password_hash']) {
      return 'La contrasena actual no es correcta';
    }
    final salt = _nuevaSal();
    await d.update(
      'users',
      {
        'password_hash': _hash(nueva, salt),
        'salt': salt,
        'must_change_password': 0,
      },
      where: 'id = ?',
      whereArgs: [_usuario!.id],
    );
    requiereCambioPassword = false;
    notifyListeners();
    return null;
  }

  /// Define una contrasena nueva SIN pedir la actual.
  ///
  /// Solo se usa desde la pantalla de cambio obligatorio, a la que unicamente
  /// se llega despues de un login valido (con la contrasena de fabrica o con
  /// la temporal que genero el administrador). No es un atajo: la persona ya
  /// demostro conocer una credencial vigente.
  Future<String?> definirPasswordObligatoria(String nueva) async {
    if (_usuario == null) return 'Sin sesion';
    if (nueva.length < 8) {
      return 'La nueva contrasena debe tener al menos 8 caracteres';
    }
    final d = await AppDatabase.instance.db;
    final salt = _nuevaSal();
    await d.update(
      'users',
      {
        'password_hash': _hash(nueva, salt),
        'salt': salt,
        'must_change_password': 0,
      },
      where: 'id = ?',
      whereArgs: [_usuario!.id],
    );
    requiereCambioPassword = false;
    notifyListeners();
    return null;
  }

  /// Restablece la contrasena de otra persona y devuelve una temporal.
  ///
  /// Solo el administrador puede hacerlo y solo sobre cuentas de ESTE
  /// telefono (la tabla users es local, no viaja a Supabase). La persona
  /// entra con la temporal y la app la obliga a definir una propia.
  /// Devuelve null si la operacion no es valida.
  Future<String?> resetearPassword(int userId) async {
    if (!(_usuario?.esAdmin ?? false)) return null;
    if (userId == _usuario!.id) return null; // no sobre uno mismo
    final d = await AppDatabase.instance.db;
    final rows = await d.query('users',
        where: 'id = ? AND active = 1', whereArgs: [userId], limit: 1);
    if (rows.isEmpty) return null;

    final temporal = _passwordTemporal();
    final salt = _nuevaSal();
    await d.update(
      'users',
      {
        'password_hash': _hash(temporal, salt),
        'salt': salt,
        'must_change_password': 1,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
    return temporal;
  }

  /// Contrasena temporal legible: 'Temp-' + 6 caracteres sin ambiguedades.
  /// Son 11 caracteres, por encima del minimo de 8 que exige la app.
  String _passwordTemporal() {
    const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final cuerpo =
        List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
    return 'Temp-$cuerpo';
  }

  /// Crea una cuenta real de trabajador en Supabase Auth desde el panel admin.
  /// La clave administrativa permanece exclusivamente en Edge Function.
  Future<String?> crearTrabajador({
    required String nombre,
    required String email,
    required String password,
    required String puesto,
  }) async {
    if (!(_usuario?.esAdmin ?? false)) return 'Solo la administradora puede crear trabajadores';
    final e = email.trim().toLowerCase();
    if (nombre.trim().length < 2) return 'Escribe el nombre del trabajador';
    if (!_emailValido(e)) return 'El correo no es valido';
    if (password.length < 8) return 'La contrasena debe tener al menos 8 caracteres';
    if (puesto.trim().length < 2) return 'Escribe el puesto del trabajador';

    final d = await AppDatabase.instance.db;
    final existing = await d.query('users', where: 'email = ?', whereArgs: [e], limit: 1);
    if (existing.isNotEmpty) return 'Ya existe una cuenta local con ese correo';

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'cb-create-worker',
        body: {
          'email': e,
          'password': password,
          'name': nombre.trim(),
          'puesto': puesto.trim(),
        },
      );
      if (response.status < 200 || response.status >= 300) {
        final data = response.data;
        return data is Map && data['error'] != null
            ? data['error'].toString()
            : 'No se pudo crear la cuenta remota';
      }
      final data = response.data;
      if (data is Map && data['error'] != null) return data['error'].toString();
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] != null) return details['error'].toString();
      return e.reasonPhrase ?? 'No se pudo conectar con Supabase';
    } catch (_) {
      return 'No se pudo conectar con Supabase. Verifica internet e intenta de nuevo.';
    }

    final salt = _nuevaSal();
    await d.insert('users', {
      'email': e,
      'display_name': nombre.trim(),
      'puesto': puesto.trim(),
      'password_hash': _hash(password, salt),
      'salt': salt,
      'role': 'usuario',
      'active': 1,
      'must_change_password': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
    return null;
  }

  // ---- codigos de ingreso (solo admin) ----

  Future<String?> generarCodigo(String role) async {
    if (!(_usuario?.esAdmin ?? false)) return null;
    final d = await AppDatabase.instance.db;
    // Sin caracteres confusos (0/O, 1/I/L).
    const chars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    String code;
    do {
      code = List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
    } while ((await d.query('invite_codes',
            where: 'code = ?', whereArgs: [code], limit: 1))
        .isNotEmpty);
    await d.insert('invite_codes', {
      'code': code,
      'role': role,
      'created_at': DateTime.now().toIso8601String(),
    });
    return code;
  }

  Future<List<Map<String, Object?>>> listarCodigos() async {
    final d = await AppDatabase.instance.db;
    return d.rawQuery('''
      SELECT ic.code, ic.role, ic.created_at, u.display_name AS usado_por
      FROM invite_codes ic
      LEFT JOIN users u ON u.id = ic.used_by
      ORDER BY ic.created_at DESC
      LIMIT 50''');
  }

  Future<List<AppUser>> listarUsuarios() async {
    final d = await AppDatabase.instance.db;
    final rows = await d.query('users', where: 'active = 1', orderBy: 'email');
    return rows.map(AppUser.fromMap).toList();
  }

  // ---- criptografia ----
  String _nuevaSal() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64Encode(bytes);
  }

  /// PBKDF2-HMAC-SHA256 implementado sobre package:crypto.
  String _hash(String password, String saltB64) {
    final salt = base64Decode(saltB64);
    final hmacKey = Hmac(sha256, utf8.encode(password));
    var block = hmacKey.convert([...salt, 0, 0, 0, 1]).bytes;
    final result = List<int>.from(block);
    for (var i = 1; i < _iteraciones; i++) {
      block = hmacKey.convert(block).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= block[j];
      }
    }
    return base64Encode(result);
  }
}
