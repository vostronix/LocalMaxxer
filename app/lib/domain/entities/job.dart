enum JobKind { agent, image }

enum JobStatus { done, error, stopped }

enum ScheduleKind { daily, interval, monthly, once }

enum IntervalUnit {
  minutes(Duration(minutes: 1)),
  hours(Duration(hours: 1)),
  days(Duration(days: 1));

  const IntervalUnit(this.duration);

  final Duration duration;
}

/// When a job runs.
final class Schedule {
  const Schedule({
    this.kind = ScheduleKind.daily,
    this.minuteOfDay = 7 * 60,
    this.weekdays = const {},
    this.every = 1,
    this.unit = IntervalUnit.hours,
    this.dayOfMonth = 1,
    this.at,
  });

  factory Schedule.fromJson(Map<String, Object?> json) => Schedule(
    kind: ScheduleKind.values.asNameMap()[json['kind']] ?? ScheduleKind.daily,
    minuteOfDay: (json['minuteOfDay'] as num?)?.toInt() ?? 7 * 60,
    weekdays: {...?(json['weekdays'] as List?)?.cast<int>()},
    every: (json['every'] as num?)?.toInt() ?? 1,
    unit: IntervalUnit.values.asNameMap()[json['unit']] ?? IntervalUnit.hours,
    dayOfMonth: (json['dayOfMonth'] as num?)?.toInt() ?? 1,
    at: json['at'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((json['at']! as num).toInt()),
  );

  final ScheduleKind kind;
  final int minuteOfDay;

  /// [DateTime.monday] to [DateTime.sunday]. Empty means every day.
  final Set<int> weekdays;
  final int every;
  final IntervalUnit unit;
  final int dayOfMonth;
  final DateTime? at;

  /// The first time after [from] this schedule is due.
  DateTime? next(DateTime from) {
    final hour = minuteOfDay ~/ 60;
    final minute = minuteOfDay % 60;
    switch (kind) {
      case ScheduleKind.once:
        return at;
      case ScheduleKind.interval:
        return from.add(unit.duration * (every < 1 ? 1 : every));
      case ScheduleKind.daily:
        for (var i = 0; i < 9; i++) {
          final day = DateTime(
            from.year,
            from.month,
            from.day + i,
            hour,
            minute,
          );
          if (weekdays.isNotEmpty && !weekdays.contains(day.weekday)) continue;
          if (day.isAfter(from)) return day;
        }
        return null;
      case ScheduleKind.monthly:
        for (var i = 0; i < 14; i++) {
          final last = DateTime(from.year, from.month + i + 1, 0).day;
          final day = dayOfMonth > last ? last : dayOfMonth;
          final date = DateTime(from.year, from.month + i, day, hour, minute);
          if (date.isAfter(from)) return date;
        }
        return null;
    }
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'minuteOfDay': minuteOfDay,
    'weekdays': weekdays.toList(),
    'every': every,
    'unit': unit.name,
    'dayOfMonth': dayOfMonth,
    'at': at?.millisecondsSinceEpoch,
  };

  Schedule copyWith({
    ScheduleKind? kind,
    int? minuteOfDay,
    Set<int>? weekdays,
    int? every,
    IntervalUnit? unit,
    int? dayOfMonth,
    DateTime? at,
  }) => Schedule(
    kind: kind ?? this.kind,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    weekdays: weekdays ?? this.weekdays,
    every: every ?? this.every,
    unit: unit ?? this.unit,
    dayOfMonth: dayOfMonth ?? this.dayOfMonth,
    at: at ?? this.at,
  );
}

/// A task the AI does by itself on a [Schedule].
final class Job {
  const Job({
    required this.id,
    required this.createdAt,
    this.name = '',
    this.prompt = '',
    this.kind = JobKind.agent,
    this.folder,
    this.isEnabled = false,
    this.askBeforeActions = true,
    this.schedule = const Schedule(),
    this.lastRunAt,
    this.lastStatus,
    this.runIds = const [],
  });

  factory Job.fromJson(Map<String, Object?> json) {
    DateTime? date(String key) => json[key] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch((json[key]! as num).toInt());
    return Job(
      id: json['id']! as String,
      createdAt: date('createdAt') ?? DateTime.now(),
      name: json['name'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      kind: JobKind.values.asNameMap()[json['kind']] ?? JobKind.agent,
      folder: json['folder'] as String?,
      isEnabled: json['isEnabled'] == true,
      askBeforeActions: json['askBeforeActions'] != false,
      schedule: Schedule.fromJson(
        (json['schedule'] as Map?)?.cast() ?? const {},
      ),
      lastRunAt: date('lastRunAt'),
      lastStatus: JobStatus.values.asNameMap()[json['lastStatus']],
      runIds: (json['runIds'] as List?)?.cast<String>() ?? const [],
    );
  }

  final String id;
  final DateTime createdAt;
  final String name;
  final String prompt;
  final JobKind kind;
  final String? folder;
  final bool isEnabled;
  final bool askBeforeActions;
  final Schedule schedule;
  final DateTime? lastRunAt;
  final JobStatus? lastStatus;

  /// Chats of past runs, newest first.
  final List<String> runIds;

  /// A run missed by more than this, e.g. because the app was closed, is
  /// skipped instead of caught up.
  static const catchUp = Duration(hours: 6);

  /// When the job runs next, or `null` when it won't.
  DateTime? nextRun(DateTime now) {
    if (!isEnabled || prompt.trim().isEmpty) return null;
    if (schedule.kind == ScheduleKind.once) {
      return lastRunAt == null ? schedule.at : null;
    }
    final next = schedule.next(lastRunAt ?? createdAt);
    if (next != null && next.isBefore(now.subtract(catchUp))) {
      return schedule.next(now);
    }
    return next;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'name': name,
    'prompt': prompt,
    'kind': kind.name,
    'folder': folder,
    'isEnabled': isEnabled,
    'askBeforeActions': askBeforeActions,
    'schedule': schedule.toJson(),
    'lastRunAt': lastRunAt?.millisecondsSinceEpoch,
    'lastStatus': lastStatus?.name,
    'runIds': runIds,
  };

  Job copyWith({
    DateTime? createdAt,
    String? name,
    String? prompt,
    JobKind? kind,
    String? folder,
    bool? isEnabled,
    bool? askBeforeActions,
    Schedule? schedule,
    DateTime? lastRunAt,
    JobStatus? lastStatus,
    List<String>? runIds,
  }) => Job(
    id: id,
    createdAt: createdAt ?? this.createdAt,
    name: name ?? this.name,
    prompt: prompt ?? this.prompt,
    kind: kind ?? this.kind,
    folder: folder ?? this.folder,
    isEnabled: isEnabled ?? this.isEnabled,
    askBeforeActions: askBeforeActions ?? this.askBeforeActions,
    schedule: schedule ?? this.schedule,
    lastRunAt: lastRunAt ?? this.lastRunAt,
    lastStatus: lastStatus ?? this.lastStatus,
    runIds: runIds ?? this.runIds,
  );
}
