/// A settled row's place in the newest-first settled order: when it settled,
/// then its id to break ties.
typedef SettledKey = ({int settledAt, String id});
