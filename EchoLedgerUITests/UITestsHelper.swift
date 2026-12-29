//
//  UITestsHelper.swift
//  EchoLedgerUITests
//
//  Created by Julien Cotte on 30/07/2026.
//

import XCTest

/// Shared XCUITest helpers for form-filling mechanics (keyboard timing, dismissal, field cleanup)
/// that come up in every screen with text input, not just authentication.
extension XCUIApplication {

    /// Waits for the software keyboard to actually be on screen before typing — tapping a field and
    /// typing immediately can outrun the keyboard's appearance/reconfiguration animation, dropping
    /// or misdirecting the first synthesized keystrokes.
    func waitForKeyboard(timeout: TimeInterval = 3) {
        _ = keyboards.element.waitForExistence(timeout: timeout)
    }

    /// Closes the keyboard with the "Fermer" button of its toolbar, else with its Return key.
    /// The toolbar stays on screen over the form when the keyboard is hidden, and would swallow taps.
    /// `exists` is checked first: asking a missing element `isHittable` makes XCUITest retry for seconds.
    func dismissKeyboardIfNeeded() {
        let closeButton = toolbars.buttons["Fermer"]
        if closeButton.exists && closeButton.isHittable {
            closeButton.tap()
            return
        }
        let labels = ["Return", "return", "Done", "done", "Retour", "retour", "OK", "Terminé", "terminé"]
        for label in labels {
            let key = keyboards.buttons[label]
            if key.exists && key.isHittable {
                key.tap()
                return
            }
        }
    }

    /// Scrolls a `Form`/`List` down until the given element exists (it may not even be rendered
    /// yet on a long form, since SwiftUI only materializes visible list content), then returns it.
    /// - Returns: `true` if the element was found within the attempt budget.
    @discardableResult
    func scrollToElement(_ element: XCUIElement, maxSwipes: Int = 5) -> Bool {
        var attempts = 0
        while !element.exists && attempts < maxSwipes {
            swipeUp()
            attempts += 1
        }
        return element.exists
    }
}

extension XCUIElement {

    /// Clears any pre-existing value (e.g. an autofilled suggested password) from a field before
    /// typing, so the field ends up holding exactly the text we type — never a mix of the two.
    func clearIfNeeded() {
        guard let value = value as? String, !value.isEmpty else { return }
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count)
        typeText(deleteString)
    }
}

extension XCUIApplication {

    /// Focuses a field and types into it once the keyboard is there. A secure field is cleared first.
    /// - Parameters:
    ///   - text: The text to type.
    ///   - field: The field receiving the text.
    func type(_ text: String, into field: XCUIElement) {
        field.tap()
        waitForKeyboard()
        if field.elementType == .secureTextField {
            field.clearIfNeeded()
        }
        field.typeText(text)
    }

    /// Fills the permanent account form, shared by sign-up and demo conversion, then closes the keyboard.
    /// - Parameters:
    ///   - firstName: First name to type.
    ///   - lastName: Last name to type.
    /// - Returns: The randomised email used, since the emulator keeps accounts across launches.
    @discardableResult
    func fillAccountForm(firstName: String = "Bruce", lastName: String = "Wayne") -> String {
        let firstNameField = textFields["authField.firstName"]
        XCTAssertTrue(firstNameField.waitForExistence(timeout: 5))
        type(firstName, into: firstNameField)
        type(lastName, into: textFields["authField.lastName"])

        let email = "test-\(UUID().uuidString)@echoledger.fr"
        type(email, into: textFields["authField.email"])

        let password = "Test1234!"
        let passwordField = secureTextFields["authField.password"]
        type(password, into: passwordField)
        XCTAssertEqual(passwordField.value as? String, String(repeating: "•", count: password.count),
                       "Password field doesn't hold the expected text — the strong-password " +
                       "suggestion likely pre-filled or intercepted it.")
        type(password, into: secureTextFields["authField.confirmPassword"])

        // The keyboard can still cover the submit button, and a tap there would land on it.
        dismissKeyboardIfNeeded()
        return email
    }

    /// Launches the app on a blank session (`--uitesting`) and signs up a new user through the UI.
    /// - Returns: The email used to sign up.
    @discardableResult
    func signUpAndReachDashboard() -> String {
        launchArguments = ["--uitesting"]
        launch()

        // Cold builds can take a long time to install and launch on the simulator.
        let signUpToggle = buttons["Inscription"]
        XCTAssertTrue(signUpToggle.waitForExistence(timeout: 60),
                      "Expected the auth screen to appear after the loading screen.")
        signUpToggle.tap()

        let email = fillAccountForm()
        buttons["button.authSubmit"].tap()

        XCTAssertTrue(tabBars.buttons["tab.dashboard"].waitForExistence(timeout: 10),
                      "Expected to reach the main app (dashboard tab) after sign-up.")
        return email
    }

