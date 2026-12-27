import json
from datetime import date, datetime, timezone
from pathlib import Path


ROOT = Path(__file__).parent
SOURCE = ROOT / "names_days.json"
OUTPUT = ROOT / "names_days.ics"
MONTHS = {
    "januar": 1,
    "februar": 2,
    "marec": 3,
    "april": 4,
    "maj": 5,
    "jun": 6,
    "jul": 7,
    "august": 8,
    "september": 9,
    "oktober": 10,
    "november": 11,
    "december": 12,
}
START_YEAR = 2027


def escape_text(value):
    return (
        value.replace("\\", "\\\\")
        .replace(";", "\\;")
        .replace(",", "\\,")
        .replace("\r\n", "\\n")
        .replace("\n", "\\n")
        .replace("\r", "\\n")
    )


def fold_line(line):
    folded = []
    current = ""
    current_bytes = 0
    for character in line:
        encoded = character.encode("utf-8")
        if current_bytes + len(encoded) > 75:
            folded.append(current)
            current = " "
            current_bytes = 1
        current += character
        current_bytes += len(encoded)
    folded.append(current)
    return "\r\n".join(folded)


def event_date(month, key):
    day = int(key.split("-", 1)[0])
    year = START_YEAR
    if month == 2 and day == 29:
        year += (4 - year % 4) % 4
    return date(year, month, day)


def main():
    data = json.loads(SOURCE.read_text(encoding="utf-8"))["month"]
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    lines = [
        "BEGIN:VCALENDAR",
        "VERSION:2.0",
        "PRODID:-//site-dev-badge//Meniny a sviatky SR//SK",
        "CALSCALE:GREGORIAN",
        "METHOD:PUBLISH",
        "X-WR-CALNAME:Meniny a sviatky SR",
    ]

    for month_name, days in data.items():
        month = MONTHS[month_name]
        for key, entry in days.items():
            start = event_date(month, key)
            end = date.fromordinal(start.toordinal() + 1)
            summary = " | ".join(entry["h3"])
            lines.extend(
                [
                    "BEGIN:VEVENT",
                    f"UID:{key}@site-dev-badge",
                    f"DTSTAMP:{stamp}",
                    f"DTSTART;VALUE=DATE:{start:%Y%m%d}",
                    f"DTEND;VALUE=DATE:{end:%Y%m%d}",
                    "RRULE:FREQ=YEARLY",
                    f"SUMMARY:{escape_text(summary)}",
                    "END:VEVENT",
                ]
            )

    lines.append("END:VCALENDAR")
    OUTPUT.write_bytes(
        ("\r\n".join(fold_line(line) for line in lines) + "\r\n").encode("utf-8")
    )


if __name__ == "__main__":
    main()
