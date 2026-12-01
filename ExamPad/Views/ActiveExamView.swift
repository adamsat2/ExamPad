//
//  ActiveExamView.swift
//  ExamPad
//

import SwiftUI
import Combine
import PencilKit
import TipKit

struct ActiveExamView: View {
    @EnvironmentObject var viewModel: ExamFlowViewModel
    @EnvironmentObject var assessmentManager: AssessmentManager
    @StateObject private var playgroundTips = PlaygroundTipController()
    
    @State private var isPageSidebarPresented: Bool = false
    @State private var isPencilMenuPresented: Bool = false
    @State private var isEraserMenuPresented: Bool = false
    @State private var isLassoMenuPresented: Bool = false
    @State private var isUndoAnimating: Bool = false
    @State private var isRedoAnimating: Bool = false
    @State private var currentPageIndex: Int = 0
    
    private let pageSpacing: CGFloat = 36
    private let horizontalPageMargin: CGFloat = 36
    private let sidebarWidth: CGFloat = 210
    
    var body: some View {
        VStack(spacing: 0) {
            // Persistent Top Menu (with larger Exam Details header + extra spacing above tools)
            topToolbar
            
            // Dynamic Document Area & Trailing Page Column
            ScrollViewReader { scrollProxy in
                GeometryReader { fullGeo in
                    let basePageWidth = max(fullGeo.size.width - (horizontalPageMargin * 2), 200)
                    let basePageHeight = basePageWidth * 1.414
                    
                    let availableContainerWidth = isPageSidebarPresented
                        ? max(fullGeo.size.width - sidebarWidth, 240)
                        : fullGeo.size.width
                    let displayedPageWidth = max(availableContainerWidth - (horizontalPageMargin * 2), 180)
                    let scaleFactor = displayedPageWidth / basePageWidth
                    let displayedPageHeight = basePageHeight * scaleFactor
                    
                    let viewportHeight = fullGeo.size.height
                    let totalPages = 1 + viewModel.gridPageCount
                    
                    HStack(spacing: 0) {
                        ScrollView {
                            VStack(spacing: pageSpacing) {
                                // Page 0: Questionnaire Page with its dedicated canvas
                                ZStack {
                                    QuestionnairePageView(isPlaygroundMode: viewModel.isPlaygroundMode)
                                    
                                    ExamCanvasView(
                                        drawing: Binding(
                                            get: { viewModel.drawing(for: 0) },
                                            set: { viewModel.setDrawing($0, for: 0) }
                                        ),
                                        currentTool: $viewModel.currentTool,
                                        lassoMode: viewModel.selectedLassoMode,
                                        undoManager: viewModel.undoManager,
                                        onDrawingChanged: {
                                            viewModel.updateUndoRedoState()
                                        }
                                    )
                                }
                                .frame(width: basePageWidth, height: basePageHeight)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.primary.opacity(0.28), lineWidth: 1.5)
                                )
                                .shadow(color: .black.opacity(0.24), radius: 10, x: 0, y: 5)
                                .scaleEffect(scaleFactor)
                                .frame(width: displayedPageWidth, height: displayedPageHeight)
                                .id(0)
                                .background(
                                    GeometryReader { pageGeo in
                                        let frame = pageGeo.frame(in: .named("ExamDocumentScrollView"))
                                        Color.clear.preference(
                                            key: PageFramePreferenceKey.self,
                                            value: [
                                                0: PageFrameData(
                                                    index: 0,
                                                    minY: frame.minY,
                                                    maxY: frame.maxY
                                                )
                                            ]
                                        )
                                    }
                                )
                                
                                // Math Grid Pages (Page 1+) with dedicated per-page canvases
                                ForEach(0..<viewModel.gridPageCount, id: \.self) { gridIndex in
                                    let pageIdx = gridIndex + 1
                                    ZStack {
                                        MathGridView()
                                        
                                        ExamCanvasView(
                                            drawing: Binding(
                                                get: { viewModel.drawing(for: pageIdx) },
                                                set: { viewModel.setDrawing($0, for: pageIdx) }
                                            ),
                                            currentTool: $viewModel.currentTool,
                                            lassoMode: viewModel.selectedLassoMode,
                                            undoManager: viewModel.undoManager,
                                            onDrawingChanged: {
                                                viewModel.updateUndoRedoState()
                                            }
                                        )
                                    }
                                    .frame(width: basePageWidth, height: basePageHeight)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.primary.opacity(0.28), lineWidth: 1.5)
                                    )
                                    .shadow(color: .black.opacity(0.24), radius: 10, x: 0, y: 5)
                                    .scaleEffect(scaleFactor)
                                    .frame(width: displayedPageWidth, height: displayedPageHeight)
                                    .id(pageIdx)
                                    .background(
                                        GeometryReader { pageGeo in
                                            let frame = pageGeo.frame(in: .named("ExamDocumentScrollView"))
                                            Color.clear.preference(
                                                key: PageFramePreferenceKey.self,
                                                value: [
                                                    pageIdx: PageFrameData(
                                                        index: pageIdx,
                                                        minY: frame.minY,
                                                        maxY: frame.maxY
                                                    )
                                                ]
                                            )
                                        }
                                    )
                                }
                            }
                            .padding(.vertical, 28)
                            .padding(.horizontal, horizontalPageMargin)
                            .frame(width: availableContainerWidth)
                        }
                        .frame(width: availableContainerWidth)
                        .background(Color(UIColor.systemGray4).opacity(0.55))
                        .coordinateSpace(name: "ExamDocumentScrollView")
                        .onPreferenceChange(PageFramePreferenceKey.self) { frames in
                            let centerTarget = viewportHeight / 2.0
                            var closestIndex = currentPageIndex
                            var smallestDistance: CGFloat = .infinity
                            
                            for (index, data) in frames {
                                let distance = abs(data.midY - centerTarget)
                                if distance < smallestDistance {
                                    smallestDistance = distance
                                    closestIndex = index
                                }
                            }
                            
                            if closestIndex != currentPageIndex {
                                currentPageIndex = closestIndex
                            }
                        }
                        
                        // Trailing sidebar column that smoothly resizes the document canvas area
                        if isPageSidebarPresented {
                            ExamPageSidebarView(
                                pageCount: totalPages,
                                currentPageIndex: currentPageIndex,
                                isPlaygroundMode: viewModel.isPlaygroundMode,
                                getDrawing: { viewModel.drawing(for: $0) },
                                drawingVersion: viewModel.drawingRevision,
                                pageWidth: basePageWidth,
                                pageHeight: basePageHeight,
                                onSelectPage: { selectedIndex in
                                    withAnimation {
                                        scrollProxy.scrollTo(selectedIndex, anchor: .top)
                                    }
                                },
                                onSubmit: {
                                    viewModel.showSubmitConfirmation = true
                                },
                                onToggleFormulaPage: {
                                    // TODO: Implement formula overlay
                                },
                                onAddPage: {
                                    viewModel.addGridPage()
                                }
                            )
                            .frame(width: sidebarWidth)
                            .transition(.move(edge: .trailing))
                            .shadow(color: .black.opacity(0.18), radius: 8, x: -3, y: 0)
                        }
                    }
                    .animation(.easeInOut(duration: 0.28), value: isPageSidebarPresented)
                }
            }
        }
        .edgesIgnoringSafeArea(.bottom)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            if viewModel.isPlaygroundMode {
                playgroundTips.startSession(
                    sessionID: viewModel.playgroundSessionID,
                    canUndo: viewModel.canUndo,
                    canRedo: viewModel.canRedo
                )
            } else {
                playgroundTips.stopSession()
                viewModel.configureAssessmentCallbacks(assessmentManager: assessmentManager)
                if !assessmentManager.isExamActive {
                    assessmentManager.beginExamSession()
                }
            }
        }
        .onDisappear {
            playgroundTips.stopSession()
        }
        .onChange(of: viewModel.canUndo) { _, newValue in
            playgroundTips.updateUndoRedo(canUndo: newValue, canRedo: viewModel.canRedo)
        }
        .onChange(of: viewModel.canRedo) { _, newValue in
            playgroundTips.updateUndoRedo(canUndo: viewModel.canUndo, canRedo: newValue)
        }
        .onChange(of: viewModel.drawingRevision) { _, _ in
            playgroundTips.handleCanvasInteraction()
        }
        .onChange(of: isPencilMenuPresented) { _, _ in
            syncToolSettingsMenuState()
        }
        .onChange(of: isEraserMenuPresented) { _, _ in
            syncToolSettingsMenuState()
        }
        .onChange(of: isLassoMenuPresented) { _, _ in
            syncToolSettingsMenuState()
        }
        .onChange(of: viewModel.showSubmitConfirmation) { _, newValue in
            playgroundTips.setBlockingOverlayOpen(newValue)
        }
        .overlay(submissionConfirmationOverlay)
        .overlay(submissionSuccessOverlay)
    }
    
    private var topToolbar: some View {
        VStack(spacing: 14) {
            // Top Row: Exam Details + System Time & Battery
            HStack(alignment: .center, spacing: 12) {
                Text(viewModel.examTitle)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(.primary)
                
                Spacer()
                
                ExamSystemStatusView()
            }
            
            // Bottom Row: Drawing Tools, Undo/Redo, and Side Menu Toggle
            HStack(spacing: 24) {
                penToolButton
                eraserToolButton
                lassoToolButton
                undoButton
                redoButton
                
                Spacer()
                
                sideMenuButton
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(Color(UIColor.systemGroupedBackground))
        .shadow(color: .black.opacity(0.1), radius: 3, y: 2)
        .zIndex(2)
    }
    
    private var penToolButton: some View {
        VStack(spacing: 4) {
            Image(systemName: "pencil")
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(viewModel.isPenActive ? .blue : .primary)
                .frame(height: 26)
            
            RoundedRectangle(cornerRadius: 1.5)
                .fill(viewModel.isPenActive ? Color.blue : Color.clear)
                .frame(width: 22, height: 3)
        }
        .frame(width: 40)
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activePenTip, arrowEdge: .top)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if !viewModel.isPenActive {
                playgroundTips.handleToolTapped(.pen)
                viewModel.selectPen()
            } else if isPencilMenuPresented {
                isPencilMenuPresented = false
            } else {
                presentToolMenu($isPencilMenuPresented)
            }
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            if !viewModel.isPenActive {
                viewModel.selectPen()
            }
            presentToolMenu($isPencilMenuPresented)
        }
        .popover(isPresented: $isPencilMenuPresented, arrowEdge: .top) {
            PencilSettingsMenuView(viewModel: viewModel)
                .presentationCompactAdaptation(.popover)
        }
        .accessibilityLabel("Pen Tool")
    }
    
    private var eraserToolButton: some View {
        VStack(spacing: 4) {
            Image(systemName: "eraser.fill")
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(viewModel.isEraserActive ? .blue : .primary)
                .frame(height: 26)
            
            RoundedRectangle(cornerRadius: 1.5)
                .fill(viewModel.isEraserActive ? Color.blue : Color.clear)
                .frame(width: 22, height: 3)
        }
        .frame(width: 40)
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activeEraserTip, arrowEdge: .top)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if !viewModel.isEraserActive {
                playgroundTips.handleToolTapped(.eraser)
                viewModel.selectEraser()
            } else if isEraserMenuPresented {
                isEraserMenuPresented = false
            } else {
                presentToolMenu($isEraserMenuPresented)
            }
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            if !viewModel.isEraserActive {
                viewModel.selectEraser()
            }
            presentToolMenu($isEraserMenuPresented)
        }
        .popover(isPresented: $isEraserMenuPresented, arrowEdge: .top) {
            EraserSettingsMenuView(viewModel: viewModel)
                .presentationCompactAdaptation(.popover)
        }
        .accessibilityLabel("Eraser Tool")
    }
    
    private var lassoToolButton: some View {
        VStack(spacing: 4) {
            Image(systemName: viewModel.selectedLassoMode == .square ? "rectangle.dashed" : "lasso")
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(viewModel.isLassoActive ? .blue : .primary)
                .frame(height: 26)
            
            RoundedRectangle(cornerRadius: 1.5)
                .fill(viewModel.isLassoActive ? Color.blue : Color.clear)
                .frame(width: 22, height: 3)
        }
        .frame(width: 40)
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activeLassoTip, arrowEdge: .top)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if !viewModel.isLassoActive {
                playgroundTips.handleToolTapped(.lasso)
                viewModel.selectLasso()
            } else if isLassoMenuPresented {
                isLassoMenuPresented = false
            } else {
                presentToolMenu($isLassoMenuPresented)
            }
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            if !viewModel.isLassoActive {
                viewModel.selectLasso()
            }
            presentToolMenu($isLassoMenuPresented)
        }
        .popover(isPresented: $isLassoMenuPresented, arrowEdge: .top) {
            LassoSettingsMenuView(viewModel: viewModel)
                .presentationCompactAdaptation(.popover)
        }
        .accessibilityLabel("Lasso Tool")
    }
    
    private var undoButton: some View {
        Button(action: {
            guard viewModel.canUndo else { return }
            playgroundTips.handleActionPerformed(.undo)
            withAnimation(.easeOut(duration: 0.08)) {
                isUndoAnimating = true
            }
            viewModel.undo()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                withAnimation(.easeOut(duration: 0.10)) {
                    isUndoAnimating = false
                }
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(
                        isUndoAnimating
                        ? .blue
                        : (viewModel.canUndo ? .primary : Color(UIColor.systemGray))
                    )
                    .scaleEffect(isUndoAnimating ? 0.92 : 1.0)
                    .frame(height: 26)
                
                Color.clear
                    .frame(width: 22, height: 3)
            }
            .frame(width: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activeUndoTip, arrowEdge: .top)
        )
        .accessibilityLabel("Undo")
    }
    
    private var redoButton: some View {
        Button(action: {
            guard viewModel.canRedo else { return }
            playgroundTips.handleActionPerformed(.redo)
            withAnimation(.easeOut(duration: 0.08)) {
                isRedoAnimating = true
            }
            viewModel.redo()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
                withAnimation(.easeOut(duration: 0.10)) {
                    isRedoAnimating = false
                }
            }
        }) {
            VStack(spacing: 4) {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(
                        isRedoAnimating
                        ? .blue
                        : (viewModel.canRedo ? .primary : Color(UIColor.systemGray))
                    )
                    .scaleEffect(isRedoAnimating ? 0.92 : 1.0)
                    .frame(height: 26)
                
                Color.clear
                    .frame(width: 22, height: 3)
            }
            .frame(width: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activeRedoTip, arrowEdge: .top)
        )
        .accessibilityLabel("Redo")
    }
    
    private var sideMenuButton: some View {
        Button(action: {
            playgroundTips.handleSideMenuTapped()
            withAnimation(.easeInOut(duration: 0.28)) {
                isPageSidebarPresented.toggle()
            }
        }) {
            Image(systemName: isPageSidebarPresented ? "rectangle.grid.1x2.fill" : "rectangle.grid.1x2")
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(isPageSidebarPresented ? .examButton : .primary)
        }
        .background(
            Color.clear
                .optionalPopoverTip(playgroundTips.activeSideMenuTip, arrowEdge: .top)
        )
        .accessibilityLabel("Page Manager")
    }
    
    @ViewBuilder
    private var submissionConfirmationOverlay: some View {
        if viewModel.showSubmitConfirmation {
            Color.black.opacity(0.45)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 22) {
                VStack(spacing: 8) {
                    Text("Ready to submit?")
                        .font(.title3)
                        .fontWeight(.bold)
                    Text("You cannot edit your exam once submitted.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                
                HStack(spacing: 14) {
                    Button(action: {
                        viewModel.showSubmitConfirmation = false
                    }) {
                        Text("Cancel")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color(UIColor.tertiarySystemFill))
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: {
                        viewModel.submitExam(assessmentManager: assessmentManager)
                    }) {
                        Text("Confirm Submit")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.red)
                            .cornerRadius(10)
                            .shadow(color: Color.red.opacity(0.3), radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(28)
            .frame(width: 360)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.25), radius: 16, x: 0, y: 8)
        }
    }
    
    @ViewBuilder
    private var submissionSuccessOverlay: some View {
        if viewModel.submissionSuccess {
            Color.black.opacity(0.5)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.green)
                
                Text("Exam Submitted!")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Returning to start screen...")
                    .foregroundColor(.secondary)
                
                Button(action: {
                    viewModel.finishSubmissionAndReturnHome(assessmentManager: assessmentManager)
                }) {
                    Text("Done")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(width: 140, height: 42)
                        .background(Color.examButton)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
            .padding(30)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(radius: 12)
        }
    }
    
    private func presentToolMenu(_ binding: Binding<Bool>) {
        let hadActiveTip = playgroundTips.activeStep != nil
        playgroundTips.prepareForSettingsMenu()
        if hadActiveTip {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                binding.wrappedValue = true
            }
        } else {
            binding.wrappedValue = true
        }
    }
    
    private func syncToolSettingsMenuState() {
        playgroundTips.setSettingsMenuOpen(
            isPencilMenuPresented || isEraserMenuPresented || isLassoMenuPresented
        )
    }
}

