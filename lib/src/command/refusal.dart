final class CommandRefusal implements Exception {
  const CommandRefusal(this.message);

  final String message;
}
