import Foundation
import Testing
@testable import CoreKit

private func calendar(_ identifier: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: identifier)!
    return calendar
}

private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 9, in calendar: Calendar) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

private func event(
    on day: (Int, Int, Int),
    kind: EventKind = .countdown,
    repeatYearly: Bool = false,
    createdAt: Date? = nil,
    calendar: Calendar
) -> EventSnapshot {
    let local = date(day.0, day.1, day.2, in: calendar)
    return EventSnapshot(
        title: "Test",
        emoji: "✨",
        targetDate: CalendarDay.storageDate(for: local, calendar: calendar),
        kind: kind,
        accentHex: AccentOption.coral.hex,
        repeatYearly: repeatYearly,
        createdAt: createdAt ?? local
    )
}

@Suite("Countdown engine")
struct CountdownEngineTests {
    let tokyo = calendar("Asia/Tokyo")
    let losAngeles = calendar("America/Los_Angeles")

    @Test func remainingDaysCountsCalendarDays() {
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        let now = date(2027, 4, 1, hour: 23, in: tokyo)
        #expect(wedding.phase(now: now, calendar: tokyo) == .upcoming(days: 45))
    }

    @Test func dayIsStableWhenTravellingAcrossTimeZones() {
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        let laMorning = date(2027, 4, 1, hour: 8, in: losAngeles)
        #expect(wedding.targetDay(calendar: losAngeles) == date(2027, 5, 16, hour: 0, in: losAngeles))
        #expect(wedding.phase(now: laMorning, calendar: losAngeles) == .upcoming(days: 45))
    }

    @Test func dayOfEventIsToday() {
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        let lateThatDay = date(2027, 5, 16, hour: 23, in: tokyo)
        #expect(wedding.phase(now: lateThatDay, calendar: tokyo) == .today)
        #expect(wedding.isMilestoneDay(now: lateThatDay, calendar: tokyo))
    }

    @Test func oneOffEventsReportDaysPassed() {
        let party = event(on: (2026, 12, 20), calendar: tokyo)
        let now = date(2026, 12, 23, in: tokyo)
        #expect(party.phase(now: now, calendar: tokyo) == .passed(days: 3))
    }

    @Test func yearlyEventsRollToNextYear() {
        let birthday = event(on: (1990, 3, 10), repeatYearly: true, calendar: tokyo)
        let now = date(2026, 12, 23, in: tokyo)
        #expect(birthday.nextOccurrence(now: now, calendar: tokyo) == date(2027, 3, 10, hour: 0, in: tokyo))
        #expect(birthday.phase(now: now, calendar: tokyo) == .upcoming(days: 77))
    }

    @Test func yearlyEventOnItsDayIsToday() {
        let birthday = event(on: (1990, 12, 23), repeatYearly: true, calendar: tokyo)
        let now = date(2026, 12, 23, hour: 20, in: tokyo)
        #expect(birthday.phase(now: now, calendar: tokyo) == .today)
    }

    @Test func leapDayFallsBackToFebruary28InCommonYears() {
        let leapling = event(on: (2024, 2, 29), repeatYearly: true, calendar: tokyo)
        let now = date(2026, 12, 23, in: tokyo)
        #expect(leapling.nextOccurrence(now: now, calendar: tokyo) == date(2027, 2, 28, hour: 0, in: tokyo))
    }

    @Test func leapDayKeepsFebruary29InLeapYears() {
        let leapling = event(on: (2024, 2, 29), repeatYearly: true, calendar: tokyo)
        let now = date(2027, 12, 1, in: tokyo)
        #expect(leapling.nextOccurrence(now: now, calendar: tokyo) == date(2028, 2, 29, hour: 0, in: tokyo))
    }

    @Test func countupCountsDaysSinceStart() {
        let together = event(on: (2024, 9, 1), kind: .countup, calendar: tokyo)
        let now = date(2024, 12, 10, in: tokyo)
        #expect(together.phase(now: now, calendar: tokyo) == .counting(days: 100))
    }

