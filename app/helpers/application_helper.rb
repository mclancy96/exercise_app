module ApplicationHelper
  # Inline stroke icons (24px grid). Self-contained: no icon font or kit to load, so they also work offline.
  ICONS = {
    "calendar-day" => '<rect x="3" y="4" width="18" height="17" rx="2"/><path d="M8 2v4M16 2v4M3 10h18"/>' \
                      '<circle cx="12" cy="15" r="1.5"/>',
    "chevron-up" => '<path d="m18 15-6-6-6 6"/>',
    "chevron-down" => '<path d="m6 9 6 6 6-6"/>',
    "chevron-left" => '<path d="m15 18-6-6 6-6"/>',
    "chevron-right" => '<path d="m9 18 6-6-6-6"/>',
    "couch" => '<path d="M4 11V8a3 3 0 0 1 3-3h10a3 3 0 0 1 3 3v3"/>' \
               '<path d="M2 14a2 2 0 0 1 4 0v1h12v-1a2 2 0 0 1 4 0v4H2z"/><path d="M5 18v2M19 18v2"/>',
    "dumbbell" => '<path d="M6 7v10M18 7v10M3 9.5v5M21 9.5v5M6 12h12"/>',
    "list-check" => '<path d="m3 6 1.5 1.5L7 5M3 12l1.5 1.5L7 11M3 18l1.5 1.5L7 17"/>' \
                    '<path d="M11 6h10M11 12h10M11 18h10"/>',
    "pen" => '<path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/>',
    "play" => '<path d="M7 4.5v15l12-7.5z" fill="currentColor"/>',
    "plus" => '<path d="M12 5v14M5 12h14"/>',
    "right-from-bracket" => '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>',
    "trash" => '<path d="M3 6h18M8 6V4a1 1 0 0 1 1-1h6a1 1 0 0 1 1 1v2"/>' \
               '<path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6M10 11v6M14 11v6"/>',
    "user" => '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
    "users" => '<circle cx="9" cy="8" r="3.5"/><path d="M2 21a7 7 0 0 1 14 0"/>' \
               '<path d="M16 4.5a3.5 3.5 0 0 1 0 7M18 14a7 7 0 0 1 4 7"/>',
    "xmark" => '<path d="M18 6 6 18M6 6l12 12"/>'
  }.freeze

  def icon(name, classname: nil, **)
    body = ICONS.fetch(name.to_s) { raise ArgumentError, "unknown icon #{name}" }
    tag.svg(body.html_safe, class: ["icon", classname].compact.join(" "), viewBox: "0 0 24 24", fill: "none",
                            stroke: "currentColor", "stroke-width": 2, "stroke-linecap": "round",
                            "stroke-linejoin": "round", aria: { hidden: true }, focusable: "false")
  end

  def nav_link_active?(section)
    case section
    when :today then %w[home workouts].include?(controller_name)
    when :routines then %w[routines routine_exercises].include?(controller_name)
    when :exercises then controller_name == "exercises"
    when :me then %w[accounts users].include?(controller_name)
    end
  end

  def day_label(day, short: false)
    name = day.to_s.titleize
    short ? name.first(3) : name
  end

  # "3 × 12 reps", "3 × 30 seconds", "2 × 10 reps/side"
  def prescription(routine_exercise)
    unit = routine_exercise.rep_unit.to_s
    "#{routine_exercise.sets} × #{routine_exercise.reps} #{unit}#{'/side' if routine_exercise.per_side}".squish
  end

  # Only http(s) pictures are shown; anything else falls back to the placeholder.
  def exercise_image_url(exercise)
    url = exercise&.url.to_s.strip
    url if url.match?(%r{\Ahttps?://}i)
  end

  def exercise_thumb(exercise, size: :sm)
    classes = "thumb thumb-#{size}"
    letter = exercise.name.to_s.first.to_s.upcase
    if (url = exercise_image_url(exercise))
      image_tag(url, alt: "", class: classes, loading: "lazy", referrerpolicy: "no-referrer",
                     data: { controller: "thumb", action: "error->thumb#fail", letter: letter })
    else
      tag.span(letter, class: "#{classes} thumb-empty", aria: { hidden: true })
    end
  end

  def page_header(title, subtitle: nil, back: nil, &actions)
    render "shared/page_header", title: title, subtitle: subtitle, back: back, actions: actions
  end

  # 2820 seconds -> "47 min", 5400 -> "1 h 30 min", 20 -> "<1 min"
  def duration_label(seconds)
    return "—" unless seconds

    minutes = (seconds / 60.0).round
    return "<1 min" if minutes.zero?

    hours, mins = minutes.divmod(60)
    hours.positive? ? ["#{hours} h", ("#{mins} min" if mins.positive?)].compact.join(" ") : "#{mins} min"
  end

  def week_heading(monday)
    this = Time.zone.today.beginning_of_week
    return "This week" if monday == this
    return "Last week" if monday == this - 7

    "#{monday.strftime('%b %-d')} – #{(monday + 6).strftime('%b %-d')}"
  end

  def pluralize_sets(count) = pluralize(count, "set")
end
