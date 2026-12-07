import XCTest

/// Fresh dedicated simulator; no SHOT/PRO override, no data seeding or model writes.
final class FeedbackBusinessUITests: XCTestCase {
    private var app: XCUIApplication!
    override func setUpWithError() throws {
        continueAfterFailure = false
        executionTimeAllowance = 240
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(sv)", "-AppleLocale", "sv_SE"]
        addUIInterruptionMonitor(withDescription: "Optional notification permission") { alert in
            for label in ["Don't Allow", "Tillåt inte", "不允许"] where alert.buttons[label].exists {
                alert.buttons[label].tap(); return true
            }
            return false
        }
    }
    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = name + "-accessibility"; tree.lifetime = .keepAlways; add(tree)
    }
    private func fill(_ element: XCUIElement, _ value: String) {
        XCTAssertTrue(element.waitForExistence(timeout: 5))
        if !element.isHittable { app.swipeUp() }
        element.tap()
        if let old = element.value as? String, !old.isEmpty, old != element.placeholderValue {
            element.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        element.typeText(value)
    }
    private func currency(_ code: String) {
        let button = app.buttons.matching(NSPredicate(format: "label CONTAINS ' · '")).firstMatch
        if !button.isHittable { app.swipeUp() }
        XCTAssertTrue(button.waitForExistence(timeout: 5)); button.tap()
        let choice = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", code + " ·")).firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 5)); choice.tap()
    }
    private func createVehicle(name: String, code: String) {
        XCTAssertTrue(app.buttons["Add your first vehicle"].waitForExistence(timeout: 8))
        app.buttons["Add your first vehicle"].tap()
        fill(app.textFields["My car"], name)
        fill(app.textFields["0"], "10000")
        currency(code)
        snapshot("new-vehicle-" + code)
        let save = app.navigationBars.buttons["Save"]
        XCTAssertTrue(save.isEnabled); save.tap()
        XCTAssertTrue(app.tabBars.buttons["Garage"].waitForExistence(timeout: 6))
    }
    private func openVehicle(_ name: String) {
        let card = app.buttons.containing(.staticText, identifier: name).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 6)); card.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5))
    }
    func testResumePersistedFuelAndCADStats() throws {
        app.launch()
        openVehicle("Acceptance CAD")
        app.segmentedControls.buttons["Fuel"].tap()
        let entry = app.buttons.matching(NSPredicate(format: "label CONTAINS '42.5' AND label CONTAINS '85' AND label CONTAINS 'CA$'")).firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        snapshot("fuel-reopened-list-42point5-85CAD")
        app.tabBars.buttons["Stats"].tap()
        let cadAmount = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '85' AND (label CONTAINS 'CA' OR label CONTAINS 'CAD')")).firstMatch
        XCTAssertTrue(cadAmount.waitForExistence(timeout: 5))
        snapshot("CAD-stats-85-actual")
    }
    func testNewAEDVehiclePersistsAfterRelaunch() throws {
        app.launch()
        createVehicle(name: "Acceptance AED", code: "AED")
        app.terminate(); app.launch()
        openVehicle("Acceptance AED")
        app.navigationBars.buttons["Edit"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'AED ·'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["My car"].value as? String, "Acceptance AED")
        snapshot("AED-new-vehicle-reopened-actual")
    }
    func testProbeFuelRowCenterAndLabel() throws {
        app.launch()
        createVehicle(name: "Entry Edit CAD", code: "CAD")
        openVehicle("Entry Edit CAD")
        app.buttons["Add"].tap(); app.buttons["Log Service or Fuel"].tap()
        app.segmentedControls.buttons["fuelpump.fill"].tap()
        fill(app.textFields["0.0"], "42,5")
        fill(app.textFields.matching(identifier: "0.00").element(boundBy: 0), "2,00")
        fill(app.textFields["0"], "10100")
        app.navigationBars.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Entry Edit CAD"].waitForExistence(timeout: 5))
        app.terminate(); app.launch(); openVehicle("Entry Edit CAD")
        app.segmentedControls.buttons["Fuel"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '42.5' AND label CONTAINS '85'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let centerOpened = app.navigationBars["Edit Fuel"].waitForExistence(timeout: 2)
        let observation = XCTAttachment(string: "centerOpened=\(centerOpened)")
        observation.name = "fuel-center-probe"; observation.lifetime = .keepAlways; add(observation)
        snapshot("fuel-after-center-tap")
        if !centerOpened {
            row.staticTexts.matching(NSPredicate(format: "label CONTAINS '42.5'")).firstMatch.tap()
        }
        let labelOpened = app.navigationBars["Edit Fuel"].waitForExistence(timeout: 5)
        let labelObservation = XCTAttachment(string: "centerOpened=\(centerOpened), labelOpened=\(labelOpened)")
        labelObservation.name = "fuel-hit-region-probe-result"; labelObservation.lifetime = .keepAlways; add(labelObservation)
        snapshot("fuel-after-label-tap")
        XCTAssertTrue(labelOpened)
        XCTAssertEqual(app.textFields["0.0"].value as? String, "42,5")
    }

    /// Continues only the synthetic CAD vehicle created by the archived pre-fix probe.
    /// Every edit enters through a center tap on the production fuel row, with no text-tap fallback.
    func testExistingFuelEditNoChangeAndChangePreservesCurrency() throws {
        func openFuelRow(volume: String, amount: String) {
            app.segmentedControls.buttons["Fuel"].tap()
            let row = app.buttons.matching(NSPredicate(
                format: "label CONTAINS %@ AND label CONTAINS %@ AND label CONTAINS 'CA$'", volume, amount)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            snapshot("fuel-row-" + volume + "-CAD")
            row.tap()
            XCTAssertTrue(app.navigationBars["Edit Fuel"].waitForExistence(timeout: 5))
        }
        func assertFields(volume: String, amount: String, mileage: String) {
            XCTAssertEqual(app.textFields["0.0"].value as? String, volume)
            XCTAssertEqual(app.textFields.matching(identifier: "0.00").element(boundBy: 1).value as? String, amount)
            XCTAssertEqual(app.textFields["0"].value as? String, mileage)
            XCTAssertTrue(app.staticTexts["CA$"].exists)
        }
        func saveAndReopen() {
            XCTAssertTrue(app.navigationBars.buttons["Save"].isEnabled)
            app.navigationBars.buttons["Save"].tap()
            XCTAssertTrue(app.navigationBars["Entry Edit CAD"].waitForExistence(timeout: 5))
            app.terminate(); app.launch(); openVehicle("Entry Edit CAD")
        }

        app.launch(); openVehicle("Entry Edit CAD")
        openFuelRow(volume: "42.5", amount: "85")
        assertFields(volume: "42,5", amount: "85", mileage: "10100")
        snapshot("fuel-edit-center-opened-before-unchanged-save")
        saveAndReopen()
        openFuelRow(volume: "42.5", amount: "85")
        assertFields(volume: "42,5", amount: "85", mileage: "10100")
        snapshot("fuel-unchanged-save-reopened-CAD")
        app.navigationBars.buttons["Cancel"].tap()

        // Change only the vehicle's future default through its normal editor.
        app.navigationBars.buttons["Edit"].tap(); currency("AED")
        app.navigationBars.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Entry Edit CAD"].waitForExistence(timeout: 5))
        app.terminate(); app.launch(); openVehicle("Entry Edit CAD")
        app.navigationBars.buttons["Edit"].tap()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'AED ·'")).firstMatch.waitForExistence(timeout: 5))
        snapshot("vehicle-AED-default-reopened")
        app.navigationBars.buttons["Cancel"].tap()
        openFuelRow(volume: "42.5", amount: "85")
        assertFields(volume: "42,5", amount: "85", mileage: "10100")
        snapshot("historical-fuel-still-CAD-with-AED-vehicle")

        fill(app.textFields["0.0"], "43,5")
        fill(app.textFields.matching(identifier: "0.00").element(boundBy: 1), "90,25")
        fill(app.textFields["0"], "10200")
        snapshot("fuel-edited-values-before-save-CAD")
        saveAndReopen()
        openFuelRow(volume: "43.5", amount: "90,25")
        assertFields(volume: "43,5", amount: "90,25", mileage: "10200")
        snapshot("fuel-edited-save-reopened-historical-CAD")
    }

}
