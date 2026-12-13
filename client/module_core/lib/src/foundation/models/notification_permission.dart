/// Whether the OS lets Sesori show notifications on this device, as the auth
/// server stores it. iOS provisional counts as [granted]; a permission the user
/// has not been asked for yet is [unknown].
enum NotificationPermission() {
  granted,
  denied,
  unknown,
}