private struct ExamSystemStatusView: View {
    @State private var batteryLevel: Float = UIDevice.current.batteryLevel
    @State private var batteryState: UIDevice.BatteryState = UIDevice.current.batteryState
    @State private var isLowPowerModeEnabled: Bool = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var wasBatteryMonitoringEnabled: Bool = false
    
    private var batteryPercentage: Int? {
        guard batteryLevel >= 0 else { return nil }
        return Int((batteryLevel * 100).rounded())
    }
    
    private var clampedFillFraction: CGFloat {
        guard batteryLevel >= 0 else { return 0 }
        return CGFloat(min(max(batteryLevel, 0), 1))
    }
    
    private var isCharging: Bool {
        batteryState == .charging
    }
    
    private var isPluggedIn: Bool {
        batteryState == .charging || batteryState == .full
    }
    
    /// Matches iPadOS status bar battery color rules:
    /// Green when charging/plugged in, Yellow in Low Power Mode, Red at <= 20%, otherwise primary.
    private var batteryFillColor: Color {
        if isPluggedIn {
            return Color(UIColor.systemGreen)
        }
        if isLowPowerModeEnabled {
            return Color(UIColor.systemYellow)
        }
        if let pct = batteryPercentage, pct <= 20 {
            return Color(UIColor.systemRed)
        }
        return .primary
    }
    
