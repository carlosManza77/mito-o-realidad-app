import 'dart:convert';
import 'package:flutter/widgets.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print('🚀 INICIANDO CARGA DE PREGUNTAS DE DESAFÍO');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final firestore = FirebaseFirestore.instance;

  final jsonString = await rootBundle.loadString(
    'assets/data/challenge_questions_100.json',
  );

  final List<dynamic> questions = jsonDecode(jsonString);

  for (final item in questions) {
    final question = Map<String, dynamic>.from(item);

    await firestore
        .collection('challenge_questions')
        .doc(question['id'])
        .set(question);

    print('Subida ${question['id']}');
  }

  print('✅ Todas las preguntas subidas');
}