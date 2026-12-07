//
//  ShushObservationRegistrar.swift
//  Shush
//
//  Created by syan on 07/12/2026.
//  Copyright © 2026 Syan.
//

import Foundation
#if canImport(Observation)
import Observation
#endif

/// Wraps an `ObservationRegistrar` when the Observation framework is available, so Shush types can be
/// observed by SwiftUI (or `withObservationTracking`) while still supporting older OS versions.
///
/// Thanks to this, a property in an `@Observable` class (where property wrappers are not allowed) can
/// simply forward to a Shush instance and still be tracked:
///
///     @Observable class Preferences {
///         @ObservationIgnored let _theme = ShushValue(key: "theme", defaultValue: Theme.system)
///         var theme: Theme {
///             get { _theme.wrappedValue }
///             set { _theme.wrappedValue = newValue }
///         }
///     }
internal struct ShushObservationRegistrar {
    private let storage: Any?

    init() {
        #if canImport(Observation)
        if #available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *) {
            storage = ObservationRegistrar()
            return
        }
        #endif
        storage = nil
    }

    func access<Subject: AnyObject, Member>(_ subject: Subject, keyPath: KeyPath<Subject, Member>) {
        #if canImport(Observation)
        if #available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *) {
            guard let registrar = storage as? ObservationRegistrar, let observable = subject as? any Observable else { return }
            func open<O: Observable>(_ object: O) {
                guard let keyPath = keyPath as? KeyPath<O, Member> else { return }
                registrar.access(object, keyPath: keyPath)
            }
            open(observable)
        }
        #endif
    }

    func withMutation<Subject: AnyObject, Member, R>(of subject: Subject, keyPath: KeyPath<Subject, Member>, _ mutation: () throws -> R) rethrows -> R {
        #if canImport(Observation)
        if #available(macOS 14.0, iOS 17.0, watchOS 10.0, tvOS 17.0, *) {
            if let registrar = storage as? ObservationRegistrar, let observable = subject as? any Observable {
                func open<O: Observable>(_ object: O, willSet: Bool) {
                    guard let keyPath = keyPath as? KeyPath<O, Member> else { return }
                    if willSet {
                        registrar.willSet(object, keyPath: keyPath)
                    }
                    else {
                        registrar.didSet(object, keyPath: keyPath)
                    }
                }
                open(observable, willSet: true)
                defer { open(observable, willSet: false) }
                return try mutation()
            }
        }
        #endif
        return try mutation()
    }
}
