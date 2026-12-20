# The workout reminders as an iCalendar feed. A calendar app subscribes to it and does the notifying, so no push
# service, HTTPS or service worker is involved. One repeating event per workout day, at the user's reminder time, in
# floating time so it follows the phone's own clock and time zone.
class CalendarFeed
  BYDAY = { "monday" => "MO", "tuesday" => "TU", "wednesday" => "WE", "thursday" => "TH", "friday" => "FR",
            "saturday" => "SA", "sunday" => "SU" }.freeze
  DURATION = 45.minutes
  CRLF = "\r\n".freeze

  def initialize(user, url:, today: Time.zone.today, now: Time.current)
    @user = user
    @url = url
    @today = today
    @now = now
  end

  def to_ics
    lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Exercise//Workout reminders//EN", "CALSCALE:GREGORIAN",
             "METHOD:PUBLISH", "X-WR-CALNAME:Workouts", "REFRESH-INTERVAL;VALUE=DURATION:PT1H",
             "X-PUBLISHED-TTL:PT1H"]
    events.each { |event| lines.concat(event) } if @user.reminders?
    lines << "END:VCALENDAR"
    lines.flat_map { |line| fold(line) }.join(CRLF) + CRLF
  end

  private

  def events
    Routine::DAYS.filter_map { |day| event_for(day) }
  end

  def event_for(day)
    routines = Routine.joins(:routine_exercises).where(routine_exercises: { day_of_week: day }).distinct
                      .order(Arel.sql("LOWER(routines.name)")).to_a
    return if routines.empty?

    start = starts_on(day)
    ["BEGIN:VEVENT", "UID:workout-#{day}@exercise", "DTSTAMP:#{@now.utc.strftime('%Y%m%dT%H%M%SZ')}",
     "DTSTART:#{start.strftime('%Y%m%dT%H%M%S')}", "DTEND:#{(start + DURATION).strftime('%Y%m%dT%H%M%S')}",
     "RRULE:FREQ=WEEKLY;BYDAY=#{BYDAY.fetch(day)}",
     "SUMMARY:#{escape("Workout: #{routines.map(&:name).to_sentence}")}",
     "DESCRIPTION:#{escape(description(routines, day))}", "URL:#{@url}", "TRANSP:TRANSPARENT",
     "BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:#{escape('Time for your workout')}", "TRIGGER:PT0M", "END:VALARM",
     "END:VEVENT"]
  end

  def description(routines, day)
    routines.map do |routine|
      items = routine.scheduled_on(day).map { |i| "#{i.exercise.name} #{i.sets} × #{i.reps} #{i.rep_unit}" }
      ([routine.name] + items).join("\n")
    end.join("\n\n")
  end

  # The first date on or after today that falls on that weekday, at the reminder time.
  def starts_on(day)
    wanted = Date::DAYNAMES.index(day.capitalize)
    date = @today + ((wanted - @today.wday) % 7)
    hour, minute = @user.reminder_time.split(":").map(&:to_i)
    Time.utc(date.year, date.month, date.day, hour, minute)
  end

  def escape(text)
    text.to_s.gsub("\\", "\\\\\\\\").gsub(";", "\\;").gsub(",", "\\,").gsub("\r\n", "\n").gsub("\n", "\\n")
  end

  # Lines are folded at 75 bytes, never in the middle of a character.
  def fold(line)
    return [line] if line.bytesize <= 75

    parts = []
    current = +""
    line.each_char do |char|
      limit = parts.empty? ? 75 : 74
      if current.bytesize + char.bytesize > limit
        parts << current
        current = +""
      end
      current << char
    end
    parts << current
    parts.each_with_index.map { |part, i| i.zero? ? part : " #{part}" }
  end
end
