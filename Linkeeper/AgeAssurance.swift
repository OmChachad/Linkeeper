import SwiftUI

#if canImport(DeclaredAgeRange) && (os(iOS) || os(macOS))
import DeclaredAgeRange
#endif

enum InAppBrowserAccess {
    case pending
    case checking
    case allowed
    case externalOnly

    static var initial: Self {
        #if canImport(DeclaredAgeRange) && (os(iOS) || os(macOS))
        if #available(iOS 26.4, macOS 26.4, *) {
            return .pending
        }
        #endif
        return .allowed
    }

    var allowsInAppBrowsing: Bool {
        self == .allowed
    }
}

extension EnvironmentValues {
    @Entry var allowsInAppBrowsing = true
}

struct AgeAssuranceModifier: ViewModifier {
    @Binding var browserAccess: InAppBrowserAccess
    let canRequestAgeRange: Bool

    func body(content: Content) -> some View {
        #if canImport(DeclaredAgeRange) && (os(iOS) || os(macOS))
        if #available(iOS 26.4, macOS 26.4, *) {
            content.modifier(RequiredAgeRangeModifier(
                browserAccess: $browserAccess,
                canRequestAgeRange: canRequestAgeRange
            ))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

#if canImport(DeclaredAgeRange) && (os(iOS) || os(macOS))
@available(iOS 26.4, macOS 26.4, *)
private struct RequiredAgeRangeModifier: ViewModifier {
    @Environment(\.requestAgeRange) private var requestAgeRange
    @Environment(\.scenePhase) private var scenePhase
    @Binding var browserAccess: InAppBrowserAccess
    let canRequestAgeRange: Bool

    func body(content: Content) -> some View {
        content.onChange(of: canRequestAgeRange && scenePhase == .active, initial: true) { _, canStart in
            guard canStart, browserAccess == .pending else { return }

            // Share one request across all windows for this launch.
            browserAccess = .checking
            Task {
                await updateBrowserAccess()
            }
        }
    }

    @MainActor
    private func updateBrowserAccess() async {
        do {
            let requirements = try await AgeRangeService.shared.requiredRegulatoryFeatures
            guard requirements.contains(.declaredAgeRangeRequired) else {
                browserAccess = .allowed
                return
            }

            let minimumBrowserAge = 16
            let response = try await requestAgeRange(ageGates: 13, minimumBrowserAge, 18)
            if case .sharing(let range) = response,
               let lowerBound = range.lowerBound,
               lowerBound >= minimumBrowserAge {
                browserAccess = .allowed
            } else {
                browserAccess = .externalOnly
            }
        } catch {
            browserAccess = .externalOnly
        }
    }
}
#endif
