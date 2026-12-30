//
//  LinkeeperApp.swift
//  Linkeeper
//
//  Created by Om Chachad on 25/04/22.
//

import SwiftUI
import CoreData
import AppIntents
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
struct LinkeeperApp: App {
    #if canImport(UIKit)
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #else
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif
    
    @StateObject private var dataController = DataController.shared
    @State private var browserAccess = InAppBrowserAccess.initial
    @AppStorage("showIntroduction") var showIntroduction = true
    @State private var isIntroductionPresented = true
    @AppStorage("showWhatsNewv3.3") var showWhatsNew = true
    
    @ObservedObject var storeKit = Store.shared
    @AppStorage("tipPromptCompleted") var tipPromptCompleted = false
    @State private var showTipPrompt = false

    init() {
        if #available(iOS 18.0, macOS 15.0, visionOS 2.0, *) {
            AppDependencyManager.shared.add(dependency: SpotlightNavigationModel.shared)
        }
    }
    
    private var introductionPresentation: Binding<Bool> {
        Binding(
            get: { showIntroduction && isIntroductionPresented },
            set: { isIntroductionPresented = $0 }
        )
    }

    var body: some Scene {
        WindowGroup("Linkeeper") {
            ContentView()
                .environment(\.managedObjectContext, dataController.persistentCloudKitContainer.viewContext)
                .environment(\.allowsInAppBrowsing, browserAccess.allowsInAppBrowsing)
                .modifier(AgeAssuranceModifier(
                    browserAccess: $browserAccess,
                    canRequestAgeRange: !showIntroduction
                ))
                .sheet(isPresented: introductionPresentation, onDismiss: {
                    showIntroduction = false
                }, content: IntroductionView.init)
                .sheet(isPresented: $showWhatsNew, content: {
                    WhatsNew()
                })
                .task {
                    await MainActor.run {
                        SpotlightIndexer.shared.start(with: dataController.persistentCloudKitContainer)
                    }
                    await SpotlightIndexer.shared.synchronizeAll()

                    if #available(iOS 16.0, macOS 13.0, visionOS 1.0, *) {
                        LinkeeperShortcuts.updateAppShortcutParameters()
                    }
                    reloadAllWidgets()
                    CacheManager.instance.clearOutOld()
                    
                    try? await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds delay to ensure the app is fully loaded before checking for tip prompt.
                    
                    if !tipPromptCompleted && !storeKit.userHasTipped && (try! dataController.persistentCloudKitContainer.viewContext.count(for: NSFetchRequest(entityName: "Bookmark"))) > 20 {
                        showTipPrompt = true
                    }
                }
                .onAppear {
                    migrateToAppGroup()
                    
                    if showIntroduction {
                        showWhatsNew = false // Dismiss What's New if Introduction is shown
                    }
                }
                .sheet(isPresented: $showTipPrompt, onDismiss: {
                    tipPromptCompleted = true
                }) {
                    TipRequestView()
                        .frame(minHeight: 400)
                        .environmentObject(storeKit)
                }
        }
        
        #if os(macOS)
        Settings {
            SettingsView()
                .environment(\.allowsInAppBrowsing, browserAccess.allowsInAppBrowsing)
                .frame(idealWidth: 500)
        }
        #endif
    }
    
    func migrateToAppGroup() {
        let keysToMigrate = ["removeTrackingParameters", "autoFetchTitles"]
        
        let userDefaults = UserDefaults.standard
        
        for key in keysToMigrate {
            if userDefaults.object(forKey: key) != nil {
                print("Migrating key: \(key) to SharedUserDefaults")
                
                let value = userDefaults.object(forKey: key)
                SharedUserDefaults.set(value, forKey: key)
                userDefaults.removeObject(forKey: key)
            }
        }
    }
}
