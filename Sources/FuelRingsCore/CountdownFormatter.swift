import Foundation

public enum CountdownFormatter {
    public static func soonText(language: ResolvedLanguage = .zhHans) -> String {
        switch language {
        case .zhHans: return "即将重置"
        case .en: return "Soon"
        case .ja: return "まもなく"
        }
    }

    public static func format(
        resetAt: Date,
        now: Date = Date(),
        language: ResolvedLanguage = .zhHans
    ) -> String {
        let delta = Int(resetAt.timeIntervalSince(now).rounded(.down))
        if delta <= 60 {
            return soonText(language: language)
        }
        if delta < 3600 {
            let minutes = delta / 60
            switch language {
            case .zhHans: return "\(minutes)分后"
            case .en: return "\(minutes)m"
            case .ja: return "\(minutes)分後"
            }
        }
        if delta < 86400 {
            let hours = delta / 3600
            let minutes = (delta % 3600) / 60
            switch language {
            case .zhHans:
                return minutes == 0 ? "\(hours)时后" : "\(hours)时\(minutes)分后"
            case .en:
                return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)m"
            case .ja:
                return minutes == 0 ? "\(hours)時間後" : "\(hours)時間\(minutes)分後"
            }
        }
        let days = delta / 86400
        let hours = (delta % 86400) / 3600
        switch language {
        case .zhHans:
            return hours == 0 ? "\(days)天后" : "\(days)天\(hours)时后"
        case .en:
            return hours == 0 ? "\(days)d" : "\(days)d \(hours)h"
        case .ja:
            return hours == 0 ? "\(days)日後" : "\(days)日\(hours)時間後"
        }
    }

    public static func formatCompact(
        resetAt: Date,
        now: Date = Date(),
        language: ResolvedLanguage = .zhHans
    ) -> String {
        let delta = Int(resetAt.timeIntervalSince(now).rounded(.down))
        if delta <= 60 {
            return soonText(language: language)
        }
        if delta < 3600 {
            let minutes = delta / 60
            switch language {
            case .zhHans, .ja: return "\(minutes)分"
            case .en: return "\(minutes)m"
            }
        }
        if delta < 86400 {
            let hours = delta / 3600
            let minutes = (delta % 3600) / 60
            switch language {
            case .zhHans:
                return minutes == 0 ? "\(hours)时" : "\(hours)时\(minutes)分"
            case .en:
                return minutes == 0 ? "\(hours)h" : "\(hours)h\(minutes)m"
            case .ja:
                return minutes == 0 ? "\(hours)時間" : "\(hours)時間\(minutes)分"
            }
        }
        let days = delta / 86400
        let hours = (delta % 86400) / 3600
        switch language {
        case .zhHans:
            return hours == 0 ? "\(days)天" : "\(days)天\(hours)时"
        case .en:
            return hours == 0 ? "\(days)d" : "\(days)d\(hours)h"
        case .ja:
            return hours == 0 ? "\(days)日" : "\(days)日\(hours)時間"
        }
    }

    public static func formatExactResetTime(
        resetAt: Date,
        now: Date = Date(),
        calendar: Calendar = .current,
        timeZone: TimeZone = .current,
        language: ResolvedLanguage = .zhHans
    ) -> String {
        var cal = calendar
        cal.timeZone = timeZone

        let timeFormatter = DateFormatter()
        timeFormatter.calendar = cal
        timeFormatter.timeZone = timeZone
        timeFormatter.locale = Locale(identifier: "en_US_POSIX")
        timeFormatter.dateFormat = "HH:mm"
        let hhmm = timeFormatter.string(from: resetAt)

        if cal.isDate(resetAt, inSameDayAs: now) {
            switch language {
            case .zhHans, .ja: return "今日 \(hhmm)"
            case .en: return "Today \(hhmm)"
            }
        }
        if let tomorrow = cal.date(byAdding: .day, value: 1, to: now),
           cal.isDate(resetAt, inSameDayAs: tomorrow) {
            switch language {
            case .zhHans, .ja: return "明日 \(hhmm)"
            case .en: return "Tomorrow \(hhmm)"
            }
        }

        let dateFormatter = makePOSIXFormatter(dateFormat: "M/d HH:mm", calendar: cal, timeZone: timeZone)
        return dateFormatter.string(from: resetAt)
    }

    public static func formatWidgetResetTime(
        resetAt: Date,
        now: Date = Date(),
        mode: ResetTimeDisplayMode,
        compactCountdown: Bool,
        calendar: Calendar = .current,
        timeZone: TimeZone = .current,
        language: ResolvedLanguage = .zhHans
    ) -> String {
        switch mode {
        case .countdown:
            return compactCountdown
                ? formatCompact(resetAt: resetAt, now: now, language: language)
                : format(resetAt: resetAt, now: now, language: language)
        case .weekday:
            if resetAt <= now {
                return soonText(language: language)
            }
            var cal = calendar
            cal.timeZone = timeZone
            let hhmm = makePOSIXFormatter(dateFormat: "HH:mm", calendar: cal, timeZone: timeZone).string(from: resetAt)
            if cal.isDate(resetAt, inSameDayAs: now) {
                return hhmm
            }
            let weekday = shortWeekdayLabel(for: resetAt, calendar: cal, language: language)
            return "\(weekday) \(hhmm)"
        case .date:
            if resetAt <= now {
                return soonText(language: language)
            }
            var cal = calendar
            cal.timeZone = timeZone
            let formatString = cal.isDate(resetAt, inSameDayAs: now) ? "HH:mm" : "M/d HH:mm"
            return makePOSIXFormatter(dateFormat: formatString, calendar: cal, timeZone: timeZone).string(from: resetAt)
        }
    }

    public static func formatPopoverResetLine(
        resetAt: Date,
        now: Date = Date(),
        mode: ResetTimeDisplayMode,
        calendar: Calendar = .current,
        timeZone: TimeZone = .current,
        language: ResolvedLanguage = .zhHans
    ) -> String {
        if resetAt <= now {
            return soonText(language: language)
        }

        let exact: String
        if mode == .weekday {
            var cal = calendar
            cal.timeZone = timeZone
            let hhmm = makePOSIXFormatter(dateFormat: "HH:mm", calendar: cal, timeZone: timeZone).string(from: resetAt)
            if cal.isDate(resetAt, inSameDayAs: now) {
                switch language {
                case .zhHans, .ja: exact = "今日 \(hhmm)"
                case .en: exact = "Today \(hhmm)"
                }
            } else {
                let weekday = shortWeekdayLabel(for: resetAt, calendar: cal, language: language)
                exact = "\(weekday) \(hhmm)"
            }
        } else {
            exact = formatExactResetTime(
                resetAt: resetAt,
                now: now,
                calendar: calendar,
                timeZone: timeZone,
                language: language
            )
        }

        let suffix = L10n.string(.resetSuffix, language: language)
        switch language {
        case .zhHans, .ja:
            return "\(exact) \(suffix)"
        case .en:
            return "\(suffix) \(exact)"
        }
    }

    private static func makePOSIXFormatter(
        dateFormat: String,
        calendar: Calendar,
        timeZone: TimeZone
    ) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = dateFormat
        return formatter
    }

    private static func shortWeekdayLabel(
        for date: Date,
        calendar: Calendar,
        language: ResolvedLanguage
    ) -> String {
        let weekdayIndex = calendar.component(.weekday, from: date) - 1
        let labels: [String]
        switch language {
        case .zhHans:
            labels = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        case .en:
            labels = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        case .ja:
            labels = ["日", "月", "火", "水", "木", "金", "土"]
        }
        guard weekdayIndex >= 0 && weekdayIndex < labels.count else {
            return ""
        }
        return labels[weekdayIndex]
    }
}