    @Test func countupStartingInFutureIsUpcoming() {
        let job = event(on: (2027, 1, 4), kind: .countup, calendar: tokyo)
        let now = date(2026, 12, 23, in: tokyo)
        #expect(job.phase(now: now, calendar: tokyo) == .upcoming(days: 12))
    }

    @Test func progressIsClamped() {
        let created = date(2027, 1, 1, hour: 0, in: tokyo)
        let trip = event(on: (2027, 1, 11), createdAt: created, calendar: tokyo)
        #expect(trip.progress(now: date(2027, 1, 6, hour: 0, in: tokyo), calendar: tokyo) == 0.5)
        #expect(trip.progress(now: date(2026, 12, 1, in: tokyo), calendar: tokyo) == 0)
    }

    @Test func displayOrderPutsCountupsLast() {
        let now = date(2026, 12, 23, in: tokyo)
        let far = event(on: (2027, 6, 14), calendar: tokyo)
        let near = event(on: (2027, 1, 5), calendar: tokyo)
        let since = event(on: (2023, 9, 6), kind: .countup, calendar: tokyo)
        let today = event(on: (2026, 12, 23), calendar: tokyo)
        let sorted = [since, far, near, today].sortedForDisplay(now: now, calendar: tokyo)
        #expect(sorted.map(\.targetDate) == [today, near, far, since].map(\.targetDate))
    }
}

@Suite("Milestones")
struct MilestoneTests {
    let tokyo = calendar("Asia/Tokyo")

    @Test func hundredthDayIsReturnedOnTheDay() {
        let together = event(on: (2024, 9, 1), kind: .countup, calendar: tokyo)
        let hundredthDay = date(2024, 12, 10, hour: 21, in: tokyo)
        let milestone = together.upcomingMilestone(now: hundredthDay, calendar: tokyo)
        #expect(milestone?.day == 100)
        #expect(together.isMilestoneDay(now: hundredthDay, calendar: tokyo))
    }

    @Test func upcomingMilestoneSkipsPassedOnes() {
        let together = event(on: (2024, 9, 1), kind: .countup, calendar: tokyo)
        let now = date(2024, 12, 11, in: tokyo)
        #expect(together.upcomingMilestone(now: now, calendar: tokyo)?.day == 200)
        #expect(!together.isMilestoneDay(now: now, calendar: tokyo))
    }

    @Test func countdownAxisMatchesDesign() {
        let created = date(2026, 12, 1, in: tokyo)
        let wedding = event(on: (2027, 5, 16), createdAt: created, calendar: tokyo)
        let now = date(2027, 4, 1, in: tokyo)
        let axis = wedding.milestoneAxis(now: now, calendar: tokyo)
        #expect(axis.map(\.value) == [100, 50, 30, 7, 1, 0])
        #expect(axis.map(\.state) == [.reached, .reached, .next, .pending, .pending, .pending])
        #expect(axis.last?.isFinale == true)
        #expect(axis.last?.date == date(2027, 5, 16, hour: 0, in: tokyo))
    }

    @Test func countdownAxisSkipsMarksBeforeCreation() {
        let created = date(2027, 5, 1, in: tokyo)
        let wedding = event(on: (2027, 5, 16), createdAt: created, calendar: tokyo)
        let axis = wedding.milestoneAxis(now: created, calendar: tokyo)
        #expect(axis.map(\.value) == [7, 1, 0])
    }

    @Test func countupAxisMarksReachedDays() {
        let together = event(on: (2024, 9, 1), kind: .countup, calendar: tokyo)
        let now = date(2025, 9, 1, in: tokyo)
        let axis = together.milestoneAxis(now: now, calendar: tokyo)
        #expect(axis.map(\.value) == [100, 200, 300, 365, 500, 1000])
        #expect(axis.prefix(4).allSatisfy { $0.state == .reached })
        #expect(axis[4].state == .next)
        #expect(axis[5].state == .pending)
    }

