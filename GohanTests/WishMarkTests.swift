import SwiftData
import XCTest
@testable import Gohan

/// また行きたい（♥）と 行ってみたい（旗）の兼ね合い（2026-11-29）
@MainActor
final class WishMarkTests: XCTestCase {
    private var context: ModelContext!

    override func setUpWithError() throws {
        let container = try ModelContainer(for: Place.self, Meal.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        context = ModelContext(container)
    }

    private func place(_ name: String = "麺屋こもれび") -> Place {
        let p = Place(candidate: PlaceCandidate(name: name, address: "", category: "", latitude: 35.69, longitude: 139.70, distance: 0),
                      date: Date())
        context.insert(p)
        return p
    }

    private func visit(_ p: Place) {
        let meal = Meal(date: Date(), endDate: Date(), photoIDs: ["x"], latitude: 35.69, longitude: 139.70)
        context.insert(meal)
        meal.place = p
    }

    func testNotYetPlaceGetsFlagNotHeart() {
        let p = place()
        XCTAssertEqual(p.markWish(source: "インスタ"), .toTry)
        XCTAssertTrue(p.wantToTry)
        XCTAssertFalse(p.wantAgain)
        XCTAssertEqual(p.savedFrom, "インスタ")
    }

    func testVisitedPlaceGetsHeart() {
        let p = place()
        visit(p)
        XCTAssertEqual(p.markWish(source: "地図"), .again)
        XCTAssertTrue(p.wantAgain)
        XCTAssertFalse(p.wantToTry)
    }

    func testOldWishWithHeartReadsAsFlag() {
        // 前の作りでは、行ってみたいにもハートを付けていた
        let p = place()
        p.wantAgain = true
        p.wantToTry = true
        XCTAssertEqual(p.mark, .toTry)
        p.toggleToTry()
        XCTAssertEqual(p.mark, .none)
        XCTAssertFalse(p.wantAgain)
    }

    func testWishCameTrueAsksOnceThenSettles() {
        let p = place()
        p.markWish(source: "名前で")
        visit(p)
        // 行けたら、勝手にハートにはしない。また行きたいかを聞く
        XCTAssertEqual(p.mark, .none)
        XCTAssertTrue(p.wishCameTrue)
        p.settleWish(again: true)
        XCTAssertEqual(p.mark, .again)
        XCTAssertFalse(p.wishCameTrue)
        // あとでハートを外しても、もう聞かない
        p.toggleAgain()
        XCTAssertFalse(p.wishCameTrue)
    }

    func testHeartElsewhereAlsoSettlesTheWish() {
        let p = place()
        p.markWish(source: "名前で")
        visit(p)
        p.toggleAgain()
        XCTAssertFalse(p.wishCameTrue)
        p.toggleAgain()
        XCTAssertFalse(p.wishCameTrue)
    }

    func testSayingNoKeepsNoMark() {
        let p = place()
        p.markWish(source: "名前で")
        visit(p)
        p.settleWish(again: false)
        XCTAssertEqual(p.mark, .none)
        XCTAssertFalse(p.wishCameTrue)
    }

    func testTappedSpotPicksSameNameNearby() {
        let spot = TappedSpot(name: "麺屋 こもれび", latitude: 35.69, longitude: 139.70)
        let far = PlaceCandidate(name: "麺屋こもれび", address: "遠く", category: "", latitude: 35.80, longitude: 139.70, distance: 0)
        let near = PlaceCandidate(name: "麺屋こもれび", address: "近く", category: "", latitude: 35.6901, longitude: 139.70, distance: 0)
        let other = PlaceCandidate(name: "別のお店", address: "", category: "", latitude: 35.69, longitude: 139.70, distance: 0)
        XCTAssertEqual(TappedSpot.pick([other, far, near], for: spot)?.address, "近く")
        XCTAssertNil(TappedSpot.pick([other, far], for: spot))
    }
}
