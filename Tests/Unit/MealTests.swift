import XCTest
@testable import Azm

@MainActor
final class MealTests: XCTestCase {
    func testEveryFoodHasItsPhoto() throws {
        for food in FoodLibrary.all {
            let name = try XCTUnwrap(food.picture, food.id)
            let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "jpg"), food.id)
            let photo = try XCTUnwrap(UIImage(contentsOfFile: url.path), food.id)
            XCTAssertEqual(photo.size.width, photo.size.height, food.id)
        }
    }

    func testOldLogsTakeTheLibraryPhoto() throws {
        var old = try XCTUnwrap(FoodLibrary.food("kabsa"))
        old.image = nil
        XCTAssertEqual(old.picture, "meal-kabsa")
    }
}