    /// Creates an account from the accounts tab.
    /// - Parameters:
    ///   - name: Name of the account.
    ///   - initialBalance: Initial balance, as typed.
    ///   - newInstitutionName: Institution to create inline, or nil to keep the preselected one.
    func createAccount(name: String, initialBalance: String, newInstitutionName: String? = nil) {
        buttons["button.addAccount"].tap()
        let nameField = textFields["accountField.name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))

        if let newInstitutionName {
            buttons["button.toggleNewInstitution"].tap()
            let institutionField = textFields["institutionField.name"]
            XCTAssertTrue(institutionField.waitForExistence(timeout: 5))
            type(newInstitutionName, into: institutionField)
            dismissKeyboardIfNeeded()
            buttons["button.institutionSubmit"].tap()
        }

        type(name, into: nameField)
        type(initialBalance, into: textFields["accountField.initialBalance"])
        dismissKeyboardIfNeeded()
        buttons["button.accountSubmit"].tap()
        XCTAssertTrue(tabBars.buttons["tab.accounts"].waitForExistence(timeout: 5))
    }

    /// Creates one institution, two accounts in that institution, one transaction on the first
    /// account, and one transfer from the first to the second account. Shared fixture data for any
    /// scenario that needs a populated dataset to exercise — persistence checks, deletion, etc.
    /// Assumes the app is already past sign-up/sign-in (see `signUpAndReachDashboard()`).
    func createFullDataset(
        institutionName: String = "Banque Test",
        firstAccountName: String = "Livret A",
        firstAccountInitialBalance: String = "1500",
        secondAccountName: String = "Compte courant",
        secondAccountInitialBalance: String = "3000",
        transactionLabel: String = "Courses marché",
        transactionAmount: String = "42"
    ) {
        tabBars.buttons["tab.accounts"].tap()

        createAccount(name: firstAccountName, initialBalance: firstAccountInitialBalance,
                      newInstitutionName: institutionName)
        createAccount(name: secondAccountName, initialBalance: secondAccountInitialBalance)

        // Transaction on the first account.
        buttons["button.addTransaction"].tap()
        let splitAmountField = textFields["transactionField.splitAmount"].firstMatch
        XCTAssertTrue(splitAmountField.waitForExistence(timeout: 5))
        type(transactionAmount, into: splitAmountField)
        type(transactionLabel, into: textFields["transactionField.label"])
        dismissKeyboardIfNeeded()

        let transactionSubmitButton = buttons["button.transactionSubmit"]
        XCTAssertTrue(scrollToElement(transactionSubmitButton),
                      "Expected the transaction submit button to exist after scrolling the form.")
        transactionSubmitButton.tap()
        XCTAssertTrue(tabBars.buttons["tab.dashboard"].waitForExistence(timeout: 5)
                      || tabBars.buttons["tab.transactions"].waitForExistence(timeout: 5))

        // Transfer from the first to the second account.
        tabBars.buttons["tab.accounts"].tap()
        buttons["button.addTransfer"].tap()
        let transferAmountField = textFields["transferField.amount"]
        XCTAssertTrue(transferAmountField.waitForExistence(timeout: 5))
        type("10", into: transferAmountField)
        dismissKeyboardIfNeeded()
        buttons["button.transferSubmit"].tap()
    }

    /// Deletes the signed-in test account, demo or permanent, from whatever screen the test stopped on.
    /// Best effort, meant for teardown: does nothing when already back on the auth screen.
    func deleteTestAccountIfSignedIn() {
        dismissKeyboardIfNeeded()
        let cancelButton = navigationBars.buttons["Annuler"].firstMatch
        if cancelButton.exists && cancelButton.isHittable {
            cancelButton.tap()
        }

        let profileTab = tabBars.buttons["tab.profile"]
        guard profileTab.exists && profileTab.isHittable else { return }
        profileTab.tap()

        if buttons["button.stopDemo"].waitForExistence(timeout: 2) {
            buttons["button.stopDemo"].tap()
            alerts["Arrêter l'essai ?"].buttons["Arrêter"].tap()
        } else if buttons["button.deleteUserAccount"].waitForExistence(timeout: 2) {
            buttons["button.deleteUserAccount"].tap()
            alerts["Supprimer le profil"].buttons["Supprimer"].tap()
        } else {
            return
        }
        _ = buttons["Inscription"].waitForExistence(timeout: 10)
    }
}
