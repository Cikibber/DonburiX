import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase project per build (`--dart-define=APP_ENV=...`):
/// `demo` = no Firebase (local demo data), `staging` = donburix-staging,
/// empty = ricebowltracker (production, shared with the sales tracker).
///
/// These keys identify the project; they are not secrets. Access is
/// controlled by Firestore rules in the ricebowltracker repo.
FirebaseOptions? firebaseOptionsFor(String appEnv) => switch (appEnv) {
  'demo' => null,
  'staging' => kIsWeb ? _stagingWeb : _stagingAndroid,
  _ => kIsWeb ? _productionWeb : _productionAndroid,
};

const _stagingAndroid = FirebaseOptions(
  apiKey: 'AIzaSyAAlhT_db4LUQGFhaLSCOwzaLQqNnwJHiw',
  appId: '1:740929895699:android:ace66fbf33d597b45d6ee6',
  messagingSenderId: '740929895699',
  projectId: 'donburix-staging',
  storageBucket: 'donburix-staging.firebasestorage.app',
);

const _stagingWeb = FirebaseOptions(
  apiKey: 'AIzaSyBRnDZ20hxVG58VhTOV8ru6JxabVVSOBko',
  appId: '1:740929895699:web:4167d21eddbc071b5d6ee6',
  messagingSenderId: '740929895699',
  projectId: 'donburix-staging',
  authDomain: 'donburix-staging.firebaseapp.com',
  storageBucket: 'donburix-staging.firebasestorage.app',
);

const _productionAndroid = FirebaseOptions(
  apiKey: 'AIzaSyBK0v2wpWS1j0R_ZSXKIah88nSEB8OHihM',
  appId: '1:484611207443:android:bc9842f190347a019beae6',
  messagingSenderId: '484611207443',
  projectId: 'ricebowltracker',
  storageBucket: 'ricebowltracker.firebasestorage.app',
);

const _productionWeb = FirebaseOptions(
  apiKey: 'AIzaSyCiy_L1nZCtixAKVj4yzd1CuJ1fzUilvgU',
  appId: '1:484611207443:web:c352a1dc89cba35e9beae6',
  messagingSenderId: '484611207443',
  projectId: 'ricebowltracker',
  authDomain: 'ricebowltracker.firebaseapp.com',
  storageBucket: 'ricebowltracker.firebasestorage.app',
);
