class Session {
  static int? currentUserId;
  static String? currentUserRole;
  static String? currentUserEmail;

  static void clear() {
    currentUserId = null;
    currentUserRole = null;
    currentUserEmail = null;
  }
}

