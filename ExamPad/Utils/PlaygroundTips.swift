//
//  PlaygroundTips.swift
//  ExamPad
//

import SwiftUI
import Combine
import TipKit

enum PlaygroundTipStep: Hashable {
    case pen
    case eraser
    case lasso
    case undo
    case redo
    case sideMenu
}

struct PlaygroundPenTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.pen.\(sessionID)"
    }
    
    var title: Text {
        Text("Pen Tool")
    }
    
    var message: Text? {
        Text("Write and draw on any page. Press and hold this icon to change the pen color and thickness.")
    }
    
    var image: Image? {
        Image(systemName: "pencil")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

struct PlaygroundEraserTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.eraser.\(sessionID)"
    }
    
    var title: Text {
        Text("Eraser Tool")
    }
    
    var message: Text? {
        Text("Erase ink from the page. Press and hold this icon to switch between Exact and Connected modes or adjust its size.")
    }
    
    var image: Image? {
        Image(systemName: "eraser.fill")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

struct PlaygroundLassoTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.lasso.\(sessionID)"
    }
    
    var title: Text {
        Text("Lasso Tool")
    }
    
    var message: Text? {
        Text("Select strokes to move or delete them. Press and hold this icon to switch between Free and Square selection.")
    }
    
    var image: Image? {
        Image(systemName: "lasso")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

struct PlaygroundUndoTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.undo.\(sessionID)"
    }
    
    var title: Text {
        Text("Undo")
    }
    
    var message: Text? {
        Text("Reverts your last drawing or editing action.")
    }
    
    var image: Image? {
        Image(systemName: "arrow.uturn.backward")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

struct PlaygroundRedoTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.redo.\(sessionID)"
    }
    
    var title: Text {
        Text("Redo")
    }
    
    var message: Text? {
        Text("Restores the action you just undid.")
    }
    
    var image: Image? {
        Image(systemName: "arrow.uturn.forward")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

struct PlaygroundSideMenuTip: Tip {
    let sessionID: String
    
    var id: String {
        "playground.sideMenu.\(sessionID)"
    }
    
    var title: Text {
        Text("Page Menu")
    }
    
    var message: Text? {
        Text("Open the side menu to jump between pages, add math grid pages, or exit Playground Mode.")
    }
    
    var image: Image? {
        Image(systemName: "rectangle.grid.1x2")
    }
    
    var options: [any Option] {
        IgnoresDisplayFrequency(true)
        MaxDisplayCount(1)
    }
}

@MainActor
final class PlaygroundTipController: ObservableObject {
    @Published private(set) var activeStep: PlaygroundTipStep? = nil
    
    private var isActiveSession: Bool = false
    private var currentSessionID: String = ""
    
    private var penTip: PlaygroundPenTip?
    private var eraserTip: PlaygroundEraserTip?
    private var lassoTip: PlaygroundLassoTip?
    private var undoTip: PlaygroundUndoTip?
    private var redoTip: PlaygroundRedoTip?
    private var sideMenuTip: PlaygroundSideMenuTip?
    
    private var completedSteps: Set<PlaygroundTipStep> = []
    private var hasTappedSideMenu: Bool = false
    private var canUndo: Bool = false
    private var canRedo: Bool = false
    private var isSettingsMenuOpen: Bool = false
    private var isBlockingOverlayOpen: Bool = false
    
    private var observerTasks: [Task<Void, Never>] = []
    private var evaluationTask: Task<Void, Never>?
    private var lastDismissDate: Date = .distantPast
    
    private let dismissalCooldown: TimeInterval = 0.5
    private let requiredBeforeSideMenu: Set<PlaygroundTipStep> = [.pen, .eraser, .lasso, .undo]
    
    func startSession(sessionID: String, canUndo: Bool, canRedo: Bool) {
        if isActiveSession && currentSessionID == sessionID {
            updateUndoRedo(canUndo: canUndo, canRedo: canRedo)
            return
        }
        
        stopSession()
        
        isActiveSession = true
        currentSessionID = sessionID
        completedSteps.removeAll()
        hasTappedSideMenu = false
        self.canUndo = canUndo
        self.canRedo = canRedo
        isSettingsMenuOpen = false
        isBlockingOverlayOpen = false
        lastDismissDate = .distantPast
        
        let pen = PlaygroundPenTip(sessionID: sessionID)
        let eraser = PlaygroundEraserTip(sessionID: sessionID)
        let lasso = PlaygroundLassoTip(sessionID: sessionID)
        let undo = PlaygroundUndoTip(sessionID: sessionID)
        let redo = PlaygroundRedoTip(sessionID: sessionID)
        let sideMenu = PlaygroundSideMenuTip(sessionID: sessionID)
        
        penTip = pen
        eraserTip = eraser
        lassoTip = lasso
        undoTip = undo
        redoTip = redo
        sideMenuTip = sideMenu
        
        observerTasks = [
            observeInvalidation(of: pen, step: .pen),
            observeInvalidation(of: eraser, step: .eraser),
            observeInvalidation(of: lasso, step: .lasso),
            observeInvalidation(of: undo, step: .undo),
            observeInvalidation(of: redo, step: .redo),
            observeInvalidation(of: sideMenu, step: .sideMenu)
        ]
        
        scheduleEvaluation(delay: 0.4)
    }
    
    func stopSession() {
        evaluationTask?.cancel()
        evaluationTask = nil
        for task in observerTasks {
            task.cancel()
        }
        observerTasks.removeAll()
        
        isActiveSession = false
        currentSessionID = ""
        activeStep = nil
        penTip = nil
        eraserTip = nil
        lassoTip = nil
        undoTip = nil
        redoTip = nil
        sideMenuTip = nil
        completedSteps.removeAll()
        hasTappedSideMenu = false
        canUndo = false
        canRedo = false
        isSettingsMenuOpen = false
        isBlockingOverlayOpen = false
        lastDismissDate = .distantPast
    }
    
    var activePenTip: PlaygroundPenTip? {
        isActiveSession && activeStep == .pen ? penTip : nil
    }
    
    var activeEraserTip: PlaygroundEraserTip? {
        isActiveSession && activeStep == .eraser ? eraserTip : nil
    }
    
    var activeLassoTip: PlaygroundLassoTip? {
        isActiveSession && activeStep == .lasso ? lassoTip : nil
    }
    
    var activeUndoTip: PlaygroundUndoTip? {
        isActiveSession && activeStep == .undo ? undoTip : nil
    }
    
    var activeRedoTip: PlaygroundRedoTip? {
        isActiveSession && activeStep == .redo ? redoTip : nil
    }
    
    var activeSideMenuTip: PlaygroundSideMenuTip? {
        isActiveSession && activeStep == .sideMenu ? sideMenuTip : nil
    }
    
    func updateUndoRedo(canUndo: Bool, canRedo: Bool) {
        guard isActiveSession else { return }
        let redoJustBecameAvailable = !self.canRedo && canRedo
        self.canUndo = canUndo
        self.canRedo = canRedo
        
        // If Undo/Redo tip is currently showing and its action is no longer available, dismiss it cleanly
        if activeStep == .undo && !canUndo {
            invalidateStep(.undo, reason: .actionPerformed)
            return
        }
        if activeStep == .redo && !canRedo {
            invalidateStep(.redo, reason: .actionPerformed)
            return
        }
        
        // If Redo just became available for the first time while the Side Menu tip is open
        // (or lingering after an outside tap), dismiss Side Menu so Redo can present cleanly.
        if redoJustBecameAvailable && !completedSteps.contains(.redo) && activeStep == .sideMenu {
            invalidateStep(.sideMenu, reason: .actionPerformed)
            return
        }
        
        if activeStep == nil {
            scheduleEvaluation(delay: 0.25)
        }
    }
    
    func handleToolTapped(_ step: PlaygroundTipStep) {
        guard isActiveSession else { return }
        if let current = activeStep {
            invalidateStep(current, reason: .actionPerformed)
        }
    }
    
    func handleActionPerformed(_ step: PlaygroundTipStep) {
        guard isActiveSession else { return }
        if step == .undo {
            // Clear an active Undo or Side Menu tip (including one hidden by an outside tap)
            // so the Redo tip can present as soon as `canRedo` becomes true.
            if let current = activeStep, current == .undo || current == .sideMenu {
                invalidateStep(current, reason: .actionPerformed)
            } else if activeStep == nil && !completedSteps.contains(.redo) {
                scheduleEvaluation(delay: 0.25)
            }
        } else if activeStep == step {
            invalidateStep(step, reason: .actionPerformed)
        }
    }
    
    func handleCanvasInteraction() {
        guard isActiveSession else { return }
        // Drawing or erasing on the canvas visually dismisses any open popoverTip on iPadOS.
        // If TipKit did not emit `.invalidated` on that outside touch, clear `activeStep`
        // so subsequent tips (such as Undo, Redo, or Side Menu) are never blocked.
        if let current = activeStep {
            invalidateStep(current, reason: .tipClosed)
        }
    }
    
    func handleSideMenuTapped() {
        guard isActiveSession else { return }
        hasTappedSideMenu = true
        if !completedSteps.contains(.sideMenu) {
            invalidateStep(.sideMenu, reason: .actionPerformed)
        }
    }
    
    func prepareForSettingsMenu() {
        guard isActiveSession else { return }
        isSettingsMenuOpen = true
        evaluationTask?.cancel()
        evaluationTask = nil
        if let current = activeStep {
            invalidateStep(current, reason: .actionPerformed)
        }
    }
    
    func setSettingsMenuOpen(_ isOpen: Bool) {
        guard isActiveSession else { return }
        isSettingsMenuOpen = isOpen
        if isOpen {
            evaluationTask?.cancel()
            evaluationTask = nil
            if let current = activeStep {
                invalidateStep(current, reason: .actionPerformed)
            }
        } else if activeStep == nil {
            scheduleEvaluation(delay: 0.35)
        }
    }
    
    func setBlockingOverlayOpen(_ isOpen: Bool) {
        guard isActiveSession else { return }
        isBlockingOverlayOpen = isOpen
        if isOpen {
            evaluationTask?.cancel()
            evaluationTask = nil
            if let current = activeStep {
                invalidateStep(current, reason: .tipClosed)
            }
        } else if activeStep == nil {
            scheduleEvaluation(delay: 0.35)
        }
    }
    
    // MARK: - Private Helpers
    
    private func observeInvalidation<T: Tip>(of tip: T, step: PlaygroundTipStep) -> Task<Void, Never> {
        Task { @MainActor [weak self] in
            for await status in tip.statusUpdates {
                guard !Task.isCancelled, let self = self else { break }
                if case .invalidated = status {
                    self.handleTipInvalidated(step)
                    break
                }
            }
        }
    }
    
    private func invalidateStep(_ step: PlaygroundTipStep, reason: Tips.InvalidationReason) {
        completedSteps.insert(step)
        if activeStep == step {
            activeStep = nil
            lastDismissDate = Date()
        }
        switch step {
        case .pen: penTip?.invalidate(reason: reason)
        case .eraser: eraserTip?.invalidate(reason: reason)
        case .lasso: lassoTip?.invalidate(reason: reason)
        case .undo: undoTip?.invalidate(reason: reason)
        case .redo: redoTip?.invalidate(reason: reason)
        case .sideMenu: sideMenuTip?.invalidate(reason: reason)
        }
        scheduleEvaluation(delay: dismissalCooldown)
    }
    
    private func handleTipInvalidated(_ step: PlaygroundTipStep) {
        guard isActiveSession else { return }
        completedSteps.insert(step)
        if activeStep == step {
            activeStep = nil
            lastDismissDate = Date()
        }
        scheduleEvaluation(delay: dismissalCooldown)
    }
    
    private func scheduleEvaluation(delay: TimeInterval) {
        guard isActiveSession else { return }
        let elapsedSinceDismiss = Date().timeIntervalSince(lastDismissDate)
        let remainingCooldown = max(0, dismissalCooldown - elapsedSinceDismiss)
        let effectiveDelay = max(delay, remainingCooldown)
        
        evaluationTask?.cancel()
        evaluationTask = Task { @MainActor [weak self] in
            let nanos = UInt64(effectiveDelay * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanos)
            guard !Task.isCancelled, let self = self else { return }
            self.evaluateNextStep()
        }
    }
    
    private func evaluateNextStep() {
        guard isActiveSession,
              activeStep == nil,
              !isSettingsMenuOpen,
              !isBlockingOverlayOpen else {
            return
        }
        
        activeStep = nextEligibleStep()
    }
    
    private func nextEligibleStep() -> PlaygroundTipStep? {
        if !completedSteps.contains(.pen) {
            return .pen
        }
        if !completedSteps.contains(.eraser) {
            return .eraser
        }
        if !completedSteps.contains(.lasso) {
            return .lasso
        }
        if canUndo && !completedSteps.contains(.undo) {
            return .undo
        }
        if canRedo && !completedSteps.contains(.redo) {
            return .redo
        }
        if !hasTappedSideMenu
            && !completedSteps.contains(.sideMenu)
            && requiredBeforeSideMenu.isSubset(of: completedSteps) {
            return .sideMenu
        }
        return nil
    }
}
extension View {
    @ViewBuilder
    func optionalPopoverTip<T: Tip>(_ tip: T?, arrowEdge: Edge = .top) -> some View {
        if let tip {
            self.popoverTip(tip, arrowEdge: arrowEdge)
        } else {
            self
        }
    }
}

