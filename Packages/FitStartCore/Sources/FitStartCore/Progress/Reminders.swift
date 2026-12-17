/// Which days should get a workout reminder.
public enum ReminderPlanner {
    /// Training days from today on, within `horizonDays`. Today is skipped once a plan workout is done; a quick workout does not use up the day.
    /// Each reminder stands for one session the user can still open, so reminders stop when the plan
    /// runs out or the next session is locked.
    public static func reminderDays(plan: Plan, planStart: LocalDay, completed: [CompletedWorkout], today: LocalDay, isSubscribed: Bool, horizonDays: Int = 28) -> [LocalDay] {
        let done = Set(completed.map(\.sessionID))
        let openable = plan.sessions
            .filter { !done.contains($0.id) }
            .prefix { Entitlement.isUnlocked($0, blockIndex: plan.blockIndex, isSubscribed: isSubscribed) }
            .count
        var days: [LocalDay] = []
        var offset = completed.contains { $0.day == today && !$0.isQuick } ? 1 : 0
        while days.count < openable, offset < horizonDays {
            let day = today.adding(days: offset)
            if Schedule.isTrainingDay(day, planStart: planStart, daysPerWeek: plan.daysPerWeek) {
                days.append(day)
            }
            offset += 1
        }
        return days
    }
}
