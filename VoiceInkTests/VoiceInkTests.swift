//
//  VoiceInkTests.swift
//  VoiceInkTests
//
//  Created by Prakash Joshi on 15/10/2024.
//

import Testing
@testable import VoiceInk

struct VoiceInkTests {

    @Test func automaticPasteUsesRemoteDesktopForTeamViewer() {
        #expect(PasteMethod.automatic.resolved(for: "com.teamviewer.TeamViewer") == .remoteDesktop)
        #expect(PasteMethod.automatic.resolved(for: "com.teamviewer.TeamViewerHost") == .remoteDesktop)
    }

    @Test func automaticPasteUsesStandardMethodForLocalApps() {
        #expect(PasteMethod.automatic.resolved(for: "com.apple.TextEdit") == .standard)
        #expect(PasteMethod.automatic.resolved(for: nil) == .standard)
    }

    @Test func explicitPasteMethodsAreNotChanged() {
        #expect(PasteMethod.standard.resolved(for: "com.teamviewer.TeamViewer") == .standard)
        #expect(PasteMethod.appleScript.resolved(for: "com.teamviewer.TeamViewer") == .appleScript)
        #expect(PasteMethod.remoteDesktop.resolved(for: "com.apple.TextEdit") == .remoteDesktop)
    }

    @Test func fastLocalCleanupRemovesRussianHesitations() {
        let input = "А-а-а, единственное, что я хочу чате делать, э-э-э, который отвечает за Poker Table Merger, или случайно перешёл на этот"
        let output = TranscriptionOutputFilter.filter(
            input,
            fillerWords: FillerWordManager.defaultFillerWords,
            removeFillerWords: true
        )

        #expect(output == "Единственное, что я хочу чате делать, который отвечает за Poker Table Merger, или случайно перешёл на этот")
    }

    @Test func fastLocalCleanupRemovesFillersAndRepeatedWords() {
        let output = TranscriptionOutputFilter.filter(
            "я я хочу, эм, быстро быстро проверить",
            fillerWords: FillerWordManager.defaultFillerWords,
            removeFillerWords: true
        )

        #expect(output == "Я хочу, быстро проверить")
    }

    @Test func fastLocalCleanupPreservesRussianConjunctionA() {
        let output = TranscriptionOutputFilter.filter(
            "Я хотел уйти, а потом остался.",
            fillerWords: FillerWordManager.defaultFillerWords,
            removeFillerWords: true
        )

        #expect(output == "Я хотел уйти, а потом остался.")
    }

}
