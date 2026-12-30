//
//  OpenFolderIntent.swift
//  Linkeeper
//

import AppIntents

/// Opens a folder selected from Spotlight or Siri.
@available(iOS 18.0, macOS 15.0, visionOS 2.0, iOSApplicationExtension 18.0, *)
struct OpenFolderIntent: OpenIntent, PredictableIntent {
    static let title: LocalizedStringResource = "Open Folder"

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Folder", requestValueDialog: "Which folder?")
    var target: FolderEntity

    @Dependency private var navigationModel: SpotlightNavigationModel

    static var predictionConfiguration: some IntentPredictionConfiguration {
        IntentPrediction(parameters: (\Self.$target)) { target in
            DisplayRepresentation(title: "Open \(target.title) in Linkeeper")
        }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        #if os(iOS)
        if #unavailable(iOS 26.0) {
            navigationModel.open(.folder, id: target.id)
        }
        #else
        navigationModel.open(.folder, id: target.id)
        #endif

        return .result(dialog: "Opening \(target.title).")
    }
}

#if os(iOS)
@available(iOS 26.0, *)
extension OpenFolderIntent: TargetContentProvidingIntent {}
#endif