    var body: some View {
        HStack(spacing: 12) {
            TimelineView(.everyMinute) { context in
                Text(context.date.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 15, weight: .semibold))
                    .monospacedDigit()
                    .foregroundColor(.primary)
            }
            
            HStack(spacing: 5) {
                if let percentage = batteryPercentage {
                    Text("\(percentage)%")
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundColor(.primary)
                } else {
                    Text("--%")
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundColor(.secondary)
                }
                
                BatteryIconView(
                    fillFraction: clampedFillFraction,
                    fillColor: batteryFillColor
                )
                
                if isCharging {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(UIColor.systemGreen))
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(batteryAccessibilityLabel)
        }
        .onAppear {
            wasBatteryMonitoringEnabled = UIDevice.current.isBatteryMonitoringEnabled
            UIDevice.current.isBatteryMonitoringEnabled = true
            refreshBatteryInfo()
        }
        .onDisappear {
            UIDevice.current.isBatteryMonitoringEnabled = wasBatteryMonitoringEnabled
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)
                .receive(on: DispatchQueue.main)
        ) { _ in
            refreshBatteryInfo()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)
                .receive(on: DispatchQueue.main)
        ) { _ in
            refreshBatteryInfo()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
                .receive(on: DispatchQueue.main)
        ) { _ in
            isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
    
    private func refreshBatteryInfo() {
        batteryLevel = UIDevice.current.batteryLevel
        batteryState = UIDevice.current.batteryState
        isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
    }
    
    private var batteryAccessibilityLabel: String {
        guard let pct = batteryPercentage else { return "Battery level unavailable" }
        var parts = ["Battery \(pct) percent"]
        if isCharging {
            parts.append("charging")
        } else if batteryState == .full {
            parts.append("fully charged")
        }
        if isLowPowerModeEnabled {
            parts.append("Low Power Mode")
        }
        return parts.joined(separator: ", ")
    }
}

