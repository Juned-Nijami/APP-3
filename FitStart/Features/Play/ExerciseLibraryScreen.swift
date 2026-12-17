import FitStartCore
import SwiftUI

enum LibraryFilter: Hashable {
    case all, favorites
    case category(ExerciseCategory)
}

/// Every exercise in the app, with search, a filter and favourites.
struct ExerciseLibraryScreen: View {
    @Environment(AppContent.self) private var content
    @Environment(\.locale) private var locale
    @AppStorage(SettingsKeys.favorites) private var favoritesRaw = ""
    @State private var search = ""
    @State private var filter = LibraryFilter.all

    var body: some View {
        let favorites = Favorites.ids(favoritesRaw)
        let shown = exercises(favorites: favorites)
        List {
            Section {
                Picker(selection: $filter) {
                    Text("library.filter.all").tag(LibraryFilter.all)
                    Text("library.filter.favorites").tag(LibraryFilter.favorites)
                    ForEach(categories, id: \.self) { category in
                        Text(category.titleKey).tag(LibraryFilter.category(category))
                    }
                } label: {
                    RowLabel("library.filter", symbol: "line.3.horizontal.decrease.circle.fill", color: Palette.blue)
                }
            }

            Section {
                if shown.isEmpty {
                    if filter == .favorites && search.isEmpty {
                        ContentUnavailableView("library.empty.favorites", systemImage: "heart")
                    } else {
                        ContentUnavailableView("library.empty", systemImage: "magnifyingglass")
                    }
                }
                ForEach(shown) { exercise in
                    NavigationLink {
                        ExerciseDetailScreen(exercise: exercise)
                    } label: {
                        row(exercise, isFavorite: favorites.contains(exercise.id))
                    }
                    .swipeActions(edge: .trailing) {
                        Button {
                            favoritesRaw = Favorites.toggling(exercise.id, in: favoritesRaw)
                        } label: {
                            if favorites.contains(exercise.id) {
                                Label("library.unfavorite", systemImage: "heart.slash.fill")
                            } else {
                                Label("library.favorite", systemImage: "heart.fill")
                            }
                        }
                        .tint(Palette.pink)
                    }
                }
            }
        }
        .readableWidth()
        .searchable(text: $search, prompt: Text("library.search"))
        .navigationTitle("library.title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ exercise: Exercise, isFavorite: Bool) -> some View {
        HStack(spacing: 12) {
            ExerciseFrameView(exercise: exercise)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.displayName(locale))
                Text(exercise.primaryMuscles.localizedList)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if isFavorite {
                Image(systemName: "heart.fill")
                    .foregroundStyle(Palette.pink)
                    .accessibilityLabel(Text("library.filter.favorites"))
            }
        }
    }

    /// Only categories that have exercises, in their usual order.
    private var categories: [ExerciseCategory] {
        let present = Set((content.catalog?.exercises ?? []).map(\.category))
        return ExerciseCategory.allCases.filter(present.contains)
    }

    private func exercises(favorites: Set<String>) -> [Exercise] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return (content.catalog?.exercises ?? []).filter { exercise in
            switch filter {
            case .all: break
            case .favorites: if !favorites.contains(exercise.id) { return false }
            case .category(let category): if exercise.category != category { return false }
            }
            return query.isEmpty || exercise.displayName(locale).localizedCaseInsensitiveContains(query)
        }
    }
}
