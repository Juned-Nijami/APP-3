import FitStartCore
import SwiftUI

struct ExerciseDetailScreen: View {
    let exercise: Exercise
    @Environment(\.locale) private var locale
    @AppStorage(SettingsKeys.favorites) private var favoritesRaw = ""

    var body: some View {
        List {
            Section {
                ExerciseAnimationView(exercise: exercise)
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: 280)
                    .listRowBackground(Color.clear)
            }

            Section("exercise.muscles") {
                BodyMapView(primary: exercise.primaryMuscles, secondary: exercise.secondaryMuscles)
                LabeledContent("exercise.muscles.primary", value: exercise.primaryMuscles.localizedList)
                if !exercise.secondaryMuscles.isEmpty {
                    LabeledContent("exercise.muscles.secondary", value: exercise.secondaryMuscles.localizedList)
                }
            }

            Section("exercise.howTo") {
                let steps = exercise.steps(locale)
                ForEach(steps.indices, id: \.self) { index in
                    Label {
                        Text(steps[index])
                    } icon: {
                        Image(systemName: "\(index + 1).circle.fill")
                            .foregroundStyle(.tint)
                    }
                }
            }

            Section {
                Text("exercise.note")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .readableWidth()
        .navigationTitle(exercise.displayName(locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                let isFavorite = Favorites.ids(favoritesRaw).contains(exercise.id)
                Button {
                    favoritesRaw = Favorites.toggling(exercise.id, in: favoritesRaw)
                } label: {
                    if isFavorite {
                        Label("library.unfavorite", systemImage: "heart.fill")
                    } else {
                        Label("library.favorite", systemImage: "heart")
                    }
                }
                .tint(Palette.pink)
            }
        }
    }
}