private struct BatteryIconView: View {
    let fillFraction: CGFloat
    let fillColor: Color
    
    private let bodyWidth: CGFloat = 25
    private let bodyHeight: CGFloat = 12.5
    private let cornerRadius: CGFloat = 3.2
    private let inset: CGFloat = 1.8
    
    var body: some View {
        HStack(spacing: 1.5) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.primary.opacity(0.45), lineWidth: 1.2)
                
                let maxFillWidth = max(bodyWidth - (inset * 2), 0)
                let fillWidth = maxFillWidth * fillFraction
                if fillWidth > 0 {
                    RoundedRectangle(cornerRadius: 1.8)
                        .fill(fillColor)
                        .frame(width: max(fillWidth, 2), height: max(bodyHeight - (inset * 2), 0))
                        .padding(.leading, inset)
                }
            }
            .frame(width: bodyWidth, height: bodyHeight)
            
            RoundedRectangle(cornerRadius: 1)
                .fill(Color.primary.opacity(0.45))
                .frame(width: 2, height: 5)
        }
    }
}

private struct PageFrameData: Equatable {
    let index: Int
    let minY: CGFloat
    let maxY: CGFloat
    var midY: CGFloat { (minY + maxY) / 2 }
}

private struct PageFramePreferenceKey: PreferenceKey {
    static var defaultValue: [Int: PageFrameData] = [:]
    static func reduce(value: inout [Int: PageFrameData], nextValue: () -> [Int: PageFrameData]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

#Preview {
    ActiveExamView()
        .environmentObject(ExamFlowViewModel())
        .environmentObject(AssessmentManager())
}
