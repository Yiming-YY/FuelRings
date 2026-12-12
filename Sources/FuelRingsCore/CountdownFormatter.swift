import Foundation

public enum CountdownFormatter {
    public static func format(
        resetAt: Date,
        now: Date = Date(),
        language: ResolvedLanguage = .zhHans
    ) -> String {
        let delta = Int(resetAt.timeIntervalSince(now).rounded(.down))
        if delta <= 60 {
            switch language {
            case .zhHans: return "即将重置"
            case .en: return "Soon"
            case .ja: return "まもなく"
            }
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
            switch language {
            case .zhHans: return "即将重置"
            case .en: return "Soon"
            case .ja: return "まもなく"
            }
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

        let dateFormatter = DateFormatter()
        dateFormatter.calendar = cal
        dateFormatter.timeZone = timeZone
        dateFormatter.locale = Locale(identifier: "en_US_POSIX")
        dateFormatter.dateFormat = "M/d HH:mm"
        return dateFormatter.string(from: resetAt)
    }
}
