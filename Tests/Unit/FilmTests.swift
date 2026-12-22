import AVFoundation
import XCTest
@testable import Azm

/// Every exercise in the catalogue is shown by a film that ships inside the app.
@MainActor
final class FilmTests: XCTestCase {
    func testEveryExerciseHasItsFilm() async throws {
        let exercises = Catalogue.exercises.values
        XCTAssertFalse(exercises.isEmpty)
        for exercise in exercises {
            let film = try XCTUnwrap(ExerciseVideoAsset(exerciseID: exercise.id), exercise.id)
            XCTAssertTrue(film.url.isFileURL, "\(exercise.id) would be fetched from the network")
            let poster = try XCTUnwrap(film.poster.flatMap { UIImage(contentsOfFile: $0.path) }, exercise.id)
            XCTAssertEqual(poster.size.width / poster.size.height, 16 / 9, accuracy: 0.01, exercise.id)

            let video = AVURLAsset(url: film.url)
            let (playable, length, tracks) = try await video.load(.isPlayable, .duration, .tracks)
            XCTAssertTrue(playable, exercise.id)
            XCTAssertGreaterThan(length.seconds, 0.8, exercise.id)
            XCTAssertEqual(tracks.map(\.mediaType), [.video], "\(exercise.id) must be silent")
        }
    }
}
