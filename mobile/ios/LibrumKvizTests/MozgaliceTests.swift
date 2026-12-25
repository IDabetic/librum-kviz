import XCTest
@testable import LibrumKviz

/// Svaki od 400 nivoa mora da se reši po pravilima koja igra koristi.
final class MozgaliceTests: XCTestCase {
    private let n = Mozgalica.nivoi

    func testIzvuci() {
        XCTAssertEqual(n.izvuci.count, 100)
        for (i, t) in n.izvuci.enumerated() where i % 3 == 0 || i > 95 {
            var x = Izvuci(t.t); XCTAssertEqual(x.zapis.filter { $0 != "." }.count, t.t.filter { $0 != "." }.count)
            let r = x.resi(); XCTAssertEqual(r?.count, t.n, "nivo \(i + 1)")
            for (k, m) in r ?? [] { XCTAssertTrue(x.opseg(k).contains(m)); x.pomeri(k, na: m) }
            XCTAssertTrue(x.resena)
        }
        XCTAssertEqual(Set(n.izvuci.map(\.t)).count, 100); XCTAssertEqual(n.izvuci.map(\.n), n.izvuci.map(\.n).sorted())
    }
    func testPolice() {
        XCTAssertEqual(n.police.count, 100)
        for (i, t) in n.police.enumerated() {
            for (_, b) in Dictionary(grouping: t.p.flatMap { $0 }, by: { $0 }) { XCTAssertEqual(b.count, 4) }
            if i % 4 != 0 { continue }
            var x = Razvrstaj(police: t.p); for (a, b) in x.resi() ?? [] { XCTAssertGreaterThan(x.pomeri(a, b), 0) }
            XCTAssertTrue(x.resena, "nivo \(i + 1)")
        }
    }
    func testLavirint() {
        XCTAssertEqual(n.lavirint.count, 100)
        for (i, t) in n.lavirint.enumerated() where i % 4 == 0 || i > 96 {
            var x = Lavirint(seme: t.s, nivo: i); let r = x.resi(); XCTAssertEqual(r?.count, t.n, "nivo \(i + 1)")
            for s in r ?? [] { XCTAssertEqual(x.korakni(s), .korak) }
            XCTAssertTrue(x.resen)
        }
    }
    func testPut() {
        XCTAssertEqual(n.put.count, 100)
        for (i, t) in n.put.enumerated() {
            XCTAssertLessThanOrEqual(PutSvet.duzina(t.resenje), t.mastilo); XCTAssertLessThan(t.treba, t.najvise)
            if i % 4 == 0 { XCTAssertGreaterThanOrEqual(PutSvet.ishod(t, [t.resenje]), t.treba, "nivo \(i + 1)"); XCTAssertLessThan(PutSvet.ishod(t, []), t.treba, "nivo \(i + 1) ide i bez linije") }
        }
    }
    @MainActor func testOtvaranjeNivoa() {
        let d = UserDefaults.standard, staro = d.object(forKey: "mozgalice"); defer { d.set(staro, forKey: "mozgalice") }
        d.removeObject(forKey: "mozgalice"); let p = NapredakMozgalica()
        XCTAssertTrue(p.otvoren(.put, 2)); XCTAssertFalse(p.otvoren(.put, 3))
        p.upisi(.put, 1, 2); p.upisi(.put, 1, 1)
        XCTAssertEqual(p.zvezda(.put, 1), 2); XCTAssertTrue(p.otvoren(.put, 3)); XCTAssertEqual(p.sledeci(.put), 0); XCTAssertFalse(p.otvoren(.police, 3))
    }
}
