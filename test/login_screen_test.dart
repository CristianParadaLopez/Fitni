import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:looksmuxcle/core/services/auth_service.dart';
import 'package:looksmuxcle/core/services/providers.dart';
import 'package:looksmuxcle/features/auth/login_screen.dart';

class LoginAuthFake extends Fake implements AuthService {
  int signInCalls = 0;
  int registerCalls = 0;
  String? submittedEmail;
  String? submittedPassword;
  Completer<void>? pending;
  FirebaseAuthException? failure;

  @override
  Stream<User?> get authStateChanges => const Stream.empty();

  @override
  Future<void> signIn(String email, String password) async {
    signInCalls++;
    submittedEmail = email;
    submittedPassword = password;
    if (pending != null) await pending!.future;
    if (failure != null) throw failure!;
  }

  @override
  Future<void> register(String email, String password) async {
    registerCalls++;
    submittedEmail = email;
    submittedPassword = password;
    if (pending != null) await pending!.future;
    if (failure != null) throw failure!;
  }

  @override
  Future<void> signOut() async {}
}

Future<void> showLogin(WidgetTester tester, LoginAuthFake auth) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authServiceProvider.overrideWithValue(auth)],
      child: const MaterialApp(home: LoginScreen()),
    ),
  );
}

Future<void> enterValidCredentials(
  WidgetTester tester, {
  String password = 'clave123',
}) async {
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    ' persona@example.com ',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    password,
  );
}

void main() {
  testWidgets(
    'correo y contraseña son obligatorios y se validan antes de enviar',
    (tester) async {
      final auth = LoginAuthFake();
      await showLogin(tester, auth);
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('El correo es obligatorio.'), findsOneWidget);
      expect(find.text('La contraseña es obligatoria.'), findsOneWidget);
      expect(auth.signInCalls, 0);

      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'no-es-correo',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        '12345',
      );
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text('Escribe un correo electrónico válido.'),
        findsOneWidget,
      );
      expect(
        find.text('La contraseña debe tener al menos 6 caracteres.'),
        findsOneWidget,
      );
      expect(auth.signInCalls, 0);
    },
  );

  testWidgets('mostrar y ocultar contraseña no altera el texto', (
    tester,
  ) async {
    final auth = LoginAuthFake();
    await showLogin(tester, auth);
    final field = find.byKey(const ValueKey('login-password'));
    final editable = find.descendant(
      of: field,
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, 'clave 123');
    expect(tester.widget<EditableText>(editable).obscureText, isTrue);
    await tester.tap(find.byKey(const ValueKey('password-visibility')));
    await tester.pump();
    expect(tester.widget<EditableText>(editable).obscureText, isFalse);
    expect(tester.widget<TextFormField>(field).controller!.text, 'clave 123');
    await tester.tap(find.byKey(const ValueKey('password-visibility')));
    await tester.pump();
    expect(tester.widget<EditableText>(editable).obscureText, isTrue);
    expect(tester.widget<TextFormField>(field).controller!.text, 'clave 123');
  });

  testWidgets(
    'un envío pendiente conserva la contraseña y deshabilita todos los botones',
    (tester) async {
      final auth = LoginAuthFake()..pending = Completer<void>();
      await showLogin(tester, auth);
      await enterValidCredentials(tester, password: 'clave con espacios ');
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pump();

      expect(auth.signInCalls, 1);
      expect(auth.submittedEmail, 'persona@example.com');
      expect(auth.submittedPassword, 'clave con espacios ');
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('login-submit')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(find.byKey(const ValueKey('login-mode-toggle')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('password-visibility')),
            )
            .onPressed,
        isNull,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      auth.pending!.complete();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('login-submit')))
            .onPressed,
        isNotNull,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'error de Firebase muestra texto seguro, conserva campos y permite reintentar',
    (tester) async {
      final auth = LoginAuthFake()
        ..failure = FirebaseAuthException(
          code: 'wrong-password',
          message: 'detalle privado',
        );
      await showLogin(tester, auth);
      await enterValidCredentials(tester);
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();

      expect(
        find.text('El correo o la contraseña no son correctos.'),
        findsOneWidget,
      );
      expect(find.textContaining('detalle privado'), findsNothing);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey('login-email')))
            .controller!
            .text,
        ' persona@example.com ',
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('login-submit')))
            .onPressed,
        isNotNull,
      );
      expect(auth.signInCalls, 1);
    },
  );

  testWidgets('cambiar a registro envía una sola solicitud de creación', (
    tester,
  ) async {
    final auth = LoginAuthFake();
    await showLogin(tester, auth);
    await tester.tap(find.byKey(const ValueKey('login-mode-toggle')));
    await tester.pump();
    await enterValidCredentials(tester);
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(auth.registerCalls, 1);
    expect(auth.signInCalls, 0);
    expect(auth.submittedPassword, 'clave123');
  });
}
