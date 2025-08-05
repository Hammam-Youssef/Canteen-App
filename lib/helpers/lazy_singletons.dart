import 'session.dart';

/// LazySingletons class to manage lazy-loaded singletons
class LazySingletons {
  LazySingletons._privateConstructor();

  static final LazySingletons instance = LazySingletons._privateConstructor();

  /// Lazy singleton for Session
  late final Session session = Session.shared;
}