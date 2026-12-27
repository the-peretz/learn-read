import SwiftUI
import ReadingCore

struct EnglishParents: View {
    @EnvironmentObject var library: Library
    let child: Child
    private var progress: EnglishProgress { child.english ?? EnglishProgress() }

    private func binding<T>(_ key: WritableKeyPath<EnglishSettings,T>) -> Binding<T> {
        Binding(get:{ progress.settings[keyPath:key] },set:{ value in
            guard library.child.id == child.id else { return }
            library.change {
                if $0.english == nil { $0.english = EnglishProgress() }
                $0.english?.settings[keyPath:key] = value
            }
        })
    }

    var body: some View {
        let report = progress.report()
        VStack(alignment:.leading,spacing:14) {
            Text("לימודי האנגלית של " + child.name).labelTitle(22)
            Picker("רמת משחק",selection:binding(\.difficulty)) {
                Text("מותאמת").tag(EnglishSettings.Difficulty.adaptive)
                Text("התחלה").tag(EnglishSettings.Difficulty.beginner)
                Text("מתקדמת").tag(EnglishSettings.Difficulty.advanced)
            }.pickerStyle(.segmented)
            Picker("שפת ההדרכה",selection:binding(\.guidance)) {
                Text("מותאמת").tag(EnglishSettings.Guidance.adaptive)
                Text("תמיכה בעברית").tag(EnglishSettings.Guidance.hebrew)
                Text("אנגלית").tag(EnglishSettings.Guidance.english)
            }.pickerStyle(.segmented)
            Toggle("קריינות אוטומטית באנגלית",isOn:binding(\.narration))
            if !child.guidesEnabled { Text("ההדרכה האוטומטית כבויה בהגדרות הכלליות") }
            Toggle("לאפשר שימוש במיקרופון לתרגול אנגלית לפי בחירה",isOn:binding(\.captureEnabled))
            Toggle("לאפשר יצירת תוכן באמצעות מודל מקומי",isOn:binding(\.generationEnabled))
            Divider()
            Text("אותיות גדולות  \(report.uppercase)/26  •  קטנות  \(report.lowercase)/26  •  צלילים  \(report.sounds)/26")
            Text("הבנת משפטים בניסיון עצמאי ראשון  •  " + (report.attempts == 0 ? "עדיין אין ניסיונות" :
                "\(report.correct) מתוך \(report.attempts)  (\(report.correct * 100 / max(1,report.attempts))%)"))
            Text("בלבולים אחרונים  •  " + (report.confusions.isEmpty ? "אין" : report.confusions.joined(separator:" · ")))
            Text("פריטים מוכרים לחזרה  •  " + (report.due.isEmpty ? "אין" : report.due.map { $0.id + " (" + $0.skill.rawValue + ")" }.joined(separator:" · ")))
            Text("המלצות").font(.headline)
            ForEach(report.recommended.indices,id:\.self) { i in
                let plan = report.recommended[i]
                Text(plan.game.icon + " " + plan.game.rawValue + "  ·  " + plan.exercise.target.id)
                    .environment(\.layoutDirection,.leftToRight)
            }
            HStack(alignment:.top,spacing:30) {
                week("השבוע",report.days.suffix(7))
                week("שבוע קודם",report.days.prefix(7))
            }
            Text("מילים לפי תחום").labelTitle(21)
            ForEach(report.categories,id:\.name) { category in
                HStack {
                    Text(category.name)
                    Spacer()
                    Text("התגלו \(category.discovered)  •  נלמדו היטב \(category.mastered)")
                }
            }
        }.font(.title3).card(16)
    }

    private func week(_ title: String,_ days: ArraySlice<EnglishReport.Day>) -> some View {
        VStack(alignment:.leading) {
            Text(title).font(.headline)
            ForEach(days,id:\.date) { day in
                HStack {
                    Text(day.date,format:.dateTime.day().month())
                    Spacer()
                    Text(String(format:"%.1f",day.seconds / 60) + " דקות  •  \(day.voiced) ניסיונות דיבור")
                }
            }
        }.font(.body)
    }
}