    @Test func countupMilestonesContinueEvery500Days() {
        #expect(Milestones.countupSequence(through: 1204).suffix(2) == [1000, 1500])
        #expect(Milestones.nextCountup(after: 1204) == 1500)
        #expect(Milestones.isCountupMilestone(2500))
        #expect(!Milestones.isCountupMilestone(1204))
    }

    @Test func longRunningCountupShowsNextMilestoneAndAnniversary() {
        let together = event(on: (2023, 9, 1), kind: .countup, calendar: tokyo)
        let now = date(2026, 12, 18, in: tokyo)
        #expect(together.phase(now: now, calendar: tokyo) == .counting(days: 1204))
        #expect(together.upcomingMilestone(now: now, calendar: tokyo)?.day == 1500)
        #expect(together.lastReachedMilestone(now: now, calendar: tokyo) == 1000)
        let anniversary = together.nextAnniversary(now: now, calendar: tokyo)
        #expect(anniversary?.number == 4)
        #expect(anniversary?.date == date(2027, 9, 1, hour: 0, in: tokyo))
    }

    @Test func anniversaryIsAMilestoneDay() {
        let together = event(on: (2023, 9, 1), kind: .countup, calendar: tokyo)
        let anniversary = date(2025, 9, 1, hour: 20, in: tokyo)
        #expect(together.isAnniversary(now: anniversary, calendar: tokyo))
        #expect(together.isMilestoneDay(now: anniversary, calendar: tokyo))
    }
}

@Suite("Day clock and analogies")
struct DayClockTests {
    let tokyo = calendar("Asia/Tokyo")

    @Test func clockShowsTimeLeftTodayNotTotalHours() {
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        let now = tokyo.date(from: DateComponents(year: 2027, month: 4, day: 1, hour: 14, minute: 19, second: 1))!
        let clock = wedding.todayClock(now: now, calendar: tokyo)
        #expect(clock?.parts == ClockParts(totalSeconds: 9 * 3600 + 40 * 60 + 59))
        #expect(clock?.parts.formatted == "09:40:59")
        #expect(clock?.countsDown == true)
    }

    @Test func clockIsHiddenOnDDay() {
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        #expect(wedding.todayClock(now: date(2027, 5, 16, in: tokyo), calendar: tokyo) == nil)
    }

    @Test func analogyCountsWeekendsAndFullMoons() {
        // Thursday 2027-04-01 → Sunday 2027-05-16: Saturdays Apr 3 … May 15; full moons Apr 20 and May 20.
        let wedding = event(on: (2027, 5, 16), calendar: tokyo)
        let analogy = wedding.lifeAnalogy(now: date(2027, 4, 1, in: tokyo), calendar: tokyo)
        #expect(analogy?.days == 45)
        #expect(analogy?.weekends == 7)
        #expect(analogy?.fullMoons == 1)
    }

    @Test func elapsedComponentsReadAsYearsAndMonths() {
        let together = event(on: (2023, 9, 1), kind: .countup, calendar: tokyo)
        let parts = together.elapsedComponents(now: date(2026, 12, 18, in: tokyo), calendar: tokyo)
        #expect(parts?.year == 3)
        #expect(parts?.month == 3)
    }

    @Test func heatColourRule() {
        #expect(CountdownPhase.upcoming(days: 7).days <= CountdownPhase.hotDays)
        #expect(CountdownPhase.upcoming(days: 8).days > CountdownPhase.hotDays)
    }
}

@Suite("Deep links")
struct DeepLinkTests {
    @Test func eventLinkRoundTrips() {
        let id = UUID()
        #expect(DeepLink(url: DeepLink.event(id).url) == .event(id))
    }

    @Test func rejectsForeignSchemes() {
        #expect(DeepLink(url: URL(string: "https://example.com/event/x")!) == nil)
    }
}
