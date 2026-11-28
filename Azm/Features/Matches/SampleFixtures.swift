import Foundation

/// Shown only until the database is connected, and labelled as sample data on the page.
enum SampleFixtures {
    static func make() -> [Match] {
        let cal = Calendar.gregorian
        let today = cal.startOfDay(for: .now)

        func at(_ dayOffset: Int, _ hour: Int, _ minute: Int) -> Date {
            let d = cal.date(byAdding: .day, value: dayOffset, to: today)!
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: d)!
        }

        var id = 0
        func m(_ league: League, _ home: String, _ away: String, _ kickoff: Date,
               _ status: Match.Status = .scheduled, _ hs: Int? = nil, _ aws: Int? = nil, minute: Int? = nil) -> Match {
            id += 1
            return Match(id: id, league: league, homeTeam: home, awayTeam: away, homeLogo: nil, awayLogo: nil,
                         kickoff: kickoff, status: status, homeScore: hs, awayScore: aws, minute: minute,
                         round: nil, venue: nil)
        }

        return [
            m(.rsl, T("الحزم", "Al Hazem"), T("النصر", "Al Nassr"), at(0, 15, 15), .finished, 0, 2),
            m(.rsl, T("الاتفاق", "Al Ettifaq"), T("الهلال", "Al Hilal"), at(0, 17, 20), .live, 1, 1, minute: 64),
            m(.rsl, T("الأهلي", "Al Ahli"), T("التعاون", "Al Taawoun"), at(0, 20, 30)),
            m(.laliga, T("ريال بيتيس", "Real Betis"), T("رايو فاييكانو", "Rayo Vallecano"), at(0, 16, 0)),
            m(.laliga, T("مالقا", "Málaga"), T("أتلتيك بلباو", "Athletic Club"), at(0, 18, 15)),
            m(.laliga, T("إلتشي", "Elche"), T("أتلتيكو مدريد", "Atlético Madrid"), at(0, 20, 30)),
            m(.laliga, T("ريال مدريد", "Real Madrid"), T("ألافيس", "Alavés"), at(0, 23, 0)),
            m(.epl, T("أرسنال", "Arsenal"), T("تشيلسي", "Chelsea"), at(1, 19, 30)),
            m(.epl, T("ليفربول", "Liverpool"), T("مانشستر سيتي", "Man City"), at(1, 22, 0)),
            m(.ucl, T("برشلونة", "Barcelona"), T("بايرن ميونخ", "Bayern"), at(3, 23, 0)),
            m(.ucl, T("باريس سان جيرمان", "PSG"), T("إنتر", "Inter"), at(3, 23, 0)),
        ]
    }
}
