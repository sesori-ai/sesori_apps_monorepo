/// The `schedule` and `time_zone` arguments the tasks and duties tools share,
/// so both read the same and parse alike, and the relative kind only duties
/// take.
library;

/// The fields each `schedule` kind reads, for a `SesoriToolArgumentParser`'s
/// `kindFields`.
const Map<String, List<String>> scheduleKindFields = {
  "once": ["at"],
  "daily": ["time"],
  "weekdays": ["time"],
  "weekly": ["days", "time"],
  "everyHours": ["hours", "start"],
};

const String scheduleDescription =
    'One of {"kind":"once","at":DATE_TIME}, {"kind":"daily","time":TIME}, {"kind":"weekdays","time":TIME} '
    '(Monday to Friday), {"kind":"weekly","days":["monday",...],"time":TIME} or '
    '{"kind":"everyHours","hours":1-12,"start":DATE_TIME}. TIME is {"hour":0-23,"minute":0-59}; DATE_TIME is '
    '{"year","month","day","hour","minute"}; both are wall-clock time in time_zone.';

/// Lists every kind's fields, not just `kind`: a strict-schema provider lets
/// the model send only listed properties. A kind ignores the others.
const Map<String, Object?> scheduleSchema = {
  "type": "object",
  "properties": {
    "kind": {"type": "string", "enum": _scheduleKinds},
    ..._scheduleProperties,
  },
  "required": ["kind"],
};

/// The `schedule` kind of a duty that fires once, some minutes from now.
const String relativeScheduleKind = "in";

/// [scheduleKindFields] plus the relative kind, for the duties tools.
const Map<String, List<String>> dutyScheduleKindFields = {
  relativeScheduleKind: ["minutes"],
  ...scheduleKindFields,
};

const String dutyScheduleDescription =
    '{"kind":"$relativeScheduleKind","minutes":1-10080} fires once that many minutes from now; for later than a '
    'week, use {"kind":"once","at":DATE_TIME}. Otherwise $scheduleDescription';

/// [scheduleSchema] plus the relative kind, for the duties tools.
const Map<String, Object?> dutyScheduleSchema = {
  "type": "object",
  "properties": {
    "kind": {
      "type": "string",
      "enum": [relativeScheduleKind, ..._scheduleKinds],
    },
    "minutes": {"type": "integer", "description": "$relativeScheduleKind: minutes from now, 1 to 10080 (a week)."},
    ..._scheduleProperties,
  },
  "required": ["kind"],
};

const List<String> _scheduleKinds = ["once", "daily", "weekdays", "weekly", "everyHours"];

const Map<String, Object?> _scheduleProperties = {
  "at": {..._localDateTimeSchema, "description": "once: when it runs."},
  "time": {..._timeOfDaySchema, "description": "daily, weekdays and weekly: the time of day."},
  "days": {
    "type": "array",
    "items": {
      "type": "string",
      "enum": ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"],
    },
    "description": "weekly: the days it runs.",
  },
  "hours": {"type": "integer", "description": "everyHours: 1 to 12 hours between runs."},
  "start": {..._localDateTimeSchema, "description": "everyHours: the first run."},
};

const Map<String, Object?> _timeOfDaySchema = {
  "type": "object",
  "properties": {
    "hour": {"type": "integer"},
    "minute": {"type": "integer"},
  },
  "required": ["hour", "minute"],
};

const Map<String, Object?> _localDateTimeSchema = {
  "type": "object",
  "properties": {
    "year": {"type": "integer"},
    "month": {"type": "integer"},
    "day": {"type": "integer"},
    "hour": {"type": "integer"},
    "minute": {"type": "integer"},
  },
  "required": ["year", "month", "day", "hour", "minute"],
};

const String timeZoneDescription = "An IANA time zone, such as Europe/Bucharest.";
