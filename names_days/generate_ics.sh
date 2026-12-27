#!/usr/bin/env bash
set -euo pipefail

export LC_ALL=C.UTF-8

source_file="$(dirname "$0")/names_days.json"
output_file="${1:-$(dirname "$0")/names_days.ics}"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"

fold_line() {
  local line="$1"
  local segment=""
  local segment_bytes=0
  local character character_bytes codepoint
  local i

  for ((i = 0; i < ${#line}; i++)); do
    character="${line:i:1}"
    printf -v codepoint '%d' "'$character"
    if ((codepoint < 128)); then
      character_bytes=1
    elif ((codepoint < 2048)); then
      character_bytes=2
    elif ((codepoint < 65536)); then
      character_bytes=3
    else
      character_bytes=4
    fi
    if ((segment_bytes + character_bytes > 75)); then
      if [[ "$segment" == *" " ]]; then
        segment="${segment% }"
        segment_bytes=$((segment_bytes - 1))
        printf '%s\r\n' "$segment"
        segment="  "
        segment_bytes=2
      else
        printf '%s\r\n' "$segment"
        segment=" "
        segment_bytes=1
      fi
    fi
    segment+="$character"
    segment_bytes=$((segment_bytes + character_bytes))
  done
  printf '%s\r\n' "$segment"
}

write_line() {
  fold_line "$1"
}

escape_text() {
  local text="$1"
  text="${text//\\/\\\\}"
  text="${text//;/\\;}"
  text="${text//,/\\,}"
  text="${text//$'\r\n'/\\n}"
  text="${text//$'\n'/\\n}"
  text="${text//$'\r'/\\n}"
  printf '%s' "$text"
}

{
  write_line "BEGIN:VCALENDAR"
  write_line "VERSION:2.0"
  write_line "PRODID:-//site-dev-badge//Meniny a sviatky SR//SK"
  write_line "CALSCALE:GREGORIAN"
  write_line "METHOD:PUBLISH"
  write_line "X-WR-CALNAME:Meniny a sviatky SR"

  while IFS= read -r -d '' month_name &&
    IFS= read -r -d '' date_key &&
    IFS= read -r -d '' summary &&
    IFS= read -r -d '' description; do
    case "$month_name" in
      januar) month=1 ;;
      februar) month=2 ;;
      marec) month=3 ;;
      april) month=4 ;;
      maj) month=5 ;;
      jun) month=6 ;;
      jul) month=7 ;;
      august) month=8 ;;
      september) month=9 ;;
      oktober) month=10 ;;
      november) month=11 ;;
      december) month=12 ;;
      *) printf 'Unknown month: %s\n' "$month_name" >&2; exit 1 ;;
    esac

    day="${date_key%%-*}"
    year=2027
    if [[ "$month" == 2 && "$day" == 29 ]]; then
      year=2028
    fi
    start="$(date -d "$year-$month-$day" +%Y%m%d)"
    end="$(date -d "$year-$month-$day + 1 day" +%Y%m%d)"

    summary="$(escape_text "$summary")"
    description="$(escape_text "$description")"
    write_line "BEGIN:VEVENT"
    write_line "UID:${date_key}@site-dev-badge"
    write_line "DTSTAMP:${stamp}"
    write_line "DTSTART;VALUE=DATE:${start}"
    write_line "DTEND;VALUE=DATE:${end}"
    write_line "RRULE:FREQ=YEARLY"
    write_line "SUMMARY:${summary}"
    if [[ -n "$description" ]]; then
      write_line "DESCRIPTION:${description}"
    fi
    write_line "END:VEVENT"
  done < <(
    jq -j '
      .month
      | to_entries[]
      | .key as $month
      | .value
      | to_entries[]
      | .key as $date
      | [$month, $date, (.value.h3 | join(" | ")), ((.value.p // []) | join("\n\n"))][]
      | ., "\u0000"
    ' "$source_file"
  )

  write_line "END:VCALENDAR"
} > "$output_file"
