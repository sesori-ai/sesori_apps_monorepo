/// The languages the device is set to, most preferred first, without regions, such as `ro`.
///
/// They go out with a recording and are kept nowhere: never log or store them.
abstract interface class DeviceLanguages() {
  List<String> get languageCodes;
}
